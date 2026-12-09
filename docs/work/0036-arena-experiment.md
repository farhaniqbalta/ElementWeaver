# 0036 · Arena 04 in the game (M6.3)

Branch `m6.3-arena`, PR #32 into `main`. Arena 04 (floating island, cumulus sea) from the visual lab, drawn under the isometric 2D world, with the island's rim authoritative in the Rust core.

## Activation policy

Opt-in with `--arena` on every platform. Without it nothing changes: the graybox map, the five fixtures, the same first fixture, no arena node mounted. iPad: `xcrun devicectl device process launch … ++ --arena` (bench runs take it as an app arg, see `scripts/bench-ios.sh`). With `--arena` the sandbox map is `meadow` and the first fixture is `bench_meadow_swarm`, which `--arena` adds to the fixture list (every `bench_*` encounter is hidden from the default list).

## What is where

- `godot/arena/`: the lab's shaders, cloud bed and stage (relief bed only). `arena_view.gd` mounts the stage in a SubViewport and syncs its orthographic camera to the game's `Camera2D` (the maths of `water_view.sync_camera`, 100 px per metre). `export_map.gd` + `scripts/apply_meadow_map.py` regenerate the pack's meadow map from the stage.
- `main.gd`: the layer is active only while `sim.map_name() == "meadow"` (an explicit map id, not a world size). Inactive: the 3D viewport stops rendering, the stage stops animating, the camera is not synced, and the 2D floor and cover come back.
- `pack.json`: map `meadow` (7200 × 4800, 180-point `boundary`, 16 prop colliders, 8 spawn lanes), encounters `bench_meadow_swarm`, `bench_meadow_300`, `bench_meadow_500`.
- Workload spec v9: `meadow300`, `meadow500`, `meadow_walls300`, `meadow_walls500` (the last two raise a Stone Bastion across the Earth leap every 40 ticks, 30 leaps per 1000). `QUICK_WORKLOADS` is now those plus `horde500`.

## The authoritative boundary (Rust)

A map's optional `boundary` is a simple polygon in world px. At pack load it becomes one `Capsule` per edge on the outward side (axis offset 400 px, radius 400 px, so the inner face is the edge and round caps close convex corners), appended to `Map::colliders`. Every rule that reads colliders therefore respects it with no special case: steering push-out, knockback (a ballistic body reflects), dodges, the Earth leap's landing (`land_clear`; the band is deeper than the 260 px leap, so a landing inside it always leaves inward), spawn placement, nav walkability, line of sight, solid-wall displacement. Validation: 3 to 1024 finite points strictly inside the map, non-zero area, player start, spawns and sources inside it. The bridge hides capsules from Godot's collider list, so the band is never drawn.

The polygon comes from the stage's rim: each of 180 rim samples, eroded over ±24 samples, averaged over ±8, and taken 1 m inland (the average never passes the rim). Radial, so always simple; smoothed so reflex corners stay under about 22°, because a round cap at a sharp reflex corner would poke into the island (`the_band_does_not_intrude_into_the_island` bounds it at 60 px). `tests/arena_test.gd` checks the boundary lies 1.0 to 1.7 m inside the drawn rim.

Two measured costs came with it, both fixed without changing behaviour (the graybox hashes are unchanged):

| 20 s window, release, Mac, sim only | p50 µs | p99 µs | max µs |
|---|---|---|---|
| horde300 / horde500 (graybox, reference) | 115 / 194 | 281 / 365 | 542 / 515 |
| dodge500_earth (graybox walls, reference) | 234 | 481 | 699 |
| meadow300 / meadow500, first cut | 1609 / 2524 | 2337 / 3253 | 2601 / 3637 |
| meadow_walls300 / 500, first cut | 1644 / 2551 | 45314 / 46043 | 46833 / 46469 |
| **meadow300 / meadow500** | 415 / 515 | 1303 / 1223 | 2337 / 1873 |
| **meadow_walls300 / meadow_walls500** | 441 / 546 | 1894 / 2293 | 2442 / 3130 |

- Every wall change re-derived walkability for 33,750 cells against 196 colliders (45 ms stalls). Now the map's own colliders are cached (signature of their bits) and a wall re-tests only the cells it can reach.
- Line of sight ran for every steered body every tick, 180 capsule tests each (a sampled profile put 68 % of the tick in `dist_segment_segment`). A coarse distance-to-rim table (64 px cells, built at load) lets bodies and chords far from the rim skip the band; `the_far_from_rim_shortcut_is_conservative` checks it never skips a touching capsule.

The remaining meadow cost over the bare 7200 × 4800 map (about 0.41 ms p50) is the larger nav field (rebuilds avg 0.3 ms, 10/s) plus the rim loop. Nav rebuild cost is unchanged by the boundary.

