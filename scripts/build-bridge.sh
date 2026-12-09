#!/usr/bin/env bash
# Build the Rust GDExtension for macOS and iOS (device + simulator xcframework) into godot/bin/.
# Always an optimized (release) build. --dev adds the `debug-commands` feature (dev cheats)
# for instrumented testing; production builds omit it, so cheats don't exist at all.
# Usage: scripts/build-bridge.sh [macos|ios|all] [--dev]   (default: all, production)
set -euo pipefail
cd "$(dirname "$0")/.."
WHAT=all; FEATURES=()
for a in "$@"; do
  case "$a" in
    --dev) FEATURES=(--features debug-commands) ;;
    macos|ios|all) WHAT="$a" ;;
    *) echo "unknown arg: $a"; exit 2 ;;
  esac
done
LIB=libelementweaver.dylib
OUT=godot/bin
mkdir -p "$OUT"

build() { cargo build -p godot-bridge --release --target "$1" ${FEATURES[@]+"${FEATURES[@]}"}; }

if [[ "$WHAT" == macos || "$WHAT" == all ]]; then
  build aarch64-apple-darwin
  rm -f "$OUT/libelementweaver.macos.dylib" # a copy over a loaded dylib keeps its cached signature: macOS then kills Godot at launch
  cp "target/aarch64-apple-darwin/release/$LIB" "$OUT/libelementweaver.macos.dylib"
fi

if [[ "$WHAT" == ios || "$WHAT" == all ]]; then
  build aarch64-apple-ios
  build aarch64-apple-ios-sim
  TMP=$(mktemp -d)
  for t in aarch64-apple-ios aarch64-apple-ios-sim; do
    mkdir -p "$TMP/$t"
    cp "target/$t/release/$LIB" "$TMP/$t/$LIB"
    # Cargo leaves an absolute build path as install name; iOS needs @rpath.
    install_name_tool -id "@rpath/$LIB" "$TMP/$t/$LIB"
  done
  rm -rf "$OUT/elementweaver.ios.xcframework"
  xcodebuild -create-xcframework \
    -library "$TMP/aarch64-apple-ios/$LIB" \
    -library "$TMP/aarch64-apple-ios-sim/$LIB" \
    -output "$OUT/elementweaver.ios.xcframework" >/dev/null
  rm -rf "$TMP"
fi
echo "bridge built: $WHAT ${FEATURES[*]:-production}"
