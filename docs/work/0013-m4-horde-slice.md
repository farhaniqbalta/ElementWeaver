# 0013 — M4 horde combat slice

**Status:** implementation complete for review on branch `m4-horde-slice`.
- **Automated validation:** passes.
- **Device benchmark characterization:** done on the reference iPad.
- **Gameplay acceptance:** **not claimed and pending.** It needs the device pilot, owner and designer agreement on criteria, and the formal playtest ([protocol draft](../playtests/M4-protocol-draft.md)).

Spec: [M4](../milestones/M4-horde-slice.md). Decisions: [ADR 0010](../decisions/0010-horde-ai-navigation.md), plus an [ADR 0008 amendment](../decisions/0008-combat-feedback-ownership.md).

## What was built
| Area | Implementation |
| --- | --- |
| Maps | Pack schema v3 `maps` (`map.rs`): world size, AABB and circle colliders, spawn points, source placements, validated at load. Walkability per movement class. Static push-out. `SetObstacle` command. The viewport-driven `setup(size)` is retired. Contract: [gameplay pack v3](../contracts/gameplay-pack-v3.md). |
| Navigation | `nav.rs`: shared multi-source flow field per (attacking team, nav class). Integer bucket-queue Dijkstra with stable goal/neighbour ties. Full rebuild only when goal cells or obstacles change, with timing in `World::diagnostics`. |
| AI | `brain.rs`: core think pass issuing ordinary commands in slot order. Retarget cooldown, line-of-sight steering otherwise flow field, hold in range. AI aims are non-zero (no auto-aim scan; committed windup direction). |
| Admission and pressure | Per-target `max_attackers`, per-role caps, `attack_gap_ticks`. Profiles `default` and `harder` are pack data. |
| Spawning | `spawner.rs` / `encounter.rs`: `front` and `lanes` patterns with jitter, live cap, per-tick budget, bounded queue (overflow counted), per-group `max_alive`, encounter status and clear. |
| Roles and fixtures | Fragile `swarm` (health 4, bite) and scarce `rusher` (42-tick directional windup, committed 10-tick lunge, 54-tick recovery). Fixtures `small_swarm`, `swarm_rusher`, `lanes` and `dense` share one graybox. |
| Death | Unchanged and immediate. Decorative defeat rings use the previous frame's snapshot positions; actors that spawned and died between frames get no ring (documented fallback). Events carry no positions. |
| `query_radius` | Reuses scratch storage, so there is no per-call allocation. |
| Presentation | Camera over the map world. Fixture and pressure selection, Restart and Sandbox. A neutral end panel (Repeat / Change setup / Stop). Disc instances with a facing notch and per-archetype colour (one MultiMesh). Enemy windup telegraphs and rusher lunge lanes. Capped impact audio. Health-bar toggle. Nav and spawn debug views. Per-run telemetry in `user://playtest_runs.txt`. `--fixture=` launch argument. |
| Bench | [Workload spec v0](../bench/horde-workload.md). Shared `workload.rs`, headless `examples/horde_bench.rs`, Godot `--bench --bench-mode=horde`, and `scripts/bench-ios.sh <udid> <secs> horde`. Contract [snapshot v5](../contracts/snapshot-v5.md) (record layout unchanged). |

## Bugs found and fixed during M4
- **Attacker hitstop lock** (pre-existing; surfaced by continuous spawns). New targets entering a long active hitbox (Ultimate) kept refreshing the attacker's hitstop, freezing the player indefinitely. The attacker now freezes once per action instance. Regression test mutation-checked. ADR 0008 amended.
- **Actor stuck in an unwalkable cell** had no goal and idled forever (rushers pressed against walls). `goal_at` now falls back to the cheapest walkable neighbour, else the straight-line nearest goal.
- **Dense crowds interpenetrated** with one collision pass. There are now two order-independent passes.
- **`build-ios.sh` installed a stale IPA** when Xcode's IPA export failed (Godot exits 0). It now uses only artifacts from the current run, falling back to the signed archive app.
- **`check.sh` never loaded `main.gd`**, so a parse error slipped through. It now runs the main scene headless and fails on script errors.

## Automated validation
`scripts/check.sh` passes: fmt; clippy with both feature sets; 63 core unit, 27 action, 13 horde and 4 replay tests, plus 2 bridge tests, under both feature sets; production and dev smoke tests (encounter and workload worlds through the bridge); the decorative-feedback test; and the main scene loading headless.

The decorative-feedback test (`godot/tests/feedback_test.gd`, mutation-checked) covers:
- **Independence:** an identical state hash with defeat rings and health bars on vs off.
- **Timing:** rings appear on the frame the deaths are drained, one per defeated actor with a cached position.
- **Fallback (dev builds):** an actor that spawns and dies between frames produces no ring and no error.

M4 tests cover:
- map validation, wall and pillar collision, crowds against walls;
- multi-goal routing with stable ties, and routing around walls;
- retarget cooldown and replacement of a dead target;
- deterministic field rebuild after an obstacle change;
- admission caps under churn, with the cap isolated from the attack gap (mutation-checked);
- spawner budget, cap, front spread and bounded clear;
- a 400-actor concentrated crowd (finite, bounded, outside walls, deterministic);
- dense same-tick defeats (no lingering commitments or hits from the dead);
- encounter replay hashes;
- workload replay determinism;
- unwalkable-cell goal fallback;
- the hitstop-lock regression.

## Device characterization (reference iPad, release)
- **120 Hz held** in every workload. Zero frames over 16.7 ms; worst frame 12.07 ms.
- **Sim p99:** 0.95 ms at 300 enemies and 1.22 ms at 500.
- **Flow-field rebuild:** ~0.25 ms.
- **`feedback.gd`:** the largest presentation cost, ~0.75–1.0 ms average.
- **Health bars:** no measurable cost under the damaged-only default. The worst case, a bar on every actor, adds ~0.2 ms per frame at 300–500 and holds 120 Hz, so bars stay in the benchmark.
- **Historical bouncer sweep:** slower at high counts because of the second collision pass, and 120 Hz still held.

Details and raw logs: [bench/m4](../bench/m4-horde.md).

## Not done, deferred or open
- **Gameplay acceptance (criteria 1–12):** not run. The pilot, criteria agreement and formal playtest are owner and designer steps.
- **Comparisons:**
  - E01, E03 and E06 are ready to run.
  - E02, E04, E05 and E07 are not run and deferred unless material ([protocol](../playtests/M4-protocol-draft.md#comparisons-r41--r041-d02)).
- **Player defeat:** shows the end panel with Repeat. Final fail-state design is unresolved and needs an owner decision; not decided here.
- **Not instrumented:** thermal state, GPU time and memory (M7 owns the sustained gate). Only the debug HUD overlay was measured.
- **Offscreen entries not instrumented.** Realized pressure covers attack concurrency (`max_committed`), body blocking (`near60`) and enclosure (blocked directions of 8). It does not count enemies entering the camera view shortly before attacking. Spawn points sit on the map edges, outside the camera's view around the player. The pilot should note "attacked from off-screen" moments by observation; add a counter if they recur.
- **iOS signing:** the free-team profile no longer includes this Mac, so the IPA step fails and the build uses the signed archive app instead. Refreshing the profile in Xcode would restore IPA export.
- **Out of scope, as specified:** windup interruption, third role, poise or stagger, crowd forces, elements, and M5 work. R5.1, R8.1 and R11.1 were not started.
- **All tuning values are provisional:** counts, health, damage, timings, pressure caps, colours and ring timing.
