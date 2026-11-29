#!/usr/bin/env bash
# Run the in-app benchmark sweep on an installed iPad build and print the results.
# The iPad must be unlocked. Usage: scripts/bench-ios.sh <device-id> [seconds=35]
set -euo pipefail
D="$1"; SECS="${2:-35}"
BUNDLE=dev.elementweaver.poc
OUT=$(mktemp -d)
# "++" is Godot's user-args separator; devicectl swallows "--".
perl -e "alarm $SECS; exec @ARGV" xcrun devicectl device process launch \
  --device "$D" --console --terminate-existing "$BUNDLE" ++ --bench >/dev/null 2>&1 || true
xcrun devicectl device copy from --device "$D" --domain-type appDataContainer \
  --domain-identifier "$BUNDLE" --source Documents/bench.txt --destination "$OUT/bench.txt" >/dev/null
cat "$OUT/bench.txt"
