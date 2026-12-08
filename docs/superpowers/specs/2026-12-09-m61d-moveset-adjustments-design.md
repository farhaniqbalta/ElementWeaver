# M6.1d: moveset adjustments (design)

**Date** 2026-12-09 · **Branch** `m6.1d-moveset-adjustments` from `main` (after M6.2) · **Size** small: seven adjustments to existing moves.

## Intent

The owner played the moves with the effects on and some read wrong: ground effects arrive before the wave that makes them, a perfectly round storm looks unnatural, the Earth effects are oversized, and the Earth jump does not feel like a jump.

## Changes

| # | Move | Change | Layer |
| --- | --- | --- | --- |
| 1 | Water dodge | A held glide with steering, like the Air dodge: invulnerable only at the start, release to stop. **One** puddle, dropped where the glide ends (as today). The Water Ski effect lasts as long as the hold. | core data, effect |
| 2 | Water attack 3 | The puddle appears when the wave ends, where it ends. | core, effect |
| 3 | Fire attack 3 | The ground fire appears when the fire wave ends, where it ends. | core, effect |
| 4 | Water ultimate | The cloud and its shadow get a ragged, drifting edge (about ±15 %). **The hit circle, damage and rain pools do not change.** | shaders |
| 5 | Earth dodge | About 180 px instead of 90. The character rises in an arc over its shadow and lands when the hit lands; invulnerability covers the whole jump. | core data, presentation |
| 6 | Earth manipulate (fault) | Low broken ground, about ankle height, clearly lower than an enemy. Damage and knockback unchanged. | effect |
| 7 | Earth control (wall) | Lower, about half the present height, still reading as a wall. What it blocks is unchanged. | effect |

Distances, heights and edge amount are tunable values with these defaults.

## Rules for 2 and 3

- The puddle's timing and position follow the core's wave, and the effects follow the core (contract v9). No effect paints its own early puddle.
- A wave stopped early (a wall, the arena edge) leaves its puddle where it stopped. A wave consumed by a reaction leaves none.
- Wave travel, damage and reactions do not change.

## Goals, non-goals, anti-goals

- **Goal:** the seven rows above, checked on the Mac, then on the iPad.
- **Non-goals:** other moves, new effects, balance changes, the open performance work (Dragon's Breath, Heaven's Breath, per-cast hitches).
- **Anti-goal:** an effect that shows something the game does not do, apart from the storm's ragged edge, which the owner chose knowingly.

## Approaches

- **Storm:** (A) ragged look over the same hit circle, (B) a band across the aim, (C) an irregular hit area. **The owner chose A.** B changes how the ultimate plays; C is the most work.
- **Delayed puddle:** (a) delay only the effect, which would show a puddle later than it is real; (b) the existing `settle`, which brings wall rules to the wave and changes how it travels; (c) spawn the puddle in the core when the wave ends. **(c)**: through existing data (`emit`) if it can express it exactly, otherwise a small "leave this field when I end" rule.

## Constraints and checks

- Core tests for 1–3 and 5, written first. Effect tests for the held Water Ski and the lifted pawn, including its depth stand-in.
- State hashes change for workloads that use these moves; each change is named.
- The rendered depth test asserts the wall covers pawns behind it; it is revisited for the lower wall.
- `scripts/check.sh` passes. iPad bench only for changed workloads.
- These revise moves approved in M6.1b; the decision register records it.

## Open (not blocking)

- Whether the fault should **trip** enemies rather than shove them as hard as now. Unchanged until the owner asks.
