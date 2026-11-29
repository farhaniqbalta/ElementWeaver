# 0003 — Mac-first development, iPad at checkpoints

**Decision:** Develop and test on the Mac day to day. Deploy to the physical iPad at the end of each milestone, and during a milestone only for touch- or performance-sensitive work.

**Why:** The Rust core runs headlessly, and Godot plus the bridge run natively on macOS, so most mechanics can be validated without the device. The free Apple team (7-day profiles, 3 apps per device; see ADR [0002](0002-toolchain-versions.md)) makes frequent installs costly.

**On the Mac (default):**
- `scripts/check.sh` for all core logic tests.
- `scripts/build-bridge.sh macos`, then run `godot/` from the editor or with `Godot --path godot` for visual and interactive checks.
- Mouse-as-touch is enough for single-touch input.
- Relative performance: regressions found on the Mac also apply to the iPad.

**Requires the iPad:**
- Multitouch and the touch-layout playtest (M3b).
- Absolute performance, thermals, frame-time distribution (M4 horde slice, M7 gate, and any perf claim).
- Packaging and signing health: `scripts/build-ios.sh <udid>` at least once per milestone.

**Rule:** A milestone is not done until its "iPad check" line passes. Mac-only performance numbers are never reported as device results.
