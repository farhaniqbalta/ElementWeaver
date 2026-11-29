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
  # Leave the dev build in place for local editor use.
  scripts/build-bridge.sh macos --dev >/dev/null
  "$GODOT" --headless --path godot -s res://tests/smoke.gd -- --mode=dev
else
  echo "Godot not found; skipped Godot smoke tests"
fi
