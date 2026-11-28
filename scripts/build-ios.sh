#!/usr/bin/env bash
# Repeatable iOS release build + install on a connected iPad.
# Prereqs: Godot 4.7.x + iOS export templates; an "iOS" export preset in
# godot/export_presets.cfg with the Apple team ID and bundle id set.
# Usage: scripts/build-ios.sh [device-id]   (device id from `xcrun devicectl list devices`)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
OUT=build/ios
IPA="$OUT/ElementWeaver.ipa"

[[ -x "$GODOT" ]] || { echo "Godot not found at $GODOT (set GODOT=...)"; exit 1; }
[[ -f godot/export_presets.cfg ]] || { echo "Missing godot/export_presets.cfg: create an 'iOS' preset in the editor"; exit 1; }

scripts/build-bridge.sh ios
mkdir -p "$OUT"
"$GODOT" --headless --path godot --import
"$GODOT" --headless --path godot --export-release "iOS" "../$IPA"

if [[ $# -ge 1 ]]; then
  xcrun devicectl device install app --device "$1" "$IPA"
  echo "installed on $1"
else
  echo "built $IPA (pass a device id to install)"
fi
