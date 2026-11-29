# 0007 — Input & action semantics (M3b)

**Status:** adopted 2026-11-29. The owner chose: **every feel option is configurable; auto-aim for now.** Everything below is a default stored in pack data or presentation settings.

All durations are in **ticks** (60 Hz, 1 tick ≈ 16.7 ms). Actions, slots and combos are pack data, and the core owns all timing (requirements §5.1). The presentation only renders phases.

## Commands (actor-agnostic; AI uses the same ones)
- `SlotPress { slot, aim }` and `SlotRelease { slot, aim }`.
  - `slot` is an index into the actor's slot table, defined in the pack per archetype. The default table has five slots: strike, control, manipulate, dodge, ultimate.
  - `aim` is an optional direction; zero means "auto".
- `ClearInput`: releases held slots, empties the input buffer and zeroes the move intent. The bridge sends it on app pause/resume, together with the presentation clearing touch state.

## Action model (pack data)
Each action has:
- **phases:** `windup`, `active`, `recovery` (ticks);
- **hitbox** during active: `circle` (offset along aim, radius) or `arc` (range, angle). Each target is hit at most once per action instance, through `deal_damage`, so the team filter and attribution apply;
- **move policy:** `free` (steering continues, with a speed multiplier), `rooted` (no steering; momentum decays), or `lunge` (fixed velocity along aim for N ticks);
- **cancel windows:** `[{from, to, into: [slot names]}]`, in action-local ticks;
- **invulnerable:** `[from, to]` (used by dodge);
- **cooldown** (starts when the action starts), **meter cost**, and **combo link** `next` with a `combo_window`.

## Defaults (tunable data)
| Topic | Default |
| --- | --- |
| Input buffer | One buffered press per actor, kept for **8 ticks** (~133 ms). A newer press replaces an older one. It runs at the first legal moment (cancel window or action end). |
| Element binding | At **wind-up start**: the action instance stores `loadout.active()`. Swapping later never changes a committed action. |
| Combos | Pressing the same slot during the current action's cancel window or `combo_window` advances `next`; otherwise the chain restarts. The chain survives element swaps (requirements §2). |
| Dodge | Universal; **invulnerable ticks 2–12**; lunge; cancels out of most wind-ups and recoveries (per-action data). |
| Ultimate | A meter (0–100) that gains **per point of damage dealt (credited)**; the cost is the full meter. Reaction gain hooks in at M5. A candidate rule, as requirements §2 says. |
| Control / Manipulate | Placeholder actions on the same primitives (wide low-damage area, short pull-style lunge) until fields exist (M5). |
| Latency target | Input-to-active ≈ `windup` + 1 tick + interpolation. Strike windup defaults to **4 ticks**. Measured on the iPad (the ADR 0004 revisit trigger). |

## Design principle (owner)
> **Assist the player's execution, not their decisions.** Players should spend their mental energy discovering elemental combos, positioning and expressing creativity, not fighting the touchscreen to aim.

So assistance only ever *refines* an intent the player expressed: the target in front of them, or the direction they dragged. It never picks a target the player didn't point toward, and strength 0 is always available.

## Owner decisions (2026-11-29)
"Keep these configurable; use auto-aim for now."

| Topic | Implemented default | How it stays configurable |
| --- | --- | --- |
| Aim | **Hybrid aiming** (owner-approved): contextual assist with manual override. **Tap** = auto-aim: the nearest enemy within `rules.auto_aim_range` inside the `auto_aim_cone_deg` facing cone, else the nearest in range, else facing. **Manual** (non-zero aim) = the player's direction, pulled toward an enemy only inside the narrow `aim_assist_cone_deg` by `aim_assist_strength`. Ties go to the lower entity index; deterministic. | All angles, ranges and strengths are pack rules. The drag gesture and its thresholds are presentation settings. **None are final until the physical-iPad playtest.** |
| Tap vs hold | Fire **on press**. The action's `hold { ticks, into }` cancels into the heavy variant if the slot is still held. | Per-action data. A release-triggered variant would be a new data flag. |
| Move while attacking | `movement.speed_mul` 0.4 with a short `lunge` on the active frames for strikes; dodge is `speed_mul` 0 plus a long lunge. | Per-action `movement` (0 = rooted, 1 = full movement). |
