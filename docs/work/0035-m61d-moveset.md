# 0035 · M6.1d: moveset adjustments

**Date** 2026-12-09 · **Branch** `m6.1d-moveset-adjustments` from `main` · **Status** Verified on Mac; dev build installed on the iPad, where the owner approved how it plays ("I think it's good", 2026-12-09). No iPad benchmark.

Owner review after playing with effects on ([M61-D16](../design-decisions.md#m61-d16)). [Design](../superpowers/specs/2026-12-09-m61d-moveset-adjustments-design.md) · [Plan](../superpowers/plans/2026-12-09-m61d-moveset-adjustments.md)

## Changes

| Move | Change |
| --- | --- |
| Water attack 3, Fire attack 3 | The wave now **leaves** its puddle or patch where it ends (new phenomenon rule `leaves`; nothing if consumed, broken or replaced). About 410 px out, about 0.65 s after the strike's release (before: 200–220 px, at once). The combo's built-in early puddle drawing is removed. |
| Water dodge | Held, steerable glide at 480 px/s; invulnerable ticks 1–8 only; one pool dropped on release (new output option `after_active`). An interrupted glide leaves none. No cancels, as before. |
| Earth dodge | About 245 px (was 145 including slide), 18 ticks of airtime (was 9), invulnerable through the landing, recovery 9 (was 12). The player's pawn and depth stand-in rise up to about 43 view px. |
| Earth wall, fault | Looks only: wall slabs about half height; fault ankle-high. Hits and blocking unchanged. |
| Water ultimate | Cloud and shadow edge drifts within ±15 %. Hit circle, pools and damage unchanged. |

## Found and fixed on the way

- **Existing trap on `main`:** a wall close to the arena edge could push a leap outward, and the edge clamp put the body back inside the wall (16–19 of 60 tries with the old jump). The longer jump hit it far more often. **Only when a leap lands**, and only beside a wall (not past its ends), the push goes toward the arena side and repeats until clear; walking is unchanged from `main`.
- **Water Ski effect:** it drew only during the dodge's wind-up, which the held glide no longer has. Caught by screenshot; `water_main_test` now covers a held glide.

## Final review (one fresh reviewer)

Fixed, each with a test that failed first:

- **Critical:** the wall-edge fix applied to all movement, so a body walking along the arena edge passed through a wall's end. It now applies only when a leap lands, and only beside a wall.
- The Water Ski effect restarted for one frame at the end of every dodge.
- An action with no active phase lost its outputs.
- A leap among several walls could still end inside one: it now takes the nearest clear spot.
- The two new pack keys are in the [pack contract](../contracts/gameplay-pack-v4.md).

- The pawn's shadow rose with it, so the jump read as standing farther back (graded minor by the reviewer; fixed, rendered check in `depth_composition_test`).

Deferred minors: `leaves` validation does not reject a permanent or solid child, a parent with `settle`, or an `emit` child that leaves; the left ground can sit partly outside the arena or against a wall; its spawn event has no parent; no test for a wave broken by a rising wall, blocked, or carried.

## Differences from the design

- The design said "180 px instead of 90". 90 was the lunge alone; with the slide the old dodge travelled 145 px, so the new jump targets about 245 px.
- The jump's speed is held under the existing tunnelling guard (three times the fastest body speed below the thinnest wall's limit), hence the longer airtime.
- No separate test for steering the glide: it uses the existing channel steering the Air dodge tests.

## Verification

- `scripts/check.sh` passes; rendered depth test passes with the lower wall.
- Screenshots of each change on the Mac.
- State against `main` (seed 7, actors and fields at ticks 300, 600, 900): changed in `overlap`, `concentrated_force`, `horde500_fw`, `horde500_ea`, `ult500_fw`, `ult500_ea`, `dodge500_earth`; identical in the other ten.

## Not done

- iPad: no benchmark. `dodge500_earth` and the mage workloads need re-benching.
- Whether the fault should trip enemies instead of shoving them: open.
