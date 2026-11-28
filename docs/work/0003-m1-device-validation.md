# 0003 — M1 device validation (gate passed)

## Done
- Installed the Godot 4.7.2 export templates. Verified on macOS (headless smoke test) that the `Sim` extension loads and steps correctly.
- `godot/export_presets.cfg` "iOS" preset:
  - team `YP5Q47APNV` (free), bundle `dev.elementweaver.poc`;
  - export method Development, identity "Apple Development".
- Placeholder `godot/icon.png`; the export fails without an icon.
- `scripts/build-ios.sh <udid>` performs the full repeatable path: Rust xcframework → headless export → IPA → `devicectl` install.
- Startup benchmark sweep in `main.gd`; results go to `user://bench.txt`, because Godot `print()` doesn't reach the devicectl console on iOS.
- Results: [bench/m1-poc](../bench/m1-poc.md). Versions pinned: [ADR 0002](../decisions/0002-toolchain-versions.md).

## Gotchas found
- The identity's parenthesised ID (Q6T5L42ADA) is **not** the team ID. Use the certificate OU (YP5Q47APNV).
- Free team limit: 3 apps per device. The owner approved removing `ipadcasttest` from the iPad.
- The first headless `--import` crashed once inside MoltenVK SPIRV→MSL conversion; the rerun was clean. Watch for it in scripts.

## Carry to M2
- Bridge buffer copy is the main Rust overhead; reuse a persistent PackedFloat32Array.
- The bench sweep always runs at launch; make it opt-in.
- Touch joystick not yet hand-tested on device. Check it during the M3 touch playtest.
