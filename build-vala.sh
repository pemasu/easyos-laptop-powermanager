#!/bin/sh
# Build the EasyOS edition of vattery from the Vala sources.
# Original vattery: Jezra J Lickter, (c) 2011; GNU GPL v3 or later.
# EasyOS edition: Petri Makinen.
# Updated 2026-11-30: remove the previous binary before building and strip the result.
# Usage: sh build-vala.sh
# Output: ./vattery (created only after a successful compile and strip).
# Generated C and config.h are retained in compiled-C-files/.
# Always edit vala/; retained C files are not build inputs.
# Optional version override: VERSION='0.7.7-easyos' sh build-vala.sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT"

# Remove any previous binary at the start of each build.
rm -f "$ROOT/vattery"

case "${1:-}" in
  ''|build) ;;
  *) echo "Usage: sh build-vala.sh [build]" >&2; exit 1 ;;
esac

for tool in valac gcc pkg-config mktemp strip; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Missing required tool: $tool" >&2
    echo "Use the EasyOS devx environment and ensure Vala is installed." >&2
    exit 1
  fi
done
if ! pkg-config --exists gtk+-2.0; then
  echo "GTK2 development files are missing (gtk+-2.0)." >&2
  echo "Load the EasyOS devx SFS or install libgtk2.0-dev." >&2
  exit 1
fi
for source in main.vala configuration.vala configurationGUI.vala battery.vala conservation.vala config.vapi; do
  if [ ! -f "vala/$source" ]; then
    echo "Missing vala/$source. Put this script beside the vala/ folder." >&2
    exit 1
  fi
done

VERSION=${VERSION:-0.7.8-easyos}
# Quote the version safely for the generated C header.
C_VERSION=$(printf '%s' "$VERSION" | sed 's/\\/\\\\/g; s/"/\\"/g')
BUILD_DIR=$(mktemp -d "${TMPDIR:-/tmp}/vattery.XXXXXX")
trap 'rm -rf "$BUILD_DIR"' 0
trap 'exit 1' HUP INT TERM
C_DIR="$ROOT/compiled-C-files"
# "make clean": remove the previous generated C so stale files cannot survive a build.
if [ -L "$C_DIR" ]; then
  echo "compiled-C-files is a link to somewhere else; refusing to clean it." >&2
  exit 1
fi
if [ -e "$C_DIR" ] && [ ! -d "$C_DIR" ]; then
  echo "compiled-C-files exists but is not a folder; refusing to clean it." >&2
  exit 1
fi
if [ -d "$C_DIR" ]; then
  find "$C_DIR" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
  echo "Cleaned compiled-C-files/ before compiling."
fi
mkdir -p "$C_DIR"
cat > "$C_DIR/config.h" <<EOH
#define GETTEXT_PACKAGE "vattery"
#define PACKAGE_NAME "vattery"
#define PACKAGE_STRING "vattery $C_VERSION"
#define PACKAGE_VERSION "$C_VERSION"
#define LOCALEDIR "/usr/share/locale"
#define PKGDATADIR "/usr/share/vattery"
#define PKGLIBDIR "/usr/lib/vattery"
EOH

valac --version
echo "Compiling vattery $VERSION from vala/ ..."
# valac regenerates C from vala/ on every build and invokes gcc itself.
# --save-temps keeps generated C in C_DIR; no existing C is used as source.
valac --save-temps --cc=gcc --pkg gtk+-2.0 --pkg config --vapidir="$ROOT/vala" \
  --basedir="$ROOT/vala" --directory="$C_DIR" \
  -X "-I$C_DIR" -X -include -X "$C_DIR/config.h" -X -O2 \
  -o "$BUILD_DIR/vattery" \
  "$ROOT/vala/main.vala" "$ROOT/vala/configuration.vala" \
  "$ROOT/vala/configurationGUI.vala" "$ROOT/vala/battery.vala" \
  "$ROOT/vala/conservation.vala"
# Strip the temporary binary before publishing it; only install after both steps succeed.
strip "$BUILD_DIR/vattery" --strip-all
cp "$BUILD_DIR/vattery" "$ROOT/vattery"
chmod 755 "$ROOT/vattery"
echo "Built and stripped ./vattery. Generated C and config.h retained in compiled-C-files/."
echo "No installation was made; edit vala/ for future changes."
echo "Quit the running vattery before testing: ./vattery"
echo "GTK2 deprecation warnings are expected; check for successful completion."