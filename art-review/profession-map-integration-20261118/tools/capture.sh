#!/bin/bash
set -euo pipefail
repo_root=$(cd "$(dirname "$0")/../../.." && pwd)
map_capture_tmp=$(mktemp -d /private/tmp/revenge-profession-map-guard.XXXXXX)
trap 'rm -rf "$map_capture_tmp"' EXIT
xcrun clang -dynamiclib -framework Cocoa "$repo_root/actual/tools/background_guard.m" -o "$map_capture_tmp/guard.dylib"
export DYLD_INSERT_LIBRARIES="$map_capture_tmp/guard.dylib"
cat > "$map_capture_tmp/probe.gd" <<'PROBE'
extends SceneTree
func _initialize():quit(0 if OS.get_environment("CHRONO_BACKGROUND_GUARD_ACTIVE")=="1" else 1)
PROBE
/Applications/Godot.app/Contents/MacOS/Godot --headless --log-file "$map_capture_tmp/probe.log" --path "$repo_root/actual" --script "$map_capture_tmp/probe.gd"
/Applications/Godot.app/Contents/MacOS/Godot --path "$repo_root/actual" --audio-driver Dummy --rendering-method gl_compatibility --log-file "$repo_root/art-review/profession-map-integration-20261118/source/render.log" --script "$repo_root/art-review/profession-map-integration-20261118/tools/capture.gd"

if rg -q "SCRIPT ERROR|^ERROR:" "$repo_root/art-review/profession-map-integration-20261118/source/render.log"; then exit 1; fi
