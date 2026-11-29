# 0010 — M3b revised for the game-design review (sections 2–4, M3b gate)

| Review item | Resolution | Evidence |
| --- | --- | --- |
| Hybrid aim: tap assisted, drag manual, manual overrides, no hard lock | `World::resolve_aim`, a single read-only resolver; `SlotAim` for drags; `action_pad.gd` drag gestures | `manual_aim_is_assisted_only_inside_assist_cone`, `slot_aim_reaims_only_during_windup`, gesture test |
| Target continuity in combos | `Combo.target` and `ActionInstance.target`; the continuation prefers them | `combo_prefers_previous_target` (mutation-checked) |
| No repositioning by assist | Assist only changes direction; lunges are data | ADR 0007 |
| Execute without enemies; targets include positions | `AimMode::Point` with `point_range` (half range when no target) | `point_actions_target_locations_and_work_without_enemies` |
| Dodge along movement | `AimMode::Movement` | `dodge_follows_movement_direction_and_manual_overrides` |
| Purpose-respecting assist | Per-action `aim` mode in pack data | pack v2 doc |
| Controller and configurable manual aim without duplicate logic | Same commands for every input source | ADR 0007 |
| Tap / drag / hold conflicts; no hold delay on normal attacks | Strike and Dodge fire on press; skills fire on release; hold upgrade keeps the dragged aim | ADR 0007 gesture rule; gesture test (press emits immediately) |
| Feedback foundation | Core: hitstop and knockback (`on_hit`). Presentation: flash, sound, camera, trails, telegraph, reticle | `hitstop_freezes_attacker_and_target_then_knockback_applies` (mutation-checked), `hitstop_keeps_buffered_input_and_static_ignores_knockback`, `impact_is_deterministic`; screenshot |
| Contract sufficiency review | Contract v4 (hitstop, reach); feedback table in [snapshot-v4](../contracts/snapshot-v4.md). Remaining gap: no "evaded/immune" event | ADR 0008 |
| Touch layout holistically | Frequency-based placement (Dodge beside Strike, Ultimate furthest); all values tunable | screenshot |
| Element-switch ergonomics prototype | `SelectElement` command plus chips between Strike and the arc. Dev builds start with fire and water. Dropping elements is not on screen | `select_element_prototype_switches_active_element`; gesture test (chip → active = water) |
| M3b gameplay gate | Added to [M3b](../milestones/M3b-actions-touch.md) | — |

## Verified
- `scripts/check.sh` passes: 54 core unit, 25 action, 4 replay (now with SlotAim and SelectElement in the random input) and 2 bridge tests, under both feature sets; production and dev smoke tests (contract v4).
- **Synthetic touch tests (Mac):**
  - Strike emits its press on touch-down, before any movement;
  - a drag on Strike emits re-aim;
  - Manipulate emits press plus release only on lift (manual aim after a drag, zero after a tap);
  - 5 buttons plus a joystick finger = 6 touches;
  - a chip tap switches the active element in the core.
- **Gotcha:** window focus-in clears local touches, by design for pause/resume. A finger held across startup is dropped.
- **Mac screenshot:** hit flash, active arc sweep, targeting reticle, health bar, chips, layout.

## Recommendations held back (complexity or performance)
- Per-entity presentation hitstop, decoupled from the core: rejected. It would be a second timing model, and core-owned hitstop is cheap.
- Hit-reaction animations and stagger: deferred to M4. They need enemy behaviour.
- Targeting fields and projectiles: deferred to M5/M9, when those entities exist. The resolver is one function.

## iPad check: PENDING (device locked)
