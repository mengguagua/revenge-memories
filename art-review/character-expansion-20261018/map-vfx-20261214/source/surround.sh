#!/bin/bash
set -euo pipefail
review=$(cd "$(dirname "$0")/.." && pwd)
repo_root=$(cd "$review/../../.." && pwd)
guarddir=$(mktemp -d /private/tmp/mapfx-guard-dec14.XXXXXX)
xcrun clang -dynamiclib -framework Cocoa "$repo_root/actual/tools/background_guard.m" -o "$guarddir/guard.dylib"
export DYLD_INSERT_LIBRARIES="$guarddir/guard.dylib"
cat > "$guarddir/probe.gd" <<'PROBE'
extends SceneTree
func _initialize():quit(0 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")=="1" else 1)
PROBE
/Applications/Godot.app/Contents/MacOS/Godot --headless --path "$repo_root/actual" --log-file "$guarddir/probe.log" --script "$guarddir/probe.gd"
/Applications/Godot.app/Contents/MacOS/Godot --path "$repo_root/actual" --audio-driver Dummy --rendering-method gl_compatibility --log-file "$review/qa/surround.log" --script "$review/source/surround.gd"
if rg -q 'SCRIPT ERROR|^ERROR:' "$review/qa/surround.log"; then exit 1; fi
