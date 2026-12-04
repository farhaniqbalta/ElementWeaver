# Horde workload spec v2 (M4)

**Version:** `WORKLOAD_SPEC_VERSION = 2` in `crates/game-core/src/workload.rs`.
- **v2 (pilot round 1):** adds `dense_designed`, the tuned designed Dense fixture. v1 workloads are unchanged.
- **v1 (PR #7 review):** workloads, input script and windows are unchanged. AI behaviour was corrected (admission reservations, clear-path attacks, encounter teardown, spawn validation), and device measurement was corrected:
  - true per-tick samples;
  - frame statistics over the whole window;
  - frames over 8.33 ms;
  - dropped ticks.
- **v0 results are historical** ([bench/m4](m4-horde.md#corrections-to-the-v0-device-metrics)). Bump it on any change to the workloads, their encounters, the input script, or measurement windows.

The headless Rust runner (`cargo run --release -p game-core --example horde_bench -- all 60`) and the Godot app (`--bench --bench-mode=horde`; on device, `scripts/bench-ios.sh <udid> 280 horde`) replay the **same** deterministic workload code against the shipped pack.

## Setup (all workloads)
- **Pack:** `packs/gameplay/elemental/pack.json` (schema v3).
- **Arena:** map `graybox`, 2400×1600, `nav_cell` 32, six static colliders (3 boxes, 3 pillars), nine spawn points.
- **Seed:** 42.
- **Player:** `bench_player` at the map's `player_start`. It has the same speed, radius and actions as `player`, with `max_health` 1,000,000 so it survives the whole window.
- **Pressure:** the `default` profile (`max_attackers` 2, rusher cap 1, `attack_gap_ticks` 30, `retarget_ticks` 30).
- **Enemies are attack-capable:** every enemy runs the AI think pass (targeting, flow-field movement, range checks, admission requests) every tick. Admission limits concurrent commitments, as in designed play.

## Replayed player input (per tick)
Every press is a tap (press and release on the same tick) with zero aim, so Strike, Control and Manipulate use contextual assisted aim.

| Input | Schedule |
| --- | --- |
| Move | Moving workloads: direction angle = tick × 0.01 rad, magnitude 0.8 (a slow roaming circle, ~10.5 s per turn). Concentrated workload: no movement. |
| Strike | Every 12 ticks (combo chains). |
| Manipulate | Every 45 ticks (phase 5). |
| Control | Every 75 ticks (phase 20). |
| Ultimate | Every 60 ticks (phase 30). It fires only when the meter is full. |
| Dodge | Every 180 ticks (phase 90). |

## Workloads
| Name | Encounter | Mix and churn |
| --- | --- | --- |
| `horde300` | `bench_300` | `live_cap` 300, budget 30 spawns/tick. Swarm waves of 120 over 6 edge lanes every 30 ticks (unlimited). 3 rushers every 120 ticks, at most 15 alive. Kills by the player are refilled immediately (spawn/despawn churn). |
| `horde500` | `bench_500` | The same with `live_cap` 500, budget 40, swarm waves of 160, at most 25 rushers. |
| `concentrated300` | `bench_concentrated` | 300 swarm spawned within 140 units of the player (spawn point `center`), refilled every 60 ticks. The player stands still. Exercises dense same-cell collision and query cost. Repeat with the real M5 force primitive when it exists. |
| `dense_designed` | `dense` (the designed fixture as currently tuned) | After pilot round 1: 630 swarm + 4 rushers in 6 groups over ~50 s, live cap 400. The device window (3 s warm-up + 20 s) covers the early peak (~360 live, two 200/160 fronts). The headless default warm-up (600 ticks) skips it. Record the pack commit with each capture, because the fixture changes with balancing. |
| `dense` | `bench_dense`: a frozen copy of the pre-pilot designed Dense fixture. The designed `dense` fixture is retuned during pilots without changing this workload | 90-swarm front (north), 2 rushers, then a 70-swarm front (south), under default pressure. **Benchmark-only cycling:** once every wave has run and at most 2 actors remain, the stragglers are removed and the encounter restarts, so defeat bursts recur through the window. |

## Move workloads (spec v8, M6.1b/EH01)

`WORKLOAD_SPEC_VERSION = 8` adds six workloads; earlier workloads are unchanged. Each one uses one move for the whole window in `bench_500` (seed 42, `default` pressure), with the inputs of `crates/game-core/tests/heavy_dodge_stress.rs`. The caster stands still (the ride steers by movement), selects its element on tick 0, and uses no other slot. Quick mode (`scripts/bench-ios.sh <udid> <secs> quick`) runs these six and `horde500`, damaged health bars only.

| Name | Caster, element | Input |
| --- | --- | --- |
| `heavy500_fire` | `bench_mage`, Fire | Strike held from tick 0 (Fire Breath channel); aim turns 0.03 rad/tick, re-aimed every 4 ticks. |
| `heavy500_water` | `bench_mage`, Water | The same (Water Barrage). |
| `heavy500_air` | `bench_earth`, Air | The same (Air heavy), among ~200 seeded heat/wake fields. |
| `dodge500_air` | `bench_earth`, Air | Dodge held from tick 0 (the ride); movement turns 0.03 rad/tick. |
| `dodge500_earth` | `bench_earth`, Earth | A Stone Bastion 80 px ahead every 40 ticks; a dodge (Seismic Leap) at it every 30 (aim angle tick × 0.01). |
| `monument500` | `bench_earth`, Earth | Strike held 20 ticks then released every 60 (Monument Drive); aim turns 0.03 rad/tick. |

## Measurement
- **Headless (sim only, any machine):** 600 warm-up ticks, then the window (default 60 s = 3,600 ticks). Reports per-tick step time, live count, nav rebuild count and cost, events per tick, deaths, the realized-pressure maxima (`near60`: enemies within 60 units of the player; `enclosure`: blocked directions of 8), and the final state hash (determinism check). **Mac numbers are relative only** (ADR 0003).
- **Godot / device:** each workload runs three times, with health bars `damaged` (default: damaged actors only), `off` and `all` (worst case: a bar per actor): 3 s warm-up, then a 20 s window. Header fields: run id, mode, device model, OS, Godot version, build type, contract, renderer, screen Hz, windows, seed, overlay (`hud`: the debug label is visible). Per phase it records:
  - frame ms p50/p99/max and frames over 8.33 ms (120 Hz budget) and over 16.7 ms, all over the **whole** window (v0 used a rolling 600-frame buffer, about the last 5 s of 20);
  - **`tick_us` p50/p99/max:** individual `World::step` durations measured in the bridge (Rust), plus ticks over 4 ms and ticks dropped by the clock's catch-up cap;
  - `sim_frame_us_per_tick` (avg/p99): the v0 metric renamed. It is a frame's total sim time divided by the ticks run that frame, so it averages ticks within a frame and is not an individual tick sample;
  - MultiMesh buffer capture (`buffer_us`);
  - snapshot reads (`entity_ints` + `entity_floats`, `snapshot_us`);
  - presentation cost (`feedback_us` = `feedback.gd` update plus `_draw`, which includes health bars);
  - events per frame (avg/max, i.e. defeat bursts);
  - nav rebuild count and cost within the window.
- **Not instrumented:** GPU time, memory and thermal state. Record device temperature conditions by hand. The sustained 30-minute memory and thermal gate belongs to M7.
- The historical bouncer sweep remains available (`--bench`, `scripts/bench-ios.sh <udid> 90 legacy`) for comparison with the M1–M3b records.
