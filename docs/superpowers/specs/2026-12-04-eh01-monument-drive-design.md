# EH01 Monument Drive: gameplay core design

**Status:** approved and built, 2026-12-05 ([work/0024](../../work/0024-eh01-monument-drive.md)); provisional numbers, no device play. Proposed 2026-12-04. This is the separate EH01 design that OD-13 requires ([M61-D15](../../design-decisions.md#m61-d15)). Source: the [Earth handover](../../presentation/references/heavy-dodge/earth-handover.md) and the [M6.1b reconciliation](../../presentation/M6.1b-heavy-dodge-reconciliation.md#eh01--monument-drive).

## Intent

Earth's heavy (hold Strike) raises a large upright stone and drives it forward along the ground. It is a one-time cast, not a channel. It throws the enemies it reaches out of its path, then stops and stands as a temporary wall. This completes the eight-move set. Every number below is a **provisional starting value** in pack data, to tune in play.

## Owner decisions (this conversation)

- **Enemies in its path:** pushed aside. Each enemy is hit once as the monument reaches it and thrown away from the monument's centre line: mostly forward near the middle, out to the side near the ends. The monument passes on; it does not bulldoze a pile of enemies along with it.
- **Implementation approach:** while travelling, the monument is a moving impact, not a solid wall. It becomes a solid wall only where it stops. This keeps the existing "walls never move" invariant (E04, M61-D11) and reuses wall placement, which is already tested.
- **Travel distance:** about 400 px.

## Goals, non-goals, anti-goals

- **Goals:**
  - A heavy that drives one large stone forward.
  - One hit per enemy reached, with knockback angled away from the centre line.
  - A fast start that slows to a stop (the handover's "Heavy Sudden Surge").
  - A temporary solid wall where it stops.
  - Stopping early, in front of a Stone Bastion or a map wall, and standing there.
- **Non-goals:**
  - Continuous bulldozing: enemies sliding along its face for the whole path. A possible later addition.
  - Blocking projectiles while it travels.
  - Production VFX and animation.
  - Device benchmarks (M6.5).
- **Anti-goals (a failure even if it works):**
  - A wall that moves.
  - An enemy or the player left inside a wall.
  - The monument crossing a map wall or a Stone Bastion.
  - Unbounded walls from repeated casts.
  - Any change to existing moves.
  - Loss of determinism or replay.

## Approaches considered

1. **Travelling impact, then settles into a wall (chosen).** A piercing travelling field hits each enemy once. When it stops, it is replaced by a solid wall at that spot. Reuses piercing waves (Fire and Water strike 3), solid walls and wall placement (PR #17). Needs two small generic capabilities, below.
2. **A moving solid wall.** It would bulldoze continuously, but it breaks the "walls never move" invariant. It also needs new rules for enemies pinned against map walls or other walls, and per-tick crowd collision against 500 bodies. That is the risky part of the handover. Deferred as a possible later addition.
3. **Hit once and pass through, no wall.** Cheapest, but drops the approved wall at the endpoint. Rejected.

## Design

### New pack fields (optional, default off)

**Phenomenon `settle`:**
```json
"settle": { "into": "monument_wall" }
```
- A travelling field with `settle` is replaced by `into`, at its position and angle, when it **stops**. "Stops" means any of:
  - it comes to rest: drag brings it below the existing rest speed;
  - it would touch a solid field or a map collider: it stops at its last clear position, so the wall stands in front of the obstacle, never inside it;
  - it would leave the arena: the edge stops it like a wall, so the replacement fits wholly inside;
  - its lifetime ends;
  - its hit cap (`max_hits`) is spent.
- It does **not** settle when it is removed another way: consumed or transformed by a reaction, a Manipulate verb, or a cleared field store.
- The new field keeps the owner, team, credit and lineage. It is placed through the normal spawn path, so the existing rules apply:
  - a rising solid moves bodies under it to its far side from its owner (nearest side without a live owner), never through a map wall;
  - the field-store cap (the settling field's own slot is freed first, so a full store still takes the wall);
  - `max_per_owner`: enforced when the travelling field launches, so a caster's previous wall ends at once and never stops the new one (owner decision after review).
- **Validation:**
  - `into` must exist and must not itself settle.
  - Only a field that travels can settle: a projectile.
  - A settling field may not be a `source` or `solid`.

**Phenomenon `drag`:**
- The velocity a field starts with decays at this rate per second: the same rule Air Carry already uses, and the existing rest threshold (10 px/s) stops it.
- Range [0, 20].
- Used for the surge: fast start, slowing down. Travel distance ≈ launch speed ÷ drag.

**Projectile `impulse_spread_deg`:**
- Range [0, 90].
- The knockback direction turns away from the field's centre line by up to this angle, in proportion to the target's offset along the field's long axis.
- Targets at the centre are pushed straight along the travel direction; targets at the ends are pushed at the full angle, outward.
- 0 keeps today's behaviour: straight along the velocity.

### The move (pack data, starting values)

| Piece | Values |
|---|---|
| `earth_strike_heavy` | Windup 12, active 1, recovery 14 (today 12 / 4 / 14). No hitbox. Output `monument` at the actor, offset 60, speed 1400, `turn_deg` 90 (broad face forward). Movement ×0. Dodge cancel from tick 13 to the end (26); today's window, 16–29, no longer fits the shorter action. |
| `monument` (travelling) | Line 180 × 70 (260 × 80 before review: too wide for graybox corridors), untagged (no reactions while travelling). Projectile: damage 30, impulse 520, `pierce`, `max_hits` 64, `impulse_spread_deg` 60, `meter` on. `drag` 3.5 gives ≈ 400 px of travel and stops after about 1.4 s, most of the distance in the first half second. Lifetime 120 (fallback). `settle: { into: "monument_wall" }`. |
| `monument_wall` | Line 180 × 70 (otherwise a Stone Bastion copy), `solid`, tag `ground`, lifetime 180 (3 s), `max_per_owner` 1. Its own definition, so it can be tuned apart from E04. |

The placeholder presentation draws both pieces with the existing field drawing: the `ground` tag gives the wall its band pattern, and `main.gd` gets a colour for `monument`.

### Tick order

Unchanged. Settling happens in the field update, where projectiles already stop at walls. The wall then exists from the next tick, as any field spawned during a tick does.

## Rulings and known limitations

- **Settle in front, not inside.** A monument that meets a Bastion or a map wall stands at its last clear position, so the two walls touch but do not overlap.
- **The cast tick.** The monument is spawned with the wall-aware placement for outputs, which for a settling field also counts map walls and the arena edge. A cast with no room in front of the caster places nothing: the wall never rises behind or on top of the caster (owner decision after review).
- **Enemies at the stopping point** are moved to the far side from the player by the existing rising-wall rule.
- **One wall per caster.** A new cast ends the old wall when the stone launches: wall count stays bounded.
- **A full field store** still gets the wall: the stone's own slot is freed first. Slots reserved for sources are never used: when sources fill them, the stone ends without a wall, and a new launch is refused without ending the old wall (PR #20 review).
- **Final impact first.** On the tick the stone stops, its hits land before the wall rises (PR #20 review).
- **Two stones settling into one spot on one tick** (two casters; not reachable in single-player today): the first wall to rise breaks the other stone, so one wall stands.

## What could go wrong (Review Focus)

1. **A body inside the wall after settling:** the player, an enemy in a dense crowd, or one against a map wall. Tests settle on a crowd, in a corridor and against the arena edge.
2. **The monument crossing a map wall or Stone Bastion.** Tests drive it at each and check that it stops in front.
3. **A wall that moves.** Test: a settled wall never changes position.
4. **Unbounded load.** A headless stress run casts EH01 repeatedly into `horde500` with replay, recording tick p50, p99 and max, peak fields and walls.
5. **Existing behaviour changes.** Covered by the full suite and the wall regressions from PR #17 and PR #18 (including spitters firing into Stone Bastion). `drag`, `settle` and `impulse_spread_deg` default off.

## Left to the builder

Internal names, module placement, the test file split, and the exact rest-speed check.
