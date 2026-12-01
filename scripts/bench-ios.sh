#!/usr/bin/env bash
# Run the in-app benchmark sweep on an installed iPad build and print the results.
# Each run gets a unique id; results are accepted only if the pulled file carries that id
# and its completion line (rejects stale files from earlier runs and incomplete runs).
# The iPad must be unlocked.
# Usage: scripts/bench-ios.sh <device-id> [seconds=60] [mode=legacy|horde|quick] [app args...]
#   app args, e.g. --bench-only=horde500_ea,ult500_ea --earth-vfx (developer build)
#   legacy: historical bouncer sweep (M1-M3b baseline); horde: M4+M5 workloads (spec v7, ~13 min: 11 workloads x 3 health-bar modes);
#   quick: only overlap + concentrated_force (changed since the last device run), damaged bars, ~1 min.
set -euo pipefail
D="$1"; SECS="${2:-60}"; MODE="${3:-legacy}"
EXTRA=("${@:4}")
BUNDLE=dev.elementweaver.poc
RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$(uuidgen | cut -c1-8)"
OUT=$(mktemp -d)
echo "bench run_id=$RUN_ID" >&2
# "++" is Godot's user-args separator; devicectl swallows "--".
# The launch is killed after $SECS (it waits for app exit); completion is checked below.
( perl -e "alarm $SECS; exec @ARGV" xcrun devicectl device process launch \
  --device "$D" --console --terminate-existing "$BUNDLE" ++ --bench "--bench-id=$RUN_ID" "--bench-mode=$MODE" ${EXTRA[@]+"${EXTRA[@]}"} \
  >"$OUT/launch.log" 2>&1 ) 2>/dev/null || true
grep -q "Launched application" "$OUT/launch.log" || { echo "launch failed:" >&2; cat "$OUT/launch.log" >&2; exit 1; }
xcrun devicectl device copy from --device "$D" --domain-type appDataContainer \
  --domain-identifier "$BUNDLE" --source Documents/bench.txt --destination "$OUT/bench.txt" >/dev/null 2>&1 \
  || { echo "no bench.txt on device (run incomplete?)" >&2; exit 1; }
if ! grep -q "^BENCH-HEADER run_id=$RUN_ID " "$OUT/bench.txt" || ! grep -q "^BENCH done run_id=$RUN_ID$" "$OUT/bench.txt"; then
  echo "stale or incomplete results (expected run_id=$RUN_ID); try a longer timeout or unlock the iPad. Got:" >&2
  head -2 "$OUT/bench.txt" >&2
  exit 1
fi
cat "$OUT/bench.txt"
