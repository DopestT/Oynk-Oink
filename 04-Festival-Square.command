#!/bin/zsh
# OINKOYNK Level 4, Festival Square (Snort). Keep alongside the godot directory.
set -eu
cd "${0:A:h}/godot"
engine=/opt/homebrew/bin/godot
if [[ ! -x "$engine" ]]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
if [[ ! -x "$engine" ]]; then
    echo "Install Godot 4.7 or newer in Applications to play Power Plant."
    exit 1
fi
if [[ ! -d .godot/imported ]]; then "$engine" --headless --path . --import; fi
exec "$engine" --path . res://three/festival_run.tscn "$@"
