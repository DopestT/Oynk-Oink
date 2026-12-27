#!/bin/zsh
# Opens the OINKOYNK Power Plant level straight away.
cd "$(dirname "$0")/godot" && exec /opt/homebrew/bin/godot --path . res://power_plant_run.tscn
