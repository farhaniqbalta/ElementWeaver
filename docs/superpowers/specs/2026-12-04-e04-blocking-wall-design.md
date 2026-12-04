# E04 Stone Bastion: blocking wall — design

**Status:** design for owner approval, 2026-12-04. Decision: [M61-D11](../../design-decisions.md#m61-d11). Branch: `m6.1a-first-gameplay-pass` (PR #17), replacing that PR's flow wall.

## Intent

The Earth control move should raise a real wall, as the creative brief's Great Stone Wall intended ([OD-04](../../presentation/M6.1-creative-review.md#owner-decisions) only accepted a non-blocking wall because the core could not do it). The owner now allows a core change for this move only (exception to [M61-D05](../../design-decisions.md#m61-d05)).

## Goals

- The wall blocks **enemies, the player and projectile fields** (owner: option C).
- Enemies path around it while it stands; it disappears cleanly when it expires.
- No sideways push (owner: drops [M61-D08](../../design-decisions.md#m61-d08)'s flow).
- When it rises on top of bodies, they are moved to the **far side from the caster**, so the wall ends up between the caster and them (agent's call, chosen as best for the move's purpose).

## Non-goals

- Map walls stay as they are: projectiles still pass map colliders (existing behaviour, unchanged).
- Melee hitboxes (player strikes, enemy arcs) are not occluded by walls, as with map walls today.
- Non-projectile fields (heat patches, pools, Draw/Carry movement) are not blocked.
- No other move becomes solid; no Earth reaction changes.

## Anti-goals

- A wall that can trap the player or freeze the horde AI into stalls, or that leaves a stale navigation map after it expires.
- A second lifecycle system for temporary walls next to fields.

## Approaches considered

1. **`solid` flag on a phenomenon plus a capsule collider (chosen).** The wall stays a field, so spawn, expiry, field cap, attribution, drawing and the state hash already work. Live solid fields join the map's active colliders each tick. A new `Collider::Capsule` matches the line field's footprint exactly (a segment with a radius).
2. **Separate list of temporary walls made from circles.** No new shape, but a second lifetime system, separate state hashing and drawing, and scalloped edges that do not match the drawn line. Rejected: more code and two sources of truth.

## Design

**Data (pack schema stays v4; one optional field).** A phenomenon gains `"solid": false` by default. Validation: a solid phenomenon may not have `on_draw`, `on_carry` or `projectile`, and no action output may launch it with `speed > 0` (a solid field never moves, so the navigation map stays valid). `stone_bastion` becomes: line 260 × 80, lifetime 150, tags `ground`, `solid: true`, no `flow`. `earth_shock`'s output and timings are unchanged (actor + 150 along aim, turned 90°).

**Collider.** `Collider::Capsule { a, b, radius }` with the three existing operations: `push_out` (nearest point on the segment; a centre exactly on the axis leaves on the positive-normal side, fixed for determinism), `overlaps`, and `blocks_segment` (segment-to-segment distance below `radius + r`). Reuse `dist_point_segment` and `dist_segment_segment` from `phenomena.rs`. Map JSON never uses it: map validation rejects capsules.

**Active colliders.** `World::active_colliders()` returns enabled map colliders plus one capsule per live solid field, in field-store order (deterministic). Every existing caller already collects into a `Vec`, so body push-out, pathfinding, the AI clear-path check and spawn placement all see the wall with no further changes.

**Navigation refresh.** `obstacle_epoch` increases whenever the set of live solid fields changes (spawn, expiry, consumption). Flow fields rebuild on the next AI update, as they do for `SetObstacle`. Cost: a full rebuild of each flow field (75 × 50 cells on the graybox) per wall spawn and expiry, at most once per Earth cooldown.

**Rising on bodies.** When a solid field spawns, every non-static body it touches, except its owner, is moved to the far side of the wall's axis from the owner's position (half-width + body radius), keeping its velocity. Without a live owner, the nearest side is used.

**Projectiles.** A projectile field that touches a live solid field ends at that point, the same way a travelling source ends at the arena edge. Hits already made that tick still land, and it hits nothing beyond the wall. This applies to every team's projectiles, including the player's own waves.

**Presentation.** No snapshot or contract change: the wall is already drawn as a ground line. Its stone look is the later VFX pass.

## Tests (shipped pack, `magic.rs` / `map.rs` unit tests)

- Capsule `push_out` / `blocks_segment` geometry, including centre-on-axis.
- An enemy walking at the wall stops at it; the player cannot walk through.
- The wall rises on top of enemies: they end up on the far side from the caster.
- An enemy spit bolt fired at the caster through the wall ends at the wall; a player fire wave also ends there.
- An enemy behind the wall paths around it (reaches the other side within a bounded time); after expiry, the navigation map no longer blocks those cells.
- No rightward flow: an enemy inside the old footprint gains no sideways velocity.
- Field cap full: no wall and no collider appear.
- Pack validation rejects `solid` with `on_carry` or with a launch speed.

## Left to the builder

Exact placement of the solid-set change detection (e.g. comparing a running signature in `step`), test helper choice, and doc updates (pack contract v4 `solid` note, reconciliation E04 section, worklog). Wall size and lifetime are playtest values.

## Risks

- The wall can block the player's own retreat or waves; this is intended (option C) but may feel bad in play.
- Benchmarks change again; device benchmarking is deferred to M6.5 after VFX integration (owner, 2026-12-04).
- Seal-ins: a 260-long wall cannot enclose anyone on its own, but two walls plus map walls could briefly close a gap. Pathfinding treats unreachable targets by holding, as it does today.
