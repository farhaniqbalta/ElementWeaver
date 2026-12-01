# 0019 — M6 element loadout and acquisition

**Status:** **closed by the owner on 2026-12-01** ([M6-CL](../design-decisions.md#m6-cl)); checkpoint protocol unrun. [Device benchmark](../bench/m6.md) passed. PR #15, not merged.
**Decisions:** [M6-D01–D05, M6-X01](../design-decisions.md#m6-d01) · [design](../superpowers/specs/2026-12-01-m6-loadout-design.md) · [plan](../superpowers/plans/2026-12-01-m6-loadout.md) · [ADR 0012](../decisions/0012-m6-pickup-comparison-exception.md).

## What was built
| | Behaviour |
| --- | --- |
| Swap | One button and **Q**; instant, free. An attack in progress keeps its element and shows a ring in it. |
| Heavy | Fixed: element players now get a held heavy, one per element (pack data). |
| Special enemies | Four carrier archetypes with the bulwark's stats; one Earth and one Air in Small Swarm, Swarm Rusher and Lanes. |
| Orbs | Core-owned list: 30 s, claim within 60 px, at most 8. Replace buttons just right of the midline, keys 1 / 2. |
| Hold comparison | World setting: Heavy (default) or Repeat, toolbar toggle. |
| Interfaces | [Snapshot v8](../contracts/snapshot-v8.md); optional pack fields (schema stays 4). |

## Fixed along the way
- The Control and Manipulate buttons read the base action's cooldown, so they looked ready for element players.
- Holding Strike gave no heavy to any element player from M5a ([correction](0016-m5b-earth-air.md#correction-2026-12-01)).
- The dev toolbar was wider than the screen; it now wraps to two rows.
- A touch the system cancelled still counted as a release: it could accept an orb or cast Control, Manipulate or Ultimate. Found in the final review.

## Verification
- `scripts/check.sh`: 276 tests per feature set, smoke (production and dev), feedback, pad (new) and main scene.
- One-off headless script driving the main scene (not committed, so not repeatable from the repository): swap by key and button, replace by key and button, hold toggle restarting the pair, run-line telemetry.
- Mac window screenshots from a second uncommitted script: swap button, orb and Replace buttons, carrier rings, old-element ring, a swept Water heavy, toolbar.
- **Not verified:** play feel; touch on a device; the other three heavies on screen; the orb blink.

## Deviations from the plan
- `ELEMENT_COLORS` lives in `action_pad.gd`, which also draws element colours.
- The pad test counts finished checks, because a GDScript error could otherwise pass silently.
- The toolbar wrap moved the debug text and the joystick's top edge to y 148.

## Not covered
- Owner checkpoint ([protocol](../playtests/M6-checkpoint-protocol.md)); the developer build of `8ed8967` is installed on the reference iPad.
- Pickup-gesture comparison ([ADR 0012](../decisions/0012-m6-pickup-comparison-exception.md)) and two versus three elements ([M6-D01](../design-decisions.md#m6-d01)): both unrun.

## Closure (2026-12-01)
The owner closed M6 ([M6-CL](../design-decisions.md#m6-cl)). Open items carried forward; none was completed by closing. "Proposed" destinations are not owner-stated.

| Item | Carried to |
| --- | --- |
| Checkpoint protocol unrecorded: mis-swaps, accidental or missed offers, supported and handheld use, fatigue, pause and system-cancel on the device | M6.5 gate (proposed) |
| Heavy versus Repeat not decided; default stays Heavy | M6.5 gate (proposed) |
| Pickup-gesture comparison skipped ([ADR 0012](../decisions/0012-m6-pickup-comparison-exception.md)); its retest trigger needs playtest observations that don't exist | M6.5 study (proposed) |
| Whether alternating elements to dodge cooldowns dominates ([M6-D05](../design-decisions.md#m6-d05)) | M6.5 gate (proposed) |
| Environment source (pool) validation not recorded, carried from M5 | before M6.5 |
| Heavy, orb and carrier numbers untuned; a pair holding Earth or Air finds those orbs useless | balancing (M6.5) |
| Feel and layout of the Replace buttons near the right thumb | M6.5 gate (proposed) |
| No benchmark workload swaps, drops orbs or holds a button; thermals unobserved | M7 sustained gate (proposed) |
| Orb from a command-applied kill lives one tick less; run line logs only the final pair; toolbar assumes two rows | when that code is next touched |

## PR #15 technical follow-up
External technical review of `a71fab8` (2026-12-02). No damage, cooldown, duration or balance change; M6 stays closed and unmerged.

| Finding | Disposition | Evidence |
| --- | --- | --- |
| P1.1 stale replacement | **Confirmed, fixed** (`47fe1fc`). A resting finger on "Replace Fire" could replace another element after a second finger (or key 1) took a nearer orb and the first was offered again. Serial and eligibility checks did not stop it. The gesture is now bound to the element it named; no core or contract change, since only a claim can change which element sits at an index, and the UI offers one orb between ticks. | RED→GREEN: `pad_test` `_check_stale_replacement`, `main_input_test` `_check_stale_gesture` (both fail with the old pad) |
| P1.2 held aim | Content already had one hold slot; **now enforced** by pack validation (`454faff`). Stale or unrelated aim orders were already harmless. | RED→GREEN: `an_archetype_may_have_only_one_hold_slot`; evidence (passed before): four ordering tests in `tests/loadout.rs` |
| P1.2 (found while checking overlaps) | **Confirmed, fixed** (`47fe1fc`): lifting or cancelling a second finger on a held Strike released it although the first finger was still down. | RED→GREEN: `_check_two_fingers_on_a_slot`, `_check_move_hold_and_replace` |
| P2.1 encounter reset | Documented as the reset boundary (no events; serials continue). | evidence: `an_encounter_start_clears_orbs_silently_and_keeps_serials_unique` |
| P2.2 serial range | Documented in [snapshot v8](../contracts/snapshot-v8.md); no layout change. | — |
| P2.3 swap telemetry | **Fixed** (`454faff`): `swap_presses` (attempts) and `swaps` (core count of swaps that changed the element). | RED→GREEN: `only_swaps_that_change_the_element_are_counted`; the scene check `_check_swap_counters` was added afterwards |
| P2.4 per-frame calls | No change. The `8ed8967` device run already included the orb query, orb buffer and both snapshot scans at 120 Hz. Limit: bench encounters have no special enemies or orbs, so ring and orb drawing were not measured. | [bench](../bench/m6.md#device) |
| P2.5 multi-touch tests | Added `godot/tests/main_input_test.gd` (dev build, in `check.sh`): joystick, held Strike, Replace, cancel, pause, swap counts. This replaces the uncommitted drive script noted under Verification. | `0394700` |
| P2.6 stale comments | Fixed. | `454faff` |
| Performance | Added the headless M6 stress; state hashes unchanged against the device build, so no device rerun. | [bench](../bench/m6.md#headless-m6-stress-mac-relative) |

**Validation at `0394700`:** `scripts/check.sh` passes (284 tests per feature set; smoke production and dev, feedback, pad, multi-touch, main scene).
**Not verified on the device:** real multi-touch behaviour, the order of iOS touch cancel and focus loss, and these fixes at all: the installed developer build is still `8ed8967`.
