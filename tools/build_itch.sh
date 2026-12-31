#!/bin/sh
# Build the itch.io uploads (Web, Windows, macOS) with Godot 4.7.2 and its export templates.
# Usage: GODOT=/path/to/godot tools/build_itch.sh   (output goes to build/, which git ignores)
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --version | grep -q '^4\.7\.2\.stable' || { echo "Use Godot 4.7.2 stable"; exit 1; }
rm -rf build && mkdir -p build/web build/windows build/macos build/upload
"$GODOT" --headless --path godot --import
"$GODOT" --headless --path godot --export-release "Web" ../build/web/index.html
"$GODOT" --headless --path godot --export-release "Windows" ../build/windows/OINKOYNK.exe
"$GODOT" --headless --path godot --export-release "macOS" ../build/macos/OINKOYNK.zip
(cd build/web && zip -q -9 -r ../upload/oinkoynk-web.zip .)
(cd build/windows && zip -q -9 ../upload/oinkoynk-windows.zip OINKOYNK.exe)
cp build/macos/OINKOYNK.zip build/upload/oinkoynk-macos.zip
ls -l build/upload
