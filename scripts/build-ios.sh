#!/usr/bin/env bash
# Repeatable iOS release build + install on a connected iPad.
# Prereqs: Godot 4.7.x + iOS export templates; an "iOS" export preset in
# godot/export_presets.cfg with the Apple team ID and bundle id set.
# Usage: scripts/build-ios.sh [device-id] [--dev]   (device id from `xcrun devicectl list devices`)
#   --dev: include dev cheats (debug-commands feature) for instrumented device testing.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
OUT=build/ios
IPA="$OUT/ElementWeaver.ipa"

[[ -x "$GODOT" ]] || { echo "Godot not found at $GODOT (set GODOT=...)"; exit 1; }
[[ -f godot/export_presets.cfg ]] || { echo "Missing godot/export_presets.cfg: create an 'iOS' preset in the editor"; exit 1; }

DEV=(); DEVICE=""
for a in "$@"; do [[ "$a" == --dev ]] && DEV=(--dev) || DEVICE="$a"; done
scripts/build-bridge.sh ios ${DEV[@]+"${DEV[@]}"}
mkdir -p "$OUT"
"$GODOT" --headless --path godot --import
"$GODOT" --headless --path godot --export-release "iOS" "../$IPA"

if [[ -n "$DEVICE" ]]; then
  xcrun devicectl device install app --device "$DEVICE" "$IPA"
  echo "installed on $DEVICE"
else
  echo "built $IPA (pass a device id to install)"
fi
