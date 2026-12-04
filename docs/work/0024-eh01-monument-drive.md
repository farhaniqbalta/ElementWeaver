# 0024 · EH01 Monument Drive

**Date:** 2026-12-04 to 2026-12-05 · **Branch:** `m6.1c-eh01-design` · **Status:** built, provisional numbers, no device play (benchmarks: M6.5)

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

## Evidence

- `scripts/check.sh`: exit 0.
- Release stress, `EarthMonument` (horde of 500, a cast every 60 ticks, 3600 ticks):

  | Measure | Result |
  | --- | --- |
  | Casts | 60 |
  | Stones launched | 36 (the rest had no room: the player is pinned in a corner) |
  | Walls settled | 36 |
  | Most walls standing at once | 1 |
  | Bodies inside a wall | 0 |
  | Tick time p50 / p99 / max | 189 / 586 / 697 µs |
  | Replay | matched |