## Final boundary correctness (review of b8143c8)

- **Playable, not just collidable**: beyond the 400 px band no collider is left, so band-only checks treated the far corners as valid. Now `spawn_actor` places at `Map::nearest_playable` (bisection from the start), encounter spawns are rejected when `!playable`, `land_clear` also requires `playable`, and navigation marks unplayable cells blocked (cached with the map colliders). All are no-ops on maps without a `boundary`.
- **Geometry validated at load**: a boundary must be a simple polygon: no repeated or closing-duplicate vertices, no edges under 2 px, no crossing or touching non-neighbour edges, no folded edges; an outline whose band would cover the island is rejected (a gap narrower than the 800 px band, or a reflex corner sharper than about 30 degrees, whose round cap reaches up to 400 px inland). The check reads the distance table, which an ordering bug in 2fd05e1 left empty, so it never ran; fixed in the next commit with a regression test; start, spawns and sources must be clear of the band.
- **Skip tables are geometry-independent**: `far_from_rim` now reads a table of distance to the nearest band capsule's surface (not to the outline), minus the cell half-diagonal, so it holds for any accepted shape; `chord_far_from_rim` samples every 32 px and adds the half-step. Tested on a C, a slotted shape and a star.
- **Ordinary projectiles**: they did not stop at the rim (a Water bolt flew 210 px past it; they only stopped at the world rectangle). On a map with a `boundary` a projectile now stops (and lives one more tick) when it leaves the playable region, like at the rectangle's edge; graybox has no outline so it is unchanged. Test: `an_ordinary_projectile_stops_at_the_rim` (8 bearings, holds the strike so a bolt really exists).
- Meadow timings after this (20 s, release): meadow300 p50 392 µs, meadow500 506, meadow_walls500 556 (p99 1.85 ms); graybox horde500 186, dodge500_earth 227. Graybox golden hashes pass in `scripts/check.sh`.

## Props: collision and depth

Solids come from the stage itself (`arena_stage.gd solids`), so picture and simulation cannot drift (`arena_test.gd` matches them): the ancient tree trunk, ruin columns of 0.9 m or more (the 1.25 m obstacle columns and the far-side row), each arch's two pillars, and the trunks of the tall rim trees, inside the boundary and 10 cm clear of it: 16 circles. Low stumps, slabs, drums, the ring, shrubs, flowers and grass are walked over. Depth reuses the graybox cover mechanism: the colliders feed the pawn cover mask and the VFX stand-ins; the 2D cover is not drawn on the meadow because the 3D prop is already there; pillar height is 110 view px (a 1.25 m column). Limit: a pawn is hidden behind a column only up to that height, so the ancient tree's canopy and arch lintels do not hide anyone.

## Ambience

Petals recycle inside a 18 m box around the lab's player spot (wrap in x and z, back to the top in y, constant count); drifting objects sway ±1.5 m about home instead of drifting without end. `arena_test.gd` runs an hour of frames and checks both stay bounded.

## Validation

- `scripts/check.sh`: see the PR for the final run.
- New Rust tests (`tests/arena_boundary.rs`, 15): data consistency, rejected boundaries, band does not intrude, shortcut is conservative, walking out in 24 bearings, spawns and a chasing crowd (300, 500, walls 500 workloads), nav blocked outside and open inside, knockback into the rim, every element's dodge at the rim from 20, 80 and 200 px, the Earth leap over the rim in 36 bearings, a Stone Bastion across the rim, placement/spawns off the island, degenerate boundaries, the skip tables on concave shapes, projectiles at the rim.
- New Godot test (`tests/arena_test.gd`): default policy, `--arena` activation, map switching and the idle layer, rim vs boundary, prop colliders, camera alignment (worst 0.001 logical px), bounded ambience.
- `scripts/build-bridge.sh` now removes the old dylib first: copying over a dylib Godot had loaded left a stale signature and macOS killed Godot at launch (exit 137).

## Not done

- **iPad**: the iPad was not reachable (devicectl: unavailable), so no on-device comparison. Run, with the iPad unlocked: `scripts/build-ios.sh <device>` then, for each of the four configurations, `scripts/bench-ios.sh <device> 200 quick` with extra args: none (arena off, effects on), `--arena`, `--no-water-vfx --no-earth-vfx --no-air-vfx --no-fire-vfx`, and `--arena` plus those. The meadow workloads run the same simulation either way (without `--arena` the meadow is drawn by the 2D floor), so on versus off is a like-for-like comparison. Only measure first; the cloud march (up to 48 steps per pixel) is the lab's known risk.
- Wall placement: Earth walls cast over the rim are not refused; the band is solid, so a wall merging into it displaces nobody off the island (tested).
- The ancient tree's canopy and arch lintels do not occlude pawns (see Props).
