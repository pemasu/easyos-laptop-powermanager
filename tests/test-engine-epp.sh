#!/bin/sh
# Exercise the real engine against a fake sysfs tree; dry-run changes nothing.
set -eu

ROOT=$(mktemp -d)
trap 'rm -rf "$ROOT"' EXIT HUP INT TERM
SYS="$ROOT/sys/devices/system/cpu"
POLICY="$SYS/cpufreq/policy0"
CPU0="$SYS/cpu0/cpufreq"
mkdir -p "$POLICY" "$CPU0" "$ROOT/bin"

for name in scaling_driver scaling_governor scaling_available_governors \
            energy_performance_preference energy_performance_available_preferences; do
  ln -s "$POLICY/$name" "$CPU0/$name"
done
printf '%s\n' 'amd-pstate-epp' > "$POLICY/scaling_driver"
printf '%s\n' 'powersave' > "$POLICY/scaling_governor"
printf '%s\n' 'powersave performance' > "$POLICY/scaling_available_governors"
printf '%s\n' 'power' > "$POLICY/energy_performance_preference"
printf '%s\n' 'default performance balance_performance balance_power power custom dynamic' \
  > "$POLICY/energy_performance_available_preferences"

# Redirect absolute sysfs paths in a disposable copy of the production engine.
sed "s|/sys/|$ROOT/sys/|g" ./vpower-engine.sh > "$ROOT/engine.sh"

# Keep dry-run from invoking host module or service tools.
for tool in modprobe systemctl; do
  printf '#!/bin/sh\nexit 1\n' > "$ROOT/bin/$tool"
  chmod +x "$ROOT/bin/$tool"
done

run_preview() {
  PATH="$ROOT/bin:$PATH" \
  VPOWER_SELF=vpower MODE_NAME=test GOVERNOR=powersave \
  ENERGY_PERFORMANCE_PREFERENCE="$1" \
  PLATFORM_PROFILE=0 CPU_POWERSAVE=1 DISABLE_TURBO=0 MAX_FREQ_PERCENT=100 \
  KEEP_CORES=0 SET_BRIGHTNESS=0 KEYBOARD_BACKLIGHT_OFF=0 WIFI_MODE=keep \
  BLUETOOTH_OFF=0 WWAN_OFF=0 RFKILL_ALL=0 USB_AUTOSUSPEND=0 PCI_RUNTIME_PM=0 \
  PCIE_ASPM=0 SATA_LPM=0 AUDIO_POWERSAVE=0 GPU_LOW_POWER=0 KERNEL_TWEAKS=0 \
  STOP_SERVICES= RUN_POWERTOP=0 INSTALL_TOOLS=0 \
    bash "$ROOT/engine.sh" --dry-run
}

out=$(run_preview balance_performance)
printf '%s\n' "$out" | grep -F 'energy_performance_preference: power -> balance_performance' >/dev/null || {
  printf '%s\n' 'FAIL: Apply/Preview did not preserve the selected balance_performance preference.' >&2
  printf '%s\n' "$out" >&2
  exit 1
}

out=$(run_preview power)
if printf '%s\n' "$out" | grep -F 'energy_performance_preference: power ->' >/dev/null; then
  printf '%s\n' 'FAIL: already-active power preference should not be rewritten.' >&2
  exit 1
fi

# An unavailable requested value falls back to the original power-saving choice.
printf '%s\n' 'default performance' > "$POLICY/energy_performance_available_preferences"
printf '%s\n' 'performance' > "$POLICY/energy_performance_preference"
out=$(run_preview power)
printf '%s\n' "$out" | grep -F 'energy_performance_preference: performance -> default' >/dev/null || {
  printf '%s\n' 'FAIL: unavailable preference did not fall back safely.' >&2
  printf '%s\n' "$out" >&2
  exit 1
}

printf '%s\n' 'Engine EPP tests passed: selected preference kept, unsupported value handled.'
