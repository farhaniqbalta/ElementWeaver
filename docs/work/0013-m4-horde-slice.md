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

## PR #7 engineering review (reviewed commit `4631550`)
Every finding was verified against `4631550` before it was changed. "Fails on original" means the new test was run against the reviewed commit's implementation and failed there.

| Finding | Verified | Root cause | Change | Regression tests |
| --- | --- | --- | --- | --- |
| P1.1 Admission vs retargeting | Confirmed | Committed attackers were counted against `brain.target`, which retargeting can change mid-windup. The reservation moved, and a second attacker could be admitted on the original target. | `Brain::attack_target` (hashed) is captured at admission and counted for the whole commitment. It is released when the attack is no longer committed (completion or cancel), when the admitted target is gone, or when the attacker dies. | `retarget_during_windup_keeps_total_cap_reservation`, `..._role_cap_reservation` (two allied targets; fail on original) |
| P1.2 Attack range before path | Confirmed | The in-range branch requested attacks without a path check, so lunges and bites fired at targets behind walls. Hitboxes ignore obstacles, so damage could land through walls. | Clear-path check first. An AI with `attack_needs_clear_path` (default true) never requests a blocked attack and navigates instead. `false` is kept for future obstacle-passing abilities. Damage-vs-obstacle semantics documented in ADR 0010 §7. | `target_in_range_behind_wall_is_not_attacked_and_enemy_navigates_around` (fails on original), `unobstructed_attack_is_unchanged` |
| P1.3 Encounter replacement | Confirmed | `start_encounter` kept live actors with group indices into the previous definition. With fewer groups, `run_spawner` would index out of bounds. | Transition policy: tear down the previous encounter's actors first (slot order, Despawned only). A rejected start changes nothing. `workload::maintain` relies on it. | `replacing_encounter_with_fewer_groups_tears_down_previous_actors` (fails on original), `rejected_encounter_transition_changes_nothing`, `encounter_replacement_replays_identically` |
| P1.4 Benchmark metric | Confirmed, plus a second defect | `sim_us/tick` was the frame sim time divided by ticks that frame. **Additionally found:** horde frame p50/p99/max and over-16.7 counts used the HUD's rolling 600-frame buffer, about the last 5 s of each 20 s window. | The bridge records individual `World::step` durations (bounded, 4,096 samples), plus clock-dropped ticks. Bench lines report `tick_us`, `over8.33`/`over16.7` over the whole window, and `dropped_ticks`. The old metric is renamed `sim_frame_us_per_tick`. Instrumentation never touches simulation state. v0 device numbers are kept and labelled historical. Workload spec bumped to v1. | Smoke: tick samples equal ticks run, ordered percentiles, reset works. Clock unit test for dropped ticks. |
| P2.1 Spawn placement | Confirmed | `place_clear` corrected positions but never validated them, so an actor could spawn inside a too-narrow gap. | The corrected position is validated. A blocked one is rejected deterministically, counted (`rejected`), and consumes budget. | `spawn_position_still_blocked_after_correction_is_rejected` (fails on original) |
| P2.2 Clearance vs radius | Confirmed (the test pack violated it) | Nothing tied nav-class clearance to actor radius. | Pack validation: clearance ≥ base radius of every AI archetype in that class (test pack rusher moved to a `large` class). Runtime radius modifiers are not re-validated (documented). | `nav_class_clearance_must_fit_actor_radius` |
| P2.3 Unreachable vs obstructed | Confirmed | Without a field direction, the actor fell back to direct pursuit and pushed into walls indefinitely. | `FlowField::reachable`: direct pursuit only when a path exists (goal cell); hold when unreachable. | `unreachable_target_does_not_cause_wall_pushing_pursuit` (fails on original) |
| P2.4 `multi_kills` label | Confirmed | It counted actions with 3+ **hits**. | Split into `multi_hit_actions` (3+ hits) and `multi_kill_actions` (3+ defeats credited during the action). | Manual: telemetry is GDScript |
| P2.5 Telemetry sampling | Confirmed | Pressure maxima were sampled every 6 render frames. | The bridge samples near/enclosure/committed after every simulation tick (`run_stats`), outside benchmark workloads. | Smoke: `run_stats` exposed |
| P2.6 Rusher-hit attribution | Confirmed | Lookup in the current snapshot missed a rusher that hit and was then defeated in the same frame. | Rusher identity comes from spawn/despawn event history, processed in event order. | Manual: telemetry is GDScript |
| P2.7 Spawn budget bounds work | Verified, no change | — | Per tick, the spawner does one O(live) count; wave expansion (≤ `count` requests per due wave, queue ≤ 2 × `live_cap` ≤ 1,000 shipped) plus a sort only when requests are added; and at most `max_spawns_per_tick` (≤ 40 shipped) spawns or rejections. Shipped encounters stay within that. Concerns are recorded below for M7. | — |

**Decisions (superseded below, 2026-11-30):** the external reviewer supported attacker hitstop once per instance, two collision passes and the ADR 0010 architecture. They stay **Proposed** pending owner adoption. Tuning values are unchanged.

