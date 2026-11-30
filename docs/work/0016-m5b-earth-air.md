# 0016 — M5b: Earth/Air, signature, projectiles, Gravity fixture, environment source

**Status:** implemented on branch `m5b-earth-air` (stacked on M5a, PR #10). **M5 exit gameplay evidence is pending** ([identity protocol](../playtests/M5-exit-identity-protocol.md)).
- **Authorization:** the owner said "continue" after the M5a checkpoint ([record](../playtests/M5a-checkpoint-2026-11-30.md)).
- **Plan:** [M5 plan steps 9–14](../milestones/M5-implementation-plan.md#5-step-plan). **Decisions:** [ADR 0011 (proposed), items 11–18](../decisions/0011-phenomena-reactions-manipulate.md).

## Steps
| Step | Delivered | Commit |
| --- | --- | --- |
| 9 | Line shape (oriented segment, exact circle/line overlap); Earth Fault (rupture along the aim, perpendicular shove ÷ mass, fault-line marker); Earth variants (slam, ground shock, fault); snapshot v7 (field stride 14) and oriented line rendering | `1ec7d94` |
| 10 | **Magma seam signature:** fault × hot → a persistent hot damaging line (area denial, no obstacle). Mud trench (Water/Earth). Exact ambiguity check for pinned matchers | `e22e38e` |
| 11 | Projectiles (in the field store); Air Carry/Turn (sector capture, momentum, team takeover); crosswind flow; Air variants; mobile heat patch; `spitter` test enemy | `a01cd9a` |
| 12 | Attraction primitive (`pull`) and a **Gravity data-only fixture** (no new rules); **`pool_east` environment source** (permanent, opt-in per encounter; fire → renewable Steam; Draw pulls wakes out) | `492ac30` |
| 13 | **Six-pair check:** pair tests for Fire/Air, Water/Air and Earth/Air, plus the existing Fire/Water, Fire/Earth and Water/Earth; pair selector (bridge plus **Pair** button) | `618c910` |
| 14a | `concentrated_force` workload (spec v4): the M4 concentrated crowd with real force primitives | `edf4a4c` |
| 14b | Exit evidence: device benchmark ([bench/m5b](../bench/m5b.md)), identity protocol, docs | this |

## Six-pair source-free opportunities (each covered by a test)
| Pair | Opportunity | Test |
| --- | --- | --- |
| Fire/Water | Steam → Draw → Vent pressure burst (L1–L3) | `full_l1_l2_l3_route_steam_draw_vent_pressure_burst` |
| Fire/Earth | Fault through heat → **magma seam** | `fault_through_heat_becomes_a_damaging_magma_seam_signature` |
| Fire/Air | Carry a heat patch → moving fire front | `pair_fire_air_carries_a_heat_patch_as_a_moving_fire_front` |
| Water/Earth | Fault through wet → mud trench | `fault_through_wet_wake_becomes_a_slowing_mud_trench` |
| Water/Air | Carry a wake → shoving wave | `pair_water_air_carries_a_wake_as_a_shoving_wave` |
| Earth/Air | Fault scatter → crosswind herd | `pair_earth_air_scatters_then_herds_with_a_crosswind` |

Whether these are *useful and distinct in play*, and whether Steam dominates, is the open gameplay question for the identity check.

## Automated validation
`scripts/check.sh` passes, including **35 magic tests**, smoke tests (contract v7, pair selector, sandbox pool), the feedback test and the main scene. Mutation-checked: the turn team transfer (plus the M5a set).

## Benchmarks
- **Headless (Mac, relative):** the M4 workloads are identical (defeats and rebuilds). `concentrated_force` tick p99 137 µs. `overlap` p50 158 µs (was 119 in M5a; extra motion, flow and pull passes and mobile heat patches).
- **Device:** **pending.** Attempts failed on device connectivity, lock and auto-lock (see [bench/m5b](../bench/m5b.md)). This is not a claim about performance either way.

## Elemental bending refinement (R51-C01)
The owner clarified that combat is **elemental bending, not ammunition** ([R51-C01](../design-decisions.md#r51-c01), 2026-11-30). This section assesses M5a/M5b against it and records the bounded refinement.

### Assessment of what existed
| Capability | Supports bending? |
| --- | --- |
| Control and Manipulate (heat patch, wake lane, crosswind, Fault, Draw, Vent, Carry/Turn) | **Yes.** Persistent fields that are shaped, moved and redirected after casting. This is already bending: Draw moves water through space, Carry throws and turns, Fault ruptures along a line. Kept as is. |
| Fields with motion (Draw, momentum, flow, pull), line shape, projectiles | **Yes**, as primitives. Projectiles are used only for the spitter test enemy, not the player. |
| Remote actions (point aim) | **Yes.** A point-aim hitbox already lands at a distance. |
| **Ordinary Strike** (all elements) | **No.** Static melee shapes for ~3 active ticks, reach 46–104 px. Nothing extends, sweeps or travels in gameplay. |
| Placeholder Strike drawing | **Misleading.** It drew an arc *sweeping* during the active phase while the gameplay arc hit its full width on the first tick. That is decoration standing in for missing behaviour. |

### Implemented (unvalidated in play)
- **Primitive: progressive action hitbox.** These optional fields interpolate the existing hitbox across the active phase (progress 0 on the first active tick, 1 on the last):
  - Circle `offset_to` travels (a rolling front or a remote point moving out); `radius_from` grows.
  - Arc `range_from` extends (stream, whip); `band` hits only the outer ring (a travelling wave front); `sweep_deg` turns the sector (a sweeping arc).

  With the fields absent, behaviour is exactly as before. Each target is still hit once per action, with the existing hitstop, knockback and commitment semantics. Load validation rejects geometry that would skip space between ticks.
- **Presentation** draws the authoritative geometry at the same progress (windup shows the start; the active phase shows the shape tested this tick; a faint path shows a front's route). The fake sweep was removed. `feedback_test` pins the GDScript copy of the formula.
- **Earth Strike:**
  - stage 1 is a **rolling rupture front** from 40 to 220 px along the aim (it was a 66 px slam);
  - stage 2 is a **remote eruption** 170 px out that swells from 20 to 56 px radius.

  Both stay heavy (slow windup, big knockback) and keep the stance lunge removed.
- **Air Strike:**
  - stage 1 is a **sweeping gust**: a 50° window turning across 110°, reach 150 (it was 84);
  - stage 2 is a **pressure wave**: a 50 px band travelling from 50 to 230 px.

  Both are fast, with low hitstop so the front doesn't stall.
- **Combo window defect fixed (pre-existing since M5a):** after an element variant finished, the post-recovery combo window was read from the variant, which defines none, so it was 0. Only cancel-window presses chained; a press just after recovery restarted at stage 1. The window now comes from the base action, like the next stage already did. This also changes Fire/Water: a press within 10 ticks of recovery now continues the chain, as the base data intended.
- **Tests:** a unit test for travel, extension, band, sweep and static invariance; gameplay tests that the Earth front hits a near and a far target once each and the Air sweep hits targets on both sides. Mutation-checked: freezing progress fails both. **Shipped-pack tests** for both stages:
  - Earth: the front rolls over a target at 40 and reaches 170; the remote eruption lands at 170 and spares 40; stage 2 chains.
  - Air: the sweep hits both sides at ±60°; the wave reaches 220; stage 2 chains.
  - A test that the combo continues after recovery (mutation-checked).
- **Validation:** progressive fields require at least 2 active ticks. Windup shows the full swept or final footprint, and the aim line extends to the action's real reach.

### Proposed for review (not implemented)
**Fire/Water Strike** (M5a content passed its checkpoint, so it is unchanged). With the primitive these are data-only:

| Stage | Fire | Water |
| --- | --- | --- |
| 1 | **Flame stream:** arc range 50→160, 30° (extending) | **Water whip:** arc range 60→180, 20° (extending, strong shove) |
| 2 | **Sweeping flame arc:** 50° window sweeping −140°, reach 120 | **Broad sweep:** 60° window sweeping 120°, reach 130, mass shove |
| 3 (finisher) | **Travelling fire front:** 50 px band out to 260 px | **Travelling wave:** band out to 240 px |

- Leaving a heat patch or wake behind a finisher (existing `outputs`) would give strikes manipulable aftermath. It also feeds automatic Steam and the "Steam dominates" risk, so it's a review decision, not a default.

**New primitive (for review):** a **piercing travelling field** (`projectile.pierce` plus a bounded, hashed per-field hit list).
- **Benefit:** a wave becomes a phenomenon that outlives the action, so Air can carry it and reactions can touch it ("manipulate after casting").
- **Cost:** one field per Strike and a ≤16-entry hit list per field. Strike would also fail silently at `max_phenomena` unless a fallback is designed.

**Hold-to-channel stream:** ties into the open hold-to-repeat vs hold-to-heavy comparison; not started.

**Earth/Air finisher (stage 3)** is still the shared melee circle. It's a candidate for an Earth eruption ring or Air vortex once the stage 1–2 feel is reviewed.

### Architecture and performance
- The progressive hitbox adds one interpolation per active hitbox per tick. The candidate query widens to the maximum reach over the phase (≤ 230 px for the new strikes), still through the spatial grid. No new state and no snapshot change.
- **Headless:** M4 workloads give identical defeats and rebuilds. Zeroing Earth/Air Strike damage didn't change `concentrated_force` defeats (1,539). The new Earth/Air geometry is therefore **not load-tested** by any workload; the cause is not investigated (possibly long Fault/shock actions absorbing the 12-tick Strike presses). Its cost is estimated by analysis only. `overlap` still exercises the unchanged Fire/Water strikes.
- **Device:** pending (see above).

### Validation questions (for the identity check)
All are **unanswered**; no gameplay validation is claimed:
- Does casting feel like commanding an element rather than firing ammunition?
- Does Strike have meaningful reach?
- Does each element behave differently? Do attacks flow into one another?
- Does movement stay responsive?
- Are spatial consequences predictable?
- Do attacks create manipulation opportunities?
- Is ordinary combat satisfying without reactions?

These questions were added to the [identity protocol](../playtests/M5-exit-identity-protocol.md).

## Not done, deferred, open
- **M5 exit identity playtest:** not run (owner).
- **ADR 0011:** proposed.
- **Not built:** Air/Earth Ultimate variants (Ultimate stays shared); the thermal updraft (owner chose 3A); Wildfire, walls and terrain (deferred).
- **Gravity:** a test-pack fixture only, not shipped content.
- **Pair selector:** a testing aid until M6 loadout rules.
- **Visual direction:** R11.1 and the presentation decision remain unauthorized; all visuals are placeholders.
- **Tuning:** all values provisional; M4 balancing deferred to M6.5.
