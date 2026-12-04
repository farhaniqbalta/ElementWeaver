# M6.1b heavies and dodges: gameplay core design

**Status:** approved and built, 2026-12-04 ([work/0023](../../work/0023-m6.1b-heavy-dodge-review.md)). Build note: AD01's dismount cancels open at the channel tick (9), not tick 0, so a held repeat strike cannot cut the dodge short before its invulnerable window. Implements the [M6.1b reconciliation](../../presentation/M6.1b-heavy-dodge-reconciliation.md) under the owner decisions in [M61-D15](../../design-decisions.md#m61-d15). This round builds six moves:

- **Heavies:** FH01, WH01, AH01.
- **Dodges:** WD01, ED01, AD01.

Not in this round:
- **FD01:** needs no gameplay change. The shared dodge already gives the explosive burst; its palm-jet visuals belong to the presentation milestone.
- **EH01:** gets its own design document next, as OD-13 requires.

## Intent

Give each element a heavy and a dodge that play the way the owner-approved creative direction describes, using generic, data-driven core capabilities (M61-C03). Every number below is a **provisional starting value** in pack data, to tune in play. Presentation stays placeholder: the existing hitbox and field drawing shows the new geometry. Production VFX are left to the presentation milestone.

## Goals, non-goals, anti-goals

- **Goals:**
  - A held channel that lasts as long as the button is held.
  - Steering while channelling.
  - Repeated contact hits.
  - Repeated projectile emission.
  - A field attached to the caster.
  - Flow that moves mobile fields.
  - Eased dodge movement.
  - An effect where the dodge ends.
  - A dodge that crosses obstacles.
  - One pool per caster.
- **Non-goals:**
  - EH01 and FD01 visuals.
  - Production VFX and audio.
  - Changes to other moves.
  - A shared dodge cooldown (OD-11).
  - Channel time limits (OD-12).
  - Device benchmarks (M6.5).
- **Anti-goals (a failure even if it works):**
  - Permanent invulnerability from a held dodge.
  - Unbounded projectile or field growth from a held heavy.
  - Behaviour changes for existing moves, such as the A04 cyclone or crosswind starting to move fields.
  - Loss of determinism or replay.

## Approaches considered

1. **Channel as a frozen active tick (chosen).** While the starting slot is held, the action instance stays on its last active tick; releasing it continues into recovery. Existing phases, cancel windows, hitbox progress (full size after the expansion ticks), the snapshot phase and the feedback drawing all work unchanged.
2. **A separate fourth phase, "Channel".** This is cleaner to name, but every phase consumer would change: snapshot, bridge, `feedback.gd`, cancels and validation. That costs more for the same behaviour.
3. **Re-pressing the heavy every few ticks (Repeat-style).** Not continuous, and it would reset aim, hits and outputs. Rejected.

## Design

### Pack schema additions (all optional, all default off)

**Action `channel`:**
```json
"channel": { "turn_deg": 3, "rehit_every": 12, "emit_every": 0 }
```
- **Holding:** while the instance is held and on its last active tick, `t` stops advancing, and a channel counter `ct` counts the extra ticks. Release (`SlotRelease`, `ClearInput`) lets it move into recovery. Interruptions work as they do now:
  - a cancel into another action
  - death
  - hitstop, which pauses it as any action
- **Steering, `turn_deg`:** the maximum steering per tick while the action is active.
  - Aim mode `enemy`: the target direction is the held manual aim (`held_aim`, the drag). A zero aim keeps the current direction.
  - Aim mode `movement` (dodges): the target direction is the movement intent.
  - Facing follows the aim.
- **`rehit_every`:** every N channel ticks the instance's hit list clears, so targets still inside are hit again. The attacker's own hitstop stays once per instance; this needs a small fix that keys "first hit" on `first_hit_tick`, not on an empty hit list.
- **`emit_every`:** every N channel ticks the action's non-attached outputs fire again along the **current** aim. The bound is natural: live projectiles per caster ≤ ⌈lifetime ÷ emit_every⌉.
- **Validation:**
  - `turn_deg` must be in [0, 180].
  - `active` must be > 0.
  - The invulnerable window must **end before the channel tick**, so a held action can never be invulnerable forever.
  - `emit_every` needs at least one non-attached output.

**Output `attach: true`:** the spawned field follows its caster.
- **Position and angle:** each tick its position is `actor + aim * offset`, and its angle is `aim + turn`.
- **Lifetime:** while attached it does not expire by lifetime. It ends as soon as its instance **leaves the active phase**: within a tick of release (as recovery starts), on cancel, finish, death or swap-driven replacement. The wind stops when the channel stops, not after recovery.
- **Validation:** speed 0, `at: actor`, count 1.
- **State:** the instance records the field ids it attached; they are hashed.

**Movement:**
- **`lunge_ease_in`, `lunge_ease_out` (ticks):** the lunge speed ramps linearly up over the first ticks and down over the last. Their sum must be ≤ `lunge_ticks`.
- **`pass_through`:** while lunging, the body ignores map colliders, solid fields and body collisions, except on the **last** lunge tick. It stays inside the arena throughout. On the last tick the usual push-out resolves it to the nearest clear side, so a landing hit on the next tick fires from where the player actually ends up. A lunging action is never re-aimed by `SlotAim`, so a drag cannot steer a dodge mid-flight.

