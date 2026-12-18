#!/usr/bin/env bash
# Rust checks always (both bridge feature sets); Godot version pin + headless smoke tests
# against a production build (cheats must be absent) and a dev build when Godot is installed.
set -euo pipefail
cd "$(dirname "$0")/.."
cargo fmt --all --check
cargo clippy --workspace --all-targets -- -D warnings
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace
cargo test --workspace --all-features

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
GODOT_PIN="4.7.2.stable" # ADR 0002
if [[ -x "$GODOT" ]]; then
  ver=$("$GODOT" --version | tail -1)
  [[ "$ver" == "$GODOT_PIN".* ]] || { echo "Godot $ver does not match pin $GODOT_PIN"; exit 1; }
  scripts/build-bridge.sh macos >/dev/null
  "$GODOT" --headless --path godot --import >/dev/null 2>&1 || true # first import can flake (ADR 0002 notes)
  "$GODOT" --headless --path godot -s res://tests/smoke.gd -- --mode=production
  "$GODOT" --headless --path godot -s res://tests/feedback_test.gd
  "$GODOT" --headless --path godot -s res://tests/pad_test.gd
  "$GODOT" --headless --path godot -s res://tests/water_vfx_test.gd
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/water_main_test.gd
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/arena_test.gd
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/warm_up_test.gd
  "$GODOT" --headless --path godot -s res://tests/earth_vfx_test.gd
  "$GODOT" --headless --path godot -s res://tests/air_vfx_test.gd
  "$GODOT" --headless --path godot -s res://tests/fire_vfx_test.gd
  "$GODOT" --headless --path godot -s res://tests/ranged_vfx_test.gd
  "$GODOT" --headless --path godot -s res://tests/fusion_vfx_test.gd # positions only with a window: run it without --headless
  "$GODOT" --headless --path godot -s res://tests/character_test.gd
  "$GODOT" --headless --path godot -s res://tests/hero_pose_test.gd
  "$GODOT" --headless --path godot -s res://tests/jelly_layer_test.gd
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/character_main_test.gd
  # Leave the dev build in place for local editor use.
  scripts/build-bridge.sh macos --dev >/dev/null
  "$GODOT" --headless --path godot -s res://tests/smoke.gd -- --mode=dev
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/earth_main_test.gd # needs the dev pulse and spawn
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/air_main_test.gd # needs the dev spawn
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/fire_main_test.gd # needs the dev spawn
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/jelly_main_test.gd # needs the dev spawn
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/ranged_main_test.gd # needs the dev spawn
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/fusion_main_test.gd
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/vfx_lifecycle_test.gd # needs the dev spawn and pulse
  "$GODOT" --headless --path godot -s res://tests/feedback_test.gd # dev: adds the unseen-defeat case
  # Multi-touch through the real main scene; needs debug spawns.
  "$GODOT" --headless --path godot --fixed-fps 60 -s res://tests/main_input_test.gd
  # The main scene must load and run a few seconds without script errors.
  out=$("$GODOT" --headless --path godot --quit-after 300 2>&1)
  if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" <<<"$out"; then
    echo "$out" | grep -E "SCRIPT ERROR|Parse Error|Failed to load|at:" ; echo "MAIN SCENE FAIL"; exit 1
  fi
  echo "MAIN SCENE OK"
else
  echo "Godot not found; skipped Godot smoke tests"
fi
