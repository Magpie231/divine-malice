#!/usr/bin/env bash
# Builds a Linux release of Divine Malice as an AppImage in build/.
#
# Needs: godot 4.5.1 on PATH with its Linux export templates installed, and
# mksquashfs (squashfs-tools). An AppImage is the AppImage runtime with a
# squashfs of the app appended; the runtime is fetched from AppImage's
# type2-runtime releases unless APPIMAGE_RUNTIME names a copy. Nothing
# downloaded is run. Usage: tools/build_appimage.sh [version]
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${1:-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)}"
RUNTIME="${APPIMAGE_RUNTIME:-build/runtime-x86_64}"
OUT="build/DivineMalice-${VERSION}-x86_64.AppImage"
APPDIR="build/AppDir"

rm -rf build/linux "$APPDIR"
mkdir -p build/linux "$APPDIR/usr/bin"
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-release "Linux" build/linux/DivineMalice.x86_64

cp build/linux/DivineMalice.x86_64 "$APPDIR/usr/bin/"
cat > "$APPDIR/AppRun" <<'RUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/DivineMalice.x86_64" "$@"
RUN
chmod +x "$APPDIR/AppRun" "$APPDIR/usr/bin/DivineMalice.x86_64"
cat > "$APPDIR/divine-malice.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Divine Malice
Comment=An evil god game. It's good to be feared.
Exec=DivineMalice.x86_64
Icon=divine-malice
Categories=Game;StrategyGame;
Terminal=false
X-AppImage-Version=${VERSION}
DESK
# The icon: icon.svg rendered by Godot to a 256 px PNG.
cat > build/icon_png.gd <<'GD'
extends SceneTree
func _initialize() -> void:
	var img := Image.new()
	img.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg"), 1.0)
	img.save_png(OS.get_cmdline_user_args()[0])
	quit()
GD
godot --headless --path . -s build/icon_png.gd -- "$PWD/$APPDIR/divine-malice.png" >/dev/null 2>&1
ln -sf divine-malice.png "$APPDIR/.DirIcon"

if [ ! -f "$RUNTIME" ]; then
	curl -sSL -o "$RUNTIME" https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64
fi
mksquashfs "$APPDIR" build/app.squashfs -root-owned -noappend -comp zstd -quiet
cat "$RUNTIME" build/app.squashfs > "$OUT"
chmod +x "$OUT"
rm build/app.squashfs
# Check the image reads back at the runtime's offset.
unsquashfs -o "$(stat -c %s "$RUNTIME")" -l "$OUT" | grep -q "usr/bin/DivineMalice.x86_64"
echo "Built $OUT"
