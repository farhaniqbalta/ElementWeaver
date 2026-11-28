# M1 — iPad feasibility PoC — GATE (Rust/gdext on iOS) — IN PROGRESS (blocked on Godot install)
Scope:
- Godot 4 project `godot/` loads the bridge on macOS and iOS (static lib / .xcframework, `ios` entries in .gdextension).
- 60 Hz core tick with N movers; the bridge returns a packed snapshot; a debug MultiMesh renders it with one buffer call per frame.
- Touch joystick; overlay showing frame, sim and bridge time.
- `scripts/build-ios.sh`: repeatable release export and install. Decide Apple provisioning.
- Microbenchmark: Rust vs GDScript stepping N movers.
Exit: release build runs on the physical M1 iPad; versions pinned in an ADR.
No-go: evaluate the C++ GDExtension fallback.
Prereq: owner installs Godot 4 and its iOS export templates.
