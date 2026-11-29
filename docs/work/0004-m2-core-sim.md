# 0004 — M2 core simulation foundation

## Done (crates/game-core/src)
| Module | What |
| --- | --- |
| `vec2.rs` | Minimal Vec2 (no math dependency). |
| `rng.rs` | Seeded xorshift32. |
| `entity.rs` | Generational `Entities` store: `EntityId{index, generation}`, stale ids rejected, LIFO slot reuse, stable slot-order iteration. `Kind` {Player, Bouncer} selects movement behaviour only. |
| `spatial.rs` | Uniform grid rebuilt with a counting sort (flat arrays, no per-cell Vecs); `query(p, r, f)`. |
| `clock.rs` | 60 Hz fixed step, max 5 catch-up ticks (backlog dropped), `alpha()` for interpolation, pause clears the backlog. |
| `command.rs` | `CommandQueue`: applies at the target tick in (tick, submit order); late commands apply next tick. |
| `world.rs` | `World::step`: commands → player accel/decel (momentum) → integrate → bounds (bouncers reflect, player stops) → facing follows velocity → symmetric circle separation via grid → tick++. Also spawn/despawn with events, `query_radius`, `state_hash`. |
| `snapshot.rs` | Contract v1 buffers; see [contracts/snapshot-v1](https://github.com/farhaniqbalta/ElementWeaver/blob/7250298de39867253ade0ad929cce3a7b7ed4202/docs/contracts/snapshot-v1.md). |

- **Bridge** (`crates/godot-bridge`): `Sim` uses the core clock: `advance(delta)`, `submit_move`, `set_paused`, `transform_buffer` (interpolated, persistent PackedFloat32Array), `entity_ints/floats`, `drain_events`, `state_hash`, `CONTRACT_VERSION`.
- **Godot** `main.gd`:
  - no timing logic of its own;
  - drains events every frame;
  - sets `instance_count` only when it changes;
  - GDScript comparison sim removed (M1 settled that);
  - bench is opt-in (button, or the `--bench` user arg).
- `scripts/bench-ios.sh <udid>`: launches with `++ --bench` and pulls the results.
- Decisions: [ADR 0004 interpolation latency](../decisions/0004-interpolation-latency.md).

## Verified
- `scripts/check.sh`: 18 core tests pass, covering:
  - entity reuse;
  - grid vs brute force;
  - clock cap and pause;
  - command ordering;
  - momentum, decel and facing;
  - future commands;
  - collision separation, bounce and bounds;
  - query after spawn/despawn;
  - events and snapshot layout.
- Replay tests (`tests/replay.rs`): 1200 ticks, 300 bouncers, spawn/despawn churn and a scripted command log give bit-identical hashes; changed input diverges.
- Mac: the sandbox renders correctly (screenshot check: rotated, sized quads; player ring).
- **iPad check:** installs and launches, and holds 120 Hz up to 10k bouncers. See [bench/m2-core-sim](../bench/m2-core-sim.md).

## Notes / carry forward
- Collision is one soft separation pass per tick, so dense crowds can still overlap slightly. Fine for now; revisit with horde tuning in M6.
- `Grid::rebuild` clones `cell_start` (one allocation per rebuild, 2 rebuilds per tick). Optimise only if M6 profiling shows it.
- The movement command is submitted every frame; a future replay recorder should record only changes.
- Gotchas: devicectl swallows `--`, so use `++` for Godot user args. An install failed once with "connection reset"; a retry worked.
