# 0005 — M2 review fixes (external review of M1/M2)

| # | Review item | Resolution |
| --- | --- | --- |
| 1 | Godot MultiMesh formatting in game-core | Moved to bridge `multimesh.rs` (with a unit test). The core keeps renderer-independent `Entity::render_pos(alpha)`. |
| 2 | Stable identities, lifecycle | Already in M2: generational `EntityId`, stale ids rejected. |
| 3 | Versioned, renderer-independent commands/snapshots/events | Contract v1 no longer contains any renderer layout. The Godot adapter is documented separately in [contracts/snapshot-v1](https://github.com/farhaniqbalta/ElementWeaver/blob/7250298de39867253ade0ad929cce3a7b7ed4202/docs/contracts/snapshot-v1.md). |
| 4 | Replay + hashing | `state_hash` now covers tick, RNG state, player id, pending commands and every entity field (kind, pos, prev_pos, vel, facing, radius, max_speed, accel, intent). New tests: record-then-replay of 900 ticks with random, late and multi-per-tick commands, compared tick by tick; and the hash detects RNG-only divergence. |
| 5 | Reusable buffers, measured | A/B measured: reuse saves ~7–20%; the cost is dominated by transform math and Godot's upload. See [bench/m2-core-sim](../bench/m2-core-sim.md#buffer-reuse-ab-measurement-mac-headless-500-calls-best-of-5). |
| 6 | Opt-in bench, methodology | Was already opt-in. Now reports per-tick sim cost, p99/max, and a self-describing header line. |
| 7 | Toolchain pinning, automated checks | `rust-toolchain.toml`, `rust-version`, a Godot version check in `check.sh`, a headless Godot smoke test (`godot/tests/smoke.gd`, verified to fail on mismatch), and GitHub Actions CI for the Rust checks. Tests are excluded from the iOS export. Details in [ADR 0002](../decisions/0002-toolchain-versions.md). |
| 8 | Spatial stress tests | 10k points vs brute force (incl. out-of-arena points and radii larger than the arena), all points coincident, 50 rounds of rebuild churn, and an opt-in timing test. Grid at 10k: 72 µs rebuild, 247 µs for 10k neighbour queries (Mac release). |

## Verified
- `scripts/check.sh` passes: 19 core unit tests, 4 replay tests, 1 bridge test, and the Godot smoke test.
- iPad: install and launch OK, 120 Hz held up to 10k bouncers, revised bench recorded.

## Not done (out of scope / not needed yet)
- No CI job for the Godot smoke test or the iOS build. It would need macOS runners plus Godot and templates; reconsider if contributors join.
- Commands stay a Rust enum behind `submit_move`. A serialized command format comes when a replay recorder or file is needed.