### Validation after corrections
- `scripts/check.sh` passes: fmt; clippy with both feature sets; 64 core, 27 action, **22 horde**, 4 replay and 2 bridge tests under both feature sets; production and dev smoke tests (now including tick and run stats); the decorative-feedback test in both flavours; and the main scene loading headless.
- Six of the new horde tests fail against `4631550`. The other three (unobstructed attack, rejected transition, replacement replay) confirm behaviour that was already correct.
- Headless benchmark comparison: [bench/m4 v1](../bench/m4-horde.md#v1-results-pr-7-review-corrections). p50 is +10–15 µs per tick from the clear-path check; p99 and max did not regress.
- **Device rerun (v1, reference iPad):** done on the second attempt; the first was refused because the iPad was locked.
  - No frame over 16.7 ms across complete windows; ≤ 0.5% of frames over 8.33 ms.
  - True tick p99 1.02 ms at 300 and 1.31 ms at 500; no tick over 4 ms; no dropped ticks.
  - Details: [bench/m4 v1](../bench/m4-horde.md#device-reference-ipad-spec-v1).

### Deferred technical debt (for M7)
- **Repeated full scans per tick:** spawner live count, encounter status, the think pass, `pressure_metrics` and `committed_attacks`. Fold them into one pass, or keep counters, if they show up at the M7 sustained gate.
- **Spawner queue:** re-sorted on every wave expansion; `Vec::drain` of the spawned prefix.
- **Hitboxes ignore static obstacles** (ADR 0010 §7).
- **`feedback.gd`** is the largest presentation cost (~0.75–1.0 ms per frame on device).
- **Nav rebuild:** ~0.25 ms on device, two classes per goal-cell change.
- **Tick samples** cap at 4,096 per reset (~68 s). Longer sustained runs need a histogram.

### Remaining owner decisions
- Player fail state.
- Pilot criteria, tolerances and protocol, with the designer.
- All tuning values.

## Final engineering review and owner decisions (2026-11-30)
- **External engineering re-review of `75c2f8f`: approved.** There were no further merge-blocking findings. The P1 findings are resolved, and the P2 resolutions are accepted for M4. Scalability concerns remain in the M7 backlog above.
- **Owner decisions:**
  - **Adopted:** [ADR 0010](../decisions/0010-horde-ai-navigation.md), the ADR 0008 attacker-hitstop amendment, and the two collision passes.
  - **Player defeat** stays **provisional**: the end panel with Repeat / Change setup / Stop. The final fail-state design is unresolved.
  - **Pilot protocol:** the owner accepted the [draft](../playtests/M4-protocol-draft.md) for running the device pilot. Directional criteria, tolerances and the sample plan are still agreed with the designer after the pilot, before formal review.
- **Unchanged:** enemy health, action timings, pressure profiles and fixture compositions are provisional. The v1 benchmark results and the v0 caveats in [bench/m4](../bench/m4-horde.md) stand. Deferred research and technical debt are preserved.
- **Status:** engineering approved. **Gameplay acceptance is not claimed** and is pending the pilot and formal playtest. M4 is not closed, PR #7 is not merged, and M5 has not started.

## Pilot round 1 and fixture tuning (2026-11-30)
- **Owner pilot:** "control is good, but i felt like we need more enemies". Three runs, all cleared in under 25 s with little damage taken. Record: [playtests/M4-pilot-2026-11-30](../playtests/M4-pilot-2026-11-30.md).
- **Owner chose** denser crowds and longer encounters. The play fixtures were retuned with pack data only (roughly 4× totals, extra waves of about 50 s, Dense peaking near 360 live). Pressure profiles, enemy stats and actions are unchanged. Values remain provisional.
- **Benchmark:** the `dense` workload now replays the frozen `bench_dense` (the pre-pilot composition), so the v1 device results stay comparable. Its headless run matched exactly (570 defeats, 565 nav rebuilds). Capturing the tuned designed Dense fixture on device is pending, at final characterization.

## M4 gameplay gate: owner-approved exception (2026-11-30)
Recorded under [ADR 0009](../decisions/0009-gameplay-quality-gates.md) and [DR-D03](../design-decisions.md#dr-d03). The three outcomes are tracked independently.

| Outcome | Result |
| --- | --- |
| 1. Required experiment (M4 gameplay acceptance protocol) | **Partial.** One pilot round, one participant (the owner), three runs. Lanes was not played, and the tuned fixtures have not been played. No formal session was run. Directional criteria and tolerances were not agreed with the designer. |
| 2. Intended experience | **Inconclusive.** Supporting: the owner reported controls good, and large crowd clears occurred (23 defeats in one action). Contrary or unknown: population and pressure were too low (all runs under 25 s, 0–14 damage taken), and criteria 3, 4, 9, 10 and 11 have no direct observations. |
| 3. Owner-approved scope exception | **Approved by the owner, 2026-11-30:** "okay we can balance the gameplay later, approve for now". |

- **Bounded continuation:** M4 is accepted as engineering-complete, with gameplay provisional. Balancing (populations, pressure, timings, enemy health) is deferred. This exception authorizes only that continuation. It does not mark the experiment complete, and engineering and performance gates still apply.
- **Risks:** pressure and population, rusher readability, approach-pattern choices, defeat readability and voluntary replay are unvalidated. R5.1 and M5 will build on an untuned slice.
- **Follow-up:** a balance pass and a re-pilot of the tuned fixtures (including Lanes), then designer agreement on criteria and tolerances, then the formal session in the [protocol](../playtests/M4-protocol-draft.md).
- **Retest trigger (proposed; the owner may change it):** before the M4 results are supplied to R5.1 as its input, and in any case no later than the M6.5 gameplay gate.
- **Characterization item resolved (2026-11-30):** the tuned designed Dense fixture was captured on device (`dense_designed`, run `20261129T172839Z-B4259836`). It holds 120 Hz, with no frame over 16.7 ms and tick p99 ≤ 0.93 ms ([bench/m4](../bench/m4-horde.md#device-tuned-designed-dense-fixture-spec-v2-2026-11-30)).
