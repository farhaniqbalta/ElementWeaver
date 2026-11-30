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

## Not done, deferred, open
- **M5 exit identity playtest:** not run (owner).
- **ADR 0011:** proposed.
- **Not built:** Air/Earth Ultimate variants (Ultimate stays shared); the thermal updraft (owner chose 3A); Wildfire, walls and terrain (deferred).
- **Gravity:** a test-pack fixture only, not shipped content.
- **Pair selector:** a testing aid until M6 loadout rules.
- **Visual direction:** R11.1 and the presentation decision remain unauthorized; all visuals are placeholders.
- **Tuning:** all values provisional; M4 balancing deferred to M6.5.
