# Snapshot / event contract v2

**Source of truth:** `crates/game-core/src/snapshot.rs`. `CONTRACT_VERSION = 2`, exposed to GDScript as `Sim.CONTRACT_VERSION`. Bump it on any layout change.

**Changes from v1:**
- the int record adds team, health and max_health, and `kind` becomes `archetype`;
- events grow to 8 ints and add `damaged` and `died`;
- commands carry an actor.

Every per-entity buffer lists live entities in the **same stable slot order**. Order can change when entities spawn or despawn, so use `(index, generation)` as identity. The contract is **renderer-independent**.

| Buffer | Bridge call | Type | Stride | Record |
| --- | --- | --- | --- | --- |
| Entity ints | `entity_ints()` | PackedInt32Array | 6 | `index, generation, archetype, team, health, max_health` |
| Entity floats | `entity_floats()` | PackedFloat32Array | 8 | `x, y, prev_x, prev_y, vx, vy, facing(rad), radius` |
| Events | `drain_events()` | PackedInt32Array | 8 | `type, a.index, a.gen, b.index, b.gen, c.index, c.gen, value`; absent id = `-1, -1` |

- **`archetype` / `team`** are indexes into the gameplay pack. Resolve names with `Sim.archetype_name(i)` and `Sim.team_name(i)`.

| Event type | a | b | c | value |
| --- | --- | --- | --- | --- |
| 0 spawned | entity | – | – | archetype |
| 1 despawned | entity | – | – | archetype |
| 2 damaged | target | owner (caused it) | credited (gets credit) | amount |
| 3 died | entity | credited (killer) | – | 0 |

- **Damaged** events are emitted only for hits that pass the team filter.
- **Died** precedes the entity's `despawned` event.
- Events accumulate until drained; the presentation must drain them every frame.
- **Coordinates:** world units are viewport pixels for now (arena = viewport size at `setup`), with +y pointing down. Arena size moves to map data in M4.

## Inputs (commands)
Every command has a `tick`, an `actor` and a `kind`. Touch input and AI controllers produce the same commands.

| Kind | Bridge entry | Notes |
| --- | --- | --- |
| `Move{x,y}` | `submit_move(dir)` (actor = the player) | Clamped to unit length; ignored for non-steered or dead actors; persists until replaced. |
| `Spawn{archetype,x,y}` | `debug_spawn(name, pos)` | Dev only. Validated (unknown archetype ignored). |
| `Damage{target,amount}` | `debug_pulse(radius, amount)` | Dev only. The actor is owner and credited; team filter applies; negative amounts clamp to 0. |
| `AddModifier` / `RemoveModifiers` | `debug_add_modifier(stat, mul, value, source)` | Dev only now; upgrades use the same path in M10b. |
| `GrantElement{element}` | `debug_grant_element(name)` | Dev only. Refused when the loadout is full or the element is unknown. |

Dev entries are no-ops unless `Sim.debug_commands` is true. `main.gd` sets it only in debug builds or with `--debug-commands`.

## Time
`advance(delta)` runs 0–5 fixed 60 Hz ticks; a backlog beyond 5 is dropped. `set_paused` stops ticks and clears the backlog.

## Godot adapter (not part of the core contract)
`transform_buffer()` (bridge `multimesh.rs`) returns a MultiMesh 2D buffer, stride 8: `xx, yx, 0, ox, xy, yy, 0, oy`.
- Same slot order as the contract buffers.
- Interpolated, rotated by facing, and scaled so a **1×1 quad** spans the entity diameter.
- Set `instance_count` only when it changes.
