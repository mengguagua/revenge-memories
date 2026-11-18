#!/bin/bash
set -euo pipefail
repo_root=$(cd "$(dirname "$0")/../.." && pwd)
qa_tmp=$(mktemp -d /private/tmp/traits-render.XXXXXX)
trap 'rm -rf "$qa_tmp"' EXIT
xcrun clang -dynamiclib -framework Cocoa "$repo_root/actual/tools/background_guard.m" -o "$qa_tmp/guard.dylib"
export DYLD_INSERT_LIBRARIES="$qa_tmp/guard.dylib"
capture_script="res://tools/capture_progression_traits.gd"
if [ "${1:-}" = "normal-play" ]; then capture_script="res://tools/play_progression_traits.gd"; shift; fi
if [ "${1:-}" = "map-review" ]; then capture_script="res://tools/review_battle_trait_ui.gd"; shift; fi
/Applications/Godot.app/Contents/MacOS/Godot --path "$repo_root/actual" --audio-driver Dummy --rendering-method gl_compatibility --log-file /private/tmp/traits-render.log --script "$capture_script" -- "$@"
