# Snapshot / event contract v1

**Source of truth:** `crates/game-core/src/snapshot.rs`. Version constant: `CONTRACT_VERSION = 1`, exposed to GDScript as `Sim.CONTRACT_VERSION`. Bump it on any layout change.

Every per-entity buffer lists live entities in the **same stable slot order**, so record *i* refers to the same entity across all buffers in one frame. Order can change when entities spawn or despawn; use `(index, generation)` as identity.

| Buffer | Bridge call | Type | Stride | Record |
| --- | --- | --- | --- | --- |
| Entity ints | `entity_ints()` | PackedInt32Array | 4 | `index, generation, kind, flags(0)` |
| Entity floats | `entity_floats()` | PackedFloat32Array | 8 | `x, y, prev_x, prev_y, vx, vy, facing(rad), radius` |
| Events | `drain_events()` | PackedInt32Array | 4 | `type(0 spawned, 1 despawned), index, generation, kind` |

- **Kinds:** `0` Player, `1` Bouncer (`entity::Kind`).
The contract is **renderer-independent**: it carries positions, previous positions, facing and radius, never a renderer layout. Interpolation math (`Entity::render_pos(alpha)`) is part of the core.

## Godot adapter (not part of the core contract)
`transform_buffer()` (bridge `multimesh.rs`) returns a Godot MultiMesh 2D buffer, stride 8: `xx, yx, 0, ox, xy, yy, 0, oy`.
- Same slot order as the contract buffers.
- Interpolated by the clock's alpha, rotated by facing, and scaled so a **1×1 quad** spans the entity diameter.
- Assign it directly to `MultiMesh.buffer`. Set `instance_count = size / 8` only when it changes, because setting it reallocates.
- A different renderer adds its own adapter; the core doesn't change.
- **Events** accumulate in the core until drained. The presentation must drain them every frame.
- **Coordinates:** world units equal viewport pixels for now (arena = viewport size at `setup`), with +y pointing down.

## Inputs (commands)
`submit_move(dir: Vector2)` queues `Move` for the next tick. It's clamped to unit length and persists until replaced. The last command submitted for a tick wins.

## Time
`advance(delta)` runs 0–5 fixed 60 Hz ticks. A backlog beyond 5 is dropped. `set_paused(true/false)` stops ticks and clears the backlog, so resume never fast-forwards.
