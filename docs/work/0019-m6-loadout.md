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
| Orb from a command-applied kill lives one tick less; run line logs only the final pair and counts presses as swaps; toolbar assumes two rows; milestone wording on the interface version | when that code is next touched |