**Phenomenon:**
- **`yields` (movement):** while this action runs, body-to-body collisions move only this body, never the other one. AD01 uses it, so the rider slides around enemies instead of shoving them ("pure mobility").
- **`flow_fields`:** also moves movable fields (those with `on_carry`) inside it along the flow, at `flow` px/s. Projectiles, solids, sources and fields being Drawn are excluded. Off by default, so A04 and crosswind are unchanged.
- **`max_per_owner`:** when a new field of this definition would exceed the count for its owner, the owner's oldest one ends first.

### Moves (starting values, pack data)

| Move | Action | Shape of the change |
|---|---|---|
| FH01 Dragon's Breath | `fire_strike_heavy` | Windup 8, active 8. The arc grows from 40 to 220 range at 50° (expansion), then holds at full size. Channel: turn 3°/tick, rehit every 12, damage 6, knockback 60, no hitstop. Movement ×0.3. Recovery 12. Dodge cancel from tick 8 to the end. |
| WH01 Raging Current | `water_strike_heavy` | Windup 10, active 1, no hitbox. Outputs a `water_bolt` (circle r12, lifetime 30, projectile damage 5, impulse 120, no tags, so no wet field, soak or Carry) at offset 40, speed 600, `emit_every` 6. At most 5 live bolts per caster. Turn 4°/tick, movement ×0 (stationary). Recovery 12. Dodge cancel. |
| AH01 Heaven's Breath | `air_strike_heavy` | Windup 8, active 6. Attached `heaven_breath` line, 260 × 140 at offset 200 (line ends are capsules, so it starts at the palms), flow 320 with `flow_fields`. Minor damage: arc range 280, 60°, damage 2, rehit every 20, no knockback or hitstop. Turn 3°/tick, movement ×0.5. Recovery 12. Dodge cancel. |
| WD01 Water Ski | new `water_dodge` variant | The lunge runs in windup (10 ticks, 560, ease in 3 and out 4). Then active 1 outputs `ski_pool` at the actor (a `spring_pool` copy: radius 60, lifetime 300, wet and soak, Draw speed 260, push 240, no Carry), with `max_per_owner` 1. Invulnerable 1–9, recovery 10, cooldown 30. |
| ED01 Seismic Leap | new `earth_dodge` variant | The lunge runs in windup (9 ticks, 600, `pass_through`). Then active 2 with a circle hitbox at offset 0, radius 70, damage 8, knockback 380 (radial), hitstop 2. Invulnerable 0–10, recovery 12, cooldown 30. |
| AD01 Whirling Sphere | new `air_dodge` variant | Windup 0, active 10, lunge 0–10 at 420. Channel: turn 6°/tick by movement intent. `yields`. Invulnerable 1–8 only. Recovery 6, cooldown 30. Cancel into strike, control, manipulate and ultimate during the ride (dismount). |

The shared `dodge` gains `variants` for water, earth and air. Fire keeps the shared dodge (FD01).

### Order of a tick (unchanged except as marked)

1. Commands.
2. Fields update. **Attached fields are synced** to their owner first; **flow moves eligible fields**.
3. Actions update. **Steering, rehit and re-emission run on channel ticks.**
4. Reactions.
5. Movement. **The eased lunge applies here; pass-through skips push-out and collisions.**
6. `t` advances. **It does not advance on a held channel tick.**

## Rulings and known limitations

- **Release ends the channel's fields at once.** Attached fields end when the active phase ends, not after recovery.
- **The ED01 landing resolves first.** The last lunge tick pushes the body out of walls, so the landing hit is placed where the player ends.
- **The AD01 rider yields to bodies (`yields`)** rather than shoving them.
- **Meter gain (tuning risk).** Rehit channels charge the Ultimate meter on every hit. FH01 against a crowd fills it much faster than strikes do. Watch it in play; `meter: false` on the heavy or lower damage are the levers.
- **Flame through walls (known limitation).** Action hitboxes ignore walls; M61-D11 limited blocking to projectiles. FH01 can therefore burn enemies behind the player's own Stone Bastion. Unchanged unless the owner wants otherwise.

## What could go wrong (Review Focus)

1. **Permanent invulnerability** from a held AD01. Validation forbids it, and a test holds the ride for 600 ticks.
2. **Unbounded bolts** from a held WH01. A test holds it for 3600 ticks and asserts at most 5 live bolts.
3. **Attached field left behind** after a cancel, death or element swap. Tests cover each case.
4. **Pass-through landing inside a wall** or outside the arena. A test leaps across Stone Bastion and checks the body ends clear and in bounds; an enemy just past the far face is hit by the landing. Another leaps into the arena edge.
6. **A held ride bulldozing the horde.** A test rides for 600 ticks into a crowd and checks that no enemy is moved by the collision.
5. **Existing behaviour changes.** Covered by:
   - the full existing suite
   - a test that `cyclone` and `crosswind` still do not move fields
   - the hitstop change keeping single-hit actions identical
   - the replay hash

## Left to the builder

Internal names, exact module placement, and the test file split.
