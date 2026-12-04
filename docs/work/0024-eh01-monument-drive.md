# 0024 · EH01 Monument Drive

**Date:** 2026-12-04 to 2026-12-05 (PR #20) · **Branch:** `m6.1c-eh01-design` · **Status:** built, provisional numbers, no device play (benchmarks: M6.5)

[Design](../superpowers/specs/2026-12-04-eh01-monument-drive-design.md) · [Plan](../superpowers/plans/2026-12-04-eh01-monument-drive.md) · [Contract rows](../contracts/gameplay-pack-v4.md#eh01-additions-optional-fields-schema-stays-4)

## What was built

Earth heavy (hold Strike): a 180 × 70 stone launched at 1400 px/s that slows to rest after about 400 px, hits each enemy once for 30 and throws it away from its centre line, then settles into a solid `monument_wall` (3 s, one per caster).

New optional core fields, all default off: `phenomena[].drag`, `projectile.impulse_spread_deg`, `phenomena[].settle { into }`.

## Owner decisions

- Push enemies aside; a travelling non-solid impact that settles into a wall; about 400 px travel (design).
- After review: stone narrowed to 180 × 70 so it fits graybox corridors; a cast with no room in front places nothing; the caster's old wall ends when the new stone launches.

## Review

One fresh whole-branch reviewer (Opus).

- **Fixed:**
  - The monument could start or settle inside a map wall when cast point blank or along a corridor wall.
  - The arena edge stopped the stone by its centre, so up to half a wall could sit outside the arena. The release stress run found bodies pinned inside such walls. The edge now stops it like a wall.
- **Deferred:**
  - The side-push angle is measured along the field's axis, which is wrong for circles and lines cast with `turn_deg` 0. Nothing shipped uses those.
  - A reaction transform keeps the old field's drag. Unreachable: the monument is untagged.
  - `map_colliders()` is rebuilt on every field update.

## PR #20 technical review follow-up (reviewed at `2dcbee0`)

| Item | Finding | Disposition | Evidence |
| --- | --- | --- | --- |
| P1.1 Atomic replacement | **Confirmed.** Displaced fields (the old wall, an old source) ended before the capacity check, so a refused launch removed the old wall when sources filled the reserved slots. | Fixed: `displaced_by` lists them; `spawn_field_oriented` refuses first, ends them only once placement is certain. | `a_refused_monument_launch_keeps_the_previous_wall` RED→GREEN; `a_full_non_source_store_still_launches_by_replacing_the_wall` (passed before and after) |
| P1.2 Final impact ordering | **Confirmed.** Settling ran before projectile hits, so a target first reached on the stopping tick was never hit. | Fixed: settling (at rest, lifetime end, obstacle, hit cap) runs after all of the tick's projectile hits, in id order; hit history, cap and credit unchanged; a stopped stone is not turned. | `the_final_impact_lands_when_it_comes_to_rest`, `…_when_its_lifetime_ends`, `…_when_it_meets_an_obstacle` RED→GREEN |
| P1.3 Continuous overlap | **Confirmed.** Sampled circles missed a box corner grazing the capsule between samples (up to about 3% of the half-width). | Fixed: `Collider::overlaps_capsule`, exact for boxes (segment against the four edges) and reusing the analytic circle/capsule tests. `blocks_segment` stays conservative: it serves line of sight and body moves, where conservative is safe; for corridor fit it would refuse fits by up to about 0.4 × radius at corners. | `shape_hits_colliders_catches_a_grazing_corner` RED→GREEN; `capsule_overlap_is_exact_at_box_corners`; independent dense-sampling checks every tick: `a_slab_fits_a_corridor_one_px_wider_than_itself`, `a_slab_wider_than_the_corridor_stops_at_its_mouth`, `an_oblique_slab_never_overlaps_a_box_corner` |
| P2.1 Point-blank recast | **Confirmed.** Placement saw the caster's own wall that the launch would end, so a recast beside it did nothing. | Fixed: placement ignores the fields `displaced_by` will end. | `a_point_blank_recast_beside_your_own_wall_launches` RED→GREEN |
| P2.2 Simultaneous settling | Already prevented: the first wall to rise breaks any projectile under it, so the second stone ends with no wall. | Evidence test; limitation documented (needs two casters; not reachable today). | `two_slabs_settling_into_one_spot_on_one_tick_leave_one_wall` (passes with and without the new check) |
| P2.3 Destination geometry | The replacement was checked against map walls only. | Fixed: its whole shape is checked against the arena, map walls and solid fields; otherwise no wall. Shipped shapes are equal, so this is a backstop. | Covered by the settle suite; no shipped path reaches it |
| P2.4 Saturation | Non-source full store: the stone's slot is freed first, so the wall rises. Sources in the reserved slots: the stone ends, no wall (reserved slots are for sources). | Behaviour kept; documented. | `settling_with_a_full_field_store_still_leaves_the_wall`, `a_monument_settling_into_a_source_saturated_store_leaves_no_wall` |
| P2.5 Transform drag | A transform keeps the old field's drag; unreachable (the monument is untagged). | Retained, documented. | — |
| P2.6 Allocations | The per-spawn `limited` vector is gone; `displaced_by` allocates only when a per-owner limit or source applies. `map_colliders()` per update stays (deferred minor). | Done | — |

## Evidence

- `scripts/check.sh` (default and all features): exit 0.
- Release stress, `EarthMonument` after the follow-up (horde of 500, a cast every 60 ticks, 3600 ticks; wall overlap checked every tick, outside the timed step):

  | Measure | Result |
  | --- | --- |
  | Cast attempts | 60 |
  | Successful launches | 42 (36 before: a recast beside the caster's own wall now launches) |
  | Rejected: no room | 18 (the player is pinned in a corner) |
  | Rejected: store capacity | 0 |
  | Walls settled | 42 |
  | Most walls standing at once | 1 |
  | Actor overlap violations | 0 |
  | Tick time p50 / p99 / max | 188 / 580 / 666 µs |
  | Replay | matched (`b873cbe18f5984cc`) |

  The other five workloads still pass, and each replays to the same hash.
