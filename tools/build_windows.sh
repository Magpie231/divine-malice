#!/usr/bin/env bash
# Builds a Windows release of Divine Malice as a zip in build/.
#
# Runs on Linux: Godot exports for Windows from here, so no Windows machine
# is needed. Needs: godot 4.5.1 on PATH with its Windows export templates
# installed, and zip. The zip holds one folder with the game (.exe) and its
# data (.pck), which must stay side by side.
# Usage: tools/build_windows.sh [version]
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${1:-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)}"
NAME="DivineMalice-${VERSION}-windows-x86_64"
OUT="build/${NAME}.zip"

rm -rf build/windows "$OUT"
mkdir -p "build/windows/$NAME"
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Windows" "build/windows/$NAME/DivineMalice.exe"

# Godot can report success with a file missing, so look for both.
test -s "build/windows/$NAME/DivineMalice.exe"
test -s "build/windows/$NAME/DivineMalice.pck"
(cd build/windows && zip -q -r "../${NAME}.zip" "$NAME")
unzip -tq "$OUT"
echo "Built $OUT"
