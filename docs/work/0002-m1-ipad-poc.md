# 0002 — M1 iPad feasibility PoC (done; device steps completed in work/0003)

## Done
- `game-core`: a fixed 60 Hz `World` with bouncing movers and an input-driven player (index 0).
  - Seeded xorshift RNG.
  - `write_transform2d_buffer` writes the MultiMesh 2D layout, 8 floats per instance.
  - `state_hash` for determinism checks.
  - Tests: determinism, bounds, input clamp, buffer layout.
  - shortcut: plain arrays with no entity store; replaced in M2.
- `godot-bridge` (gdext 0.5.6) exposes a `Sim` RefCounted class:
  - `setup`, `set_mover_count`, `set_player_input`, `step(ticks)`;
  - `transform_buffer` returns a PackedFloat32Array; `last_step_usec`, `player_position`, `tick`.
- `scripts/build-bridge.sh`: builds the macOS dylib and the iOS xcframework (device + simulator, `@rpath` install name) into `godot/bin/` (gitignored).
- Godot project in `godot/`:
  - `main.gd` uses a fixed-step accumulator with a 5-tick catch-up cap and resets on pause/resume;
  - one `mm.buffer` assignment per frame;
  - virtual joystick on the left half of the screen (arrow keys on desktop);
  - overlay: FPS, frame p50/p99, sim µs, buffer µs;
  - buttons for mover count and a GDScript-sim toggle (the microbenchmark).
- `scripts/build-ios.sh`: headless Godot export to `build/ios/ElementWeaver.ipa`, then `devicectl` install.
- Versions in ADR [0002](../decisions/0002-toolchain-versions.md).

## Verified
- `scripts/check.sh` passes.
- iOS device and simulator dylibs build and use the `@rpath` install name.

## Remaining steps at the time (all completed in 0003)
1. Open `godot/` in the editor and confirm `Sim` loads on macOS (F5).
2. Create an "iOS" export preset: your Apple team ID, bundle id. Commit `export_presets.cfg`.
3. Run `scripts/build-ios.sh <device-id>`. Confirm the app runs, the joystick works, and overlay numbers appear.
4. Record Rust vs GDScript at 300/1000/3000 movers in `docs/bench/m1-poc.md`.

## Risks / open
- Not yet verified that Godot 4.7 iOS export embeds a dylib xcframework correctly. Fallback: a staticlib xcframework.
- Unknown whether the Apple Development identity is a paid or free team. A free team means 7-day installs.
- No render interpolation yet (M2), so motion can judder at 120 Hz.
