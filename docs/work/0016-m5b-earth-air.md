# 0016 — M5b: Earth/Air, signature, projectiles, Gravity fixture, environment source

**Status:** implemented on branch `m5b-earth-air` (PR #11 to `main`; M5a, PR #10, merged 2026-11-30). Device benchmark done. The Earth/Air concentrated-crowd case was measured later, after a workload fix ([correction](../bench/m5b.md#correction-2026-11-30-m5-hardening), [result](../bench/m5-hardening.md#device)). **M5 exit gameplay evidence is pending** ([identity protocol](../playtests/M5-exit-identity-protocol.md)).
- **Authorization:** the owner said "continue" after the M5a checkpoint ([record](../playtests/M5a-checkpoint-2026-11-30.md)).
- **Plan:** [M5 plan steps 9–14](../milestones/M5-implementation-plan.md#5-step-plan). **Decisions:** [ADR 0011 (adopted 2026-11-30), items 11–20](../decisions/0011-phenomena-reactions-manipulate.md).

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
- **Device (iPad, release, spec v5)** (`concentrated_force` actually ran Fire/Water: [correction](../bench/m5b.md#correction-2026-11-30-m5-hardening)): all 7 workloads × 3 modes hold 120 Hz with no frame over 16.7 ms and tick p99 ≤ 1.31 ms, including `overlap` and `concentrated_force` with the new strikes ([bench/m5b](../bench/m5b.md)).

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

### Owner answers, then built (2026-11-30)
The answers are recorded in [design-decisions](../design-decisions.md#elemental-bending-clarification-owner-2026-11-30):
1. progressive hitbox accepted;
2. Fire/Water apply;
3. residue provisional, also an upgrade idea;
4. piercing field accepted;
5. finishers yes;
6. channel stream recorded as a candidate, **not built**.

**Fire/Water strikes** (stages 1–2 changed *after* the M5a checkpoint, so that checkpoint's evidence doesn't cover them):

| Stage | Fire | Water |
| --- | --- | --- |
| 1 | **Flame stream:** reach extends 50→160, 30° | **Water whip:** reach extends 60→180, 20°, strong shove |
| 2 | **Sweeping flame arc:** 50° window sweeping −140°, reach 120 | **Broad sweep:** 60° window sweeping 120°, reach 130 |

Lunges were removed; the casts are planted and reach out.

**Finishers** (`strike_3` element variants, all four elements):

| Element | Finisher |
| --- | --- |
| Fire | A close flare (fallback hit) and a **piercing fire wave** (480 px/s, about 290 px of travel) that leaves a **heat patch** 220 px out |
| Water | A close splash and a **piercing tide wave** (big shove) that leaves a **wake** 200 px out |
| Air | A close gust and a **piercing gale** (fast, strongest shove) |
| Earth | A **seismic ring:** a 45 px band spreading all round from 50 to 210 px (hitbox only; Earth acts on the ground) |

**Primitive: piercing travelling field.** `projectile.pierce`:
- The field passes through, hitting every non-team actor it touches once, in slot order.
- Hits are stored as generation-safe ids in a per-field list (hashed, and kept when Air carries the wave).
- The wave **ends after 16 hits**.
- Waves are tagged only `mobile` with `on_carry`, so Air can carry or turn them. They have **no hot/wet tags**: the Steam rule would otherwise consume them mid-flight, and they'd become Vent/Draw targets nobody approved. Reaction hooks come from the residue.
- **Fallback:** each finisher keeps a close hit that lands even when the field store is full (tested). The wave spawns beyond that hit's reach.
- Placeholder colours for the waves come from the phenomenon name.

**Tests (shipped pack):**
- Fire/Water stage 1 reaches out yet stays narrow; stage 2 sweeps both sides and chains.
- All four finishers reach a target only they can reach, exactly once.
- Residue appears.
- Three bodies are hit once each; 17 packed bodies → 16 hit, then the wave ends.
- A full field store still gives the close hit.
- Mutation-checked: pierce turned into consume, and the hit list disabled.

**Known limits:**
- Waves pass through map colliders (fields don't collide).
- A carried wave keeps its hit list, so it can't re-hit a body. This follows from the code (carry doesn't touch the list) but isn't separately tested.
- All values are first guesses; residue balance is deferred ("adjust or balance again later").

**Owner impression (informal, 2026-11-30):** "okay the combat is way better now". This is not the identity check ([note](../playtests/M5-bending-impression-2026-11-30.md)).

### Architecture and performance
- The piercing field adds one bounded hit list (≤ 16 ids) per wave and one grid query per wave per tick. A finisher adds at most 2 fields (wave and residue).
- The progressive hitbox adds one interpolation per active hitbox per tick. The candidate query widens to the maximum reach over the phase (≤ 230 px for the new strikes), still through the spatial grid. No new state and no snapshot change.
- **Headless (spec v5, Mac, relative):** the M4 workloads give identical defeats and rebuilds.
  - `overlap`: 2,266 defeats, ~199 fields, tick p99 409 µs.
  - `concentrated_force`: 1,722 defeats (finisher waves now land); ~8 fields. *Correction: this ran Fire/Water ([correction](../bench/m5b.md#correction-2026-11-30-m5-hardening)).*
  - This run's timings were noisier on unchanged workloads too, so compare them only within a run.
- **Before the finishers** (*explained later: the workload ran Fire/Water, [correction](../bench/m5b.md#correction-2026-11-30-m5-hardening)*): zeroing Earth/Air Strike damage didn't change `concentrated_force` defeats (1,539). The new Earth/Air geometry is therefore **not load-tested** by any workload; the cause is not investigated (possibly long Fault/shock actions absorbing the 12-tick Strike presses). Its cost is estimated by analysis only. `overlap` still exercises the unchanged Fire/Water strikes.
- **Device:** measured; see Benchmarks.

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
- **ADR 0011:** adopted 2026-11-30 (owner-delegated).
- **Not built:** Air/Earth Ultimate variants (Ultimate stays shared); the thermal updraft (owner chose 3A); Wildfire, walls and terrain (deferred).
- **Gravity:** a test-pack fixture only, not shipped content.
- **Pair selector:** a testing aid until M6 loadout rules.
- **Visual direction:** R11.1 and the presentation decision remain unauthorized; all visuals are placeholders.
- **Tuning:** all values provisional; M4 balancing deferred to M6.5.

## Correction (2026-12-01)
The R51-C01 follow-up said "the aim line extends to the action's real reach". That is **wrong for element strikes**: the bridge's `player_slot_action` returns the base action, so the drag preview ignores element variants. The wind-up telegraph on the actor is correct. **Fixed** with the [Ultimate refinement](../superpowers/specs/2026-12-01-m5-ultimates-design.md#8-presentation-placeholder): the preview now uses the element variant.

From `51e4084` (M5a step 5) until the [M6](../superpowers/specs/2026-12-01-m6-loadout-design.md) fix, a player with an element got **no held heavy**: the upgrade read `hold` from the element variant, which has none. The M5 owner verdicts were therefore given without a heavy.
