# 0007 — Input & action semantics (M3b)

**Status:** adopted 2026-11-29. Revised for the game-design review (hybrid aiming, gesture rules, aim modes) and for the **M3b closure review** (manual override by default, intent-bounded assistance).

All durations are ticks (60 Hz). Actions, slots and combos are pack data, and the core owns all timing (requirements §5.1).

**Principle (owner and designer):** *Assist the player's execution, not their decisions.* Assistance only refines an intent the player expressed: the target in front of them, or the direction they dragged.

## Agreed rules
| Topic | Rule |
| --- | --- |
| Commands | `SlotPress{slot, aim}`, `SlotRelease`, `SlotAim{slot, aim}` (drag), `ClearInput`. Actor-agnostic: touch, controller and AI all produce them. Zero aim means assisted. |
| Hybrid aim | **Tap = assisted directional aim.** **Drag = manual precision aim, and manual overrides assistance by default** (`aim_assist_strength` = 0; Point aim is never assisted). Manual assist for `enemy` aim stays available as a configurable option. No hard target lock. Movement and aiming stay independent. |
| Intent-bounded assist (closure review) | A tap's **intent direction** is the current movement direction if moving, else facing. Assistance only picks targets **inside the auto-aim cone around that intent**. There is no fallback to enemies outside it (e.g. behind), and a combo target outside the cone is dropped. With nothing in the cone, the action goes along the intent direction. |
| Aim modes (per action, data) | `enemy` (Strike): assisted toward enemies. `point` (Control/Manipulate): a world position, where tap targets the nearest enemy's spot and drag picks direction and distance. `movement` (Dodge): move intent, else facing, with no assist. Actions **always execute without enemies** (facing, or half range for point). |
| Target continuity | A combo continuation prefers the previous link's target while it is still a valid enemy in range **and inside the intent cone**. |
| No repositioning by assist | Assist changes direction only. It never adds movement toward a target; lunges are data-defined and fixed length. |
| Gesture conflicts | **Strike and Dodge fire on touch-down** (no recognition delay). Dragging while held re-aims only during windup, and a held Strike's heavy upgrade (hold ≥ `hold.ticks`) uses the dragged direction. **Control, Manipulate and Ultimate fire on release**: release without passing the drag threshold is a tap (assisted); with it, manual. So tap vs drag vs hold is never ambiguous for Strike. |
| Element binding | At wind-up start; swaps never change a committed action. |
| Buffer / combos / dodge / meter | One buffered press per actor (`rules.input_buffer_ticks`). Combo via `combo_next` / `combo_window`. Dodge invulnerability ticks are data. Meter from credited damage. |
| Future targets | Fields, projectiles and sources become `point`/target candidates when they exist (M5/M9). The resolver is one function (`World::resolve_aim`), so the change is local. |

## Tunable (data or presentation settings; provisional until the iPad playtest)
- **Pack rules:** `auto_aim_range` 300, `auto_aim_cone_deg` 120, `aim_assist_cone_deg` 30, `aim_assist_strength` **0** (manual is pure by default), `input_buffer_ticks` 8.
- **Per action:** windup, active, recovery, cancels, hold ticks, `point_range`, movement and lunge, `on_hit`.
- **Presentation (`action_pad.gd`):** gesture mode per slot, `drag_threshold_px` 28, `max_drag_px` 120, button layout and angles.

## Known limitation: manual aim on fast actions
Strike's windup is 4 ticks (~67 ms), which is too short to drag-and-re-aim a light strike after touch-down. We **don't add latency** to fix it. Instead:
- light strikes are aimed by *intent*: move or face toward where you want to hit, and the tap assists within that cone;
- drag re-aim is effective for the **held heavy** strike and for presses buffered during another action;
- skills (release-fire) get full manual aim.

Larger gesture changes (e.g. an optional "drag-to-fire" mode for Strike) are deferred to design research.

## Unresolved design questions (research phase; do not implement yet)
- **Continuous casting ergonomics:** how sustained spellcasting feels on touch over long sessions.
- **Hold-to-repeat vs hold-to-heavy** for Strike (hold = heavy; broken for element players from M5a until M6).
- **Combat pacing:** action timings, cooldowns and Ultimate charging for a "casual power fantasy" with minimal casting restrictions.
- **Final ability restrictions:** which cooldowns, costs and meters remain at all.
- **Ultimate trigger:** press-fire vs release-fire.
- **Controller mapping:** the commands already support it; it needs presentation work only.
- Final values for every tunable above, after playtests.
