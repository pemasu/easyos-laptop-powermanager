Easy Laptop power manager 0.5 — battery power modes for EasyOS (X11, GTK2)
=========================================================================

A small power management tool for laptops running EasyOS. Runs as root,
as is usual in EasyOS. The bash engine is embedded in the binary.

Modes
-----
  Extreme Flight Mode : rfkill block all, fewer CPU threads, CPU speed cap,
                        dim screen, device power saving, powertop --auto-tune
  Power Save Mode     : same savings, you choose the radios:
                        keep all on / Wi-Fi off / Bluetooth off / both off /
                        all radios off. "Keep all on" + Apply also unblocks
                        radios that were blocked earlier.
  Restore normal      : puts back every saved value, CPUs and radios on
                        (powertop changes are undone by a reboot)
  Preview             : shows what would change, changes nothing
  Status              : CPU, battery and power draw

CPU frequency scaling
---------------------
Shows the scaling driver (acpi-cpufreq, intel_pstate, amd-pstate, ...)
and the current governor; pick a governor and press "Set governor".
With "ondemand" you can also pick its responsiveness
(up_threshold 95/80/50/30 %).

With amd-pstate, amd-pstate-epp, intel_pstate or intel_cpufreq, extra
rows appear for the energy performance preference (EPP); they stay
hidden on drivers without EPP support. With the "performance" governor
the kernel locks the preference to "performance", so the preference
controls are greyed out then — choose the "powersave" governor to set
balance_performance, balance_power or power. Apply and Preview keep
the selected governor and preference; Restore normal may change them.

The chosen governor and preference are saved to /etc/cpufreq.conf.
The included start_cpu_freq loads them at boot, whichever scheduling
driver is in use, as long as that driver offers them (it loads the
saved governor's kernel module first, e.g. cpufreq_powersave, since a
modular kernel lists only already-loaded governors at boot); with nothing
saved (no /etc/cpufreq.conf) it behaves like the original
EasyOS script: acpi-cpufreq + ondemand, or on amd-pstate/
intel_pstate the nearest equivalent, powersave +
balance_performance. Powertop --auto-tune does not run at boot
unless the user explicitly opts in with a POWERTOP=1 line (the power manager asks about this when powertop is ticked and Applied; the checkbox shows the saved POWERTOP=1 boot state and is unticked otherwise and greyed out if /sbin/powertop is not installed) in
/etc/cpufreq.conf; choosing a governor in this tool or in
wcpufreq does not enable it. Unticking the checkbox and pressing
Apply removes the POWERTOP=1 line, so powertop then runs neither
at boot nor on Apply.
make install does not replace the boot script; it only stages
a copy in the .pet at /usr/share/easy-laptop-power-manager/start_cpu_freq,
so the file is available on the main side after installing the .pet there
(the source folder stays in the devx container). To make the choice
survive a reboot, install it yourself on the main side (keep the original
as a backup):
  cp -a /etc/init.d/start_cpu_freq /etc/init.d/start_cpu_freq.orig
  install -m 755 /usr/share/easy-laptop-power-manager/start_cpu_freq /etc/init.d/start_cpu_freq
Restore the .orig file if you uninstall. "start_cpu_freq save"
writes the current governor and preference to the same config file.

Proposal: if /etc/init.d/start_cpu_freq read the governor from
/etc/cpufreq.conf instead of having it hardcoded by wcpufreq, both
wcpufreq and this tool could write to the same config file — one
config file, two user interfaces, no conflict at boot.

Options
-------
"Preview / Status text size" sets the output font, 8–24 points,
effective right away. Default 12; start at another size with:
  VPOWER_TEXT_SIZE=16 vpower

Build in EasyOS (load the devx SFS first, switch to the devx container)
-----------------------------------------------------------------------
  make test       # optional: EPP visibility and engine tests
  make
  make install    # uses DESTDIR and places files into ./easyos-laptop-powermanager-0.5
                  # (usr/sbin/vpower, .desktop, icon) - does NOT install
                  # into the running system, because installation does not
                  # carry over from the devx container to the main side
  dir2pet easyos-laptop-powermanager-0.5
                  # then install the .pet in the main side of EasyOS system;
                  # menu entry: System > Easy Laptop power manager

Licence: GPLv3 (see LICENSE).
