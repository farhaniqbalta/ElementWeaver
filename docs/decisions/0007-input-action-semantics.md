# 0007 — Input & action semantics (M3b)

**Status:** adopted 2026-11-29. Revised the same day for the game-design review (hybrid aiming, gesture rules, aim modes).

All durations are ticks (60 Hz). Actions, slots and combos are pack data, and the core owns all timing (requirements §5.1).

**Principle (owner and designer):** *Assist the player's execution, not their decisions.* Assistance only refines an intent the player expressed: the target in front of them, or the direction they dragged.

## Agreed rules
| Topic | Rule |
| --- | --- |
| Commands | `SlotPress{slot, aim}`, `SlotRelease`, `SlotAim{slot, aim}` (drag), `ClearInput`. Actor-agnostic: touch, controller and AI all produce them. Zero aim means assisted. |
| Hybrid aim | **Tap = assisted directional aim.** **Drag = manual precision aim, and manual always overrides assistance.** No hard target lock. Movement and aiming stay independent. |
| Aim modes (per action, data) | `enemy` (Strike): assisted toward enemies. `point` (Control/Manipulate): a world position, where tap targets the nearest enemy's spot and drag picks direction and distance. `movement` (Dodge): move intent, else facing, with no assist. Actions **always execute without enemies** (facing, or half range for point). |
| Target continuity | A combo continuation prefers the previous link's target while it is still a valid enemy in range. |
| No repositioning by assist | Assist changes direction only. It never adds movement toward a target; lunges are data-defined and fixed length. |
| Gesture conflicts | **Strike and Dodge fire on touch-down** (no recognition delay). Dragging while held re-aims only during windup, and a held Strike's heavy upgrade (hold ≥ `hold.ticks`) uses the dragged direction. **Control, Manipulate and Ultimate fire on release**: release without passing the drag threshold is a tap (assisted); with it, manual. So tap vs drag vs hold is never ambiguous for Strike. |
| Element binding | At wind-up start; swaps never change a committed action. |
| Buffer / combos / dodge / meter | One buffered press per actor (`rules.input_buffer_ticks`). Combo via `combo_next` / `combo_window`. Dodge invulnerability ticks are data. Meter from credited damage. |
| Future targets | Fields, projectiles and sources become `point`/target candidates when they exist (M5/M9). The resolver is one function (`World::resolve_aim`), so the change is local. |

## Tunable (data or presentation settings; provisional until the iPad playtest)
- **Pack rules:** `auto_aim_range` 300, `auto_aim_cone_deg` 120, `aim_assist_cone_deg` 30, `aim_assist_strength` 0.6, `input_buffer_ticks` 8.
- **Per action:** windup, active, recovery, cancels, hold ticks, `point_range`, movement and lunge, `on_hit`.
- **Presentation (`action_pad.gd`):** gesture mode per slot, `drag_threshold_px` 28, `max_drag_px` 120, button layout and angles.

## Unresolved (owner and designer)
- Final values for all of the above, after the playtest.
- Whether the Ultimate should be press-fire instead of release-fire.
- A controller mapping. The commands already support it; it needs presentation work only.
