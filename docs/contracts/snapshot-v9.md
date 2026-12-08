# Snapshot / event contract v9

**Source of truth:** `crates/game-core/src/snapshot.rs`. `CONTRACT_VERSION = 9`, exposed to GDScript as `Sim.CONTRACT_VERSION`. Bump it on any layout change.

**Changes from v8 (M6.2 presentation synchronization):** presentation follows the core's own decisions instead of reconstructing them. Only unused event pairs are filled; **no stride, buffer or command changes**, and every existing field keeps its meaning.

| Type | Name | a | b | c | value |
| --- | --- | --- | --- | --- | --- |
| 4 | action_started | actor | **ints:** slot, bound element (unchanged) | **ints:** action serial, -1 | action |
| 5 | action_ended | actor | **ints:** interrupted (unchanged), -1 | **ints:** action serial, -1 | action |
| 6 | field_spawned | field | **parent field** (absent = none) | **ints:** action serial (-1 = none), -1 | phenomenon |
| 7 | field_ended | field | **ints:** consumed (unchanged), **end reason** | **ints:** x, y where it ended (rounded) | phenomenon |

- **Action serial:** each action instance gets a `u32` serial, unique within one world. A new world begins again at 0; the bridge's `start_encounter`, `start_sandbox` and `start_workload` each build a new world, while an encounter restarted inside one world (benchmark cycling) continues the count. Drivers clear their last-seen serial on every world change. `action_started` and `action_ended` of one instance carry the same serial. Repeating the same action, hitstop and multi-tick frames never change it; it is the only reliable instance identity (the action tick can stay or rise across two instances). Exact in event ints below 2^31; one is used per action start, so this is not reachable in play.
- **Spawn cause:** `c0` is the serial of the action instance whose outputs or Manipulate spawned the field directly (Fault's rupture, a strike's wave, the heavy's monument); fields spawned by fields (emitters such as Cataclysm's seams), reactions or the environment report -1. `b` is the field a settling field was replaced by (Monument → its wall); otherwise absent. A transform's `field_spawned` reports neither.
- **End reason** (`b1`): 0 expired, 1 hit (a projectile spent on what it hit), 2 blocked (a projectile that stopped at a wall, or a travelling source at the arena edge, then ran out), 3 consumed (reaction, transform or Manipulate), 4 replaced (displaced by its owner's newer field, or settled into another), 5 broken (by a wall rising over it), 6 detached (an attached field whose action ended). `consumed` keeps its v5 meaning: 1 for hit, consumed and broken.
- **End position** (`c`): the field's position when it ended, also for transforms. A projectile that hits between two frames ends past its last snapshot record; this is where it ended.
- **Manipulate** (type 10) is unchanged: Carry's source is the first field captured, Vent's and Draw's the field used; standalone casts report where the core's gust landed.
- **Not simulation state:** serials, spawn causes, end reasons and positions are presentation provenance. No rule reads them and the state hash excludes them; gameplay and the state hash are identical to v8.
- **Presentation rule:** VFX drivers take an action instance from its serial, a field's cause from `field_spawned`, and a field's end from `field_ended`; they do not match by name, tick, distance or slot generation. The Godot adapter reads these once per frame (`main.gd` `_add_decisions`) into the player record it passes to the drivers.

**Changes from v7 (M6):**
- **New orb buffer** `offers_buffer()`: `OFFER_STRIDE` 5 floats per live element orb, in serial order: `serial, element, x, y, remaining` (ticks).
- **New events** (element is the orb's element):

  | Type | Name | a | b | c | value |
  | --- | --- | --- | --- | --- | --- |
  | 11 | offer_dropped | – | **ints:** serial, -1 | **ints:** x, y (rounded) | element |
  | 12 | offer_ended | taking actor, else absent | **ints:** serial, reason (0 expired, 1 taken, 2 evicted) | **ints:** replaced element or -1, -1 | element |

- **Orb serials** are `u32` in the core, unique within one world; a new world starts again at 0.

  | Where | Type | Exact range |
  | --- | --- | --- |
  | `Offer.serial`, `AcceptOffer.serial` | u32 | all |
  | `offers_buffer()` | f32 | below 2^24; use for drawing |
  | event `b0` | i32 | below 2^31 |
  | `player_offer().serial`, `submit_accept_offer` | Godot int (i64) | all u32; values outside u32 are refused |

  Claims use `player_offer()`, never the float buffer. One serial is used per special-enemy defeat, so neither bound is reachable in play.
- **Reset boundary.** Starting an encounter (or a new world) clears live orbs **without** `offer_ended` events; `offers_buffer()` is authoritative. Serials continue across encounter starts.
- **Diagnostics:** `diagnostics().swaps` counts swap commands that changed an active element. Not simulation state.
- **Commands.** New `CycleElement` and `AcceptOffer{serial, replace}`.
- **World setup.** The hold mode (0 heavy, 1 repeat) is world configuration, applied at the next world start.
- **Bridge:** `submit_cycle_element`, `submit_accept_offer`, `offers_buffer`, `player_offer` (`{serial, element}` or empty), `element_name`, `archetype_offer`, `set_strike_hold`, `strike_hold`.
- **Actor and phenomena buffers are unchanged.**

**Changes from v6 (M5b):**
- **Phenomena record:** stride **14**: `index, generation, def, team, x, y, prev_x, prev_y, extent, remaining, age, drawing, angle, width`. `extent` is the circle radius or the line half-length; `width` is the line width (0 for circles); `angle` is the orientation in radians.
- **The manipulate event `verb`** adds 2 = fault and 3 = carry. A fault and a carry with nothing captured report no source (`b` = -1, -1).
- **Bridge:** `set_player_elements(names)` (pair for the next world start, testing until M6); the sandbox spawns environment sources.
- **Field MultiMesh (bridge-only):** line quads are oriented (length along the angle, width across); shader kind 3 draws ground lines.

**Changes from v5 (M5a):**
- **New phenomena buffer** `phenomena_buffer()`: `FIELD_STRIDE` 12 floats per live field, in stable slot order: `index, generation, def, team (-1 none), x, y, prev_x, prev_y, radius, remaining, age, drawing (0/1)`. Ids are exact below 2^24.
- **New events:**

  | Type | Name | a | b | c | value |
  | --- | --- | --- | --- | --- | --- |
  | 6 | field_spawned | field | – | – | phenomenon |
  | 7 | field_ended | field | **ints:** consumed (0/1), -1 | – | phenomenon |
  | 8 | status | actor | **ints:** on (0/1), -1 | – | status |
  | 9 | reaction | field a | field b | **ints:** x, y (rounded) | rule |
  | 10 | manipulate | actor | source field (absent = standalone) | **ints:** x, y | verb (0 vent, 1 draw) |

  A **transform keeps the field id**: `field_ended{consumed}` and then `field_spawned` arrive for the same (index, generation) with a new definition. Caches keyed by field id must update the definition. Reaction and manipulate events carry positions (owner decision 4A), because a consumed field has no later snapshot.
- **Bridge:**
  - `phenomenon_info(def)`;
  - `player_preview_manipulate(slot, aim)`: the same resolver as execution;
  - `set_manipulate_select(0|1)` (applies at the next world start) and `manipulate_select()`;
  - `reaction_stats()`.
- **Actor buffers are unchanged.** Active statuses are reported by events (type 8).

**Changes from v4 (M4):** the per-entity and event record layouts are **unchanged**. These changed:
- **Coordinates and world setup.** The world comes from pack map data. The viewport-driven `setup(size, seed)` is retired and replaced by:
  - `start_encounter(fixture, pressure, seed)`;
  - `start_sandbox(map, seed)`;
  - `start_workload(name, seed)` (benchmark);
  - `start_bouncer_world(seed)` (historical 1366×1024 baseline).
- **Commands.** New `SetObstacle{index, enabled}` (system).
- **Bridge queries.** `world_size`, `map_colliders`, `map_spawn_points`, `encounter_names`, `pressure_names`, `encounter_status` (adds `rejected`), `debug_flow_field(class)`, `player_pressure(radius)`, `player_id`, `diagnostics`, `archetype_count`.
- **Diagnostics (PR #7 review).** None of these feed back into the simulation or the state hash.
  - `tick_stats()`: individual `World::step` durations since `reset_tick_stats()` or world start, bounded at 4,096 samples. Returns `{samples, p50_us, p99_us, max_us, over_4ms, dropped_ticks}`, where `dropped_ticks` counts ticks dropped by the clock's catch-up cap since the world started.
  - `run_stats()`: tick-sampled maxima for playtest telemetry: `{max_near60, max_enclosure, max_committed}`. Not sampled during benchmark workloads.
- **`action_hitbox`** adds `lunge_dist` and `lunge_from`.
- **MultiMesh transform buffer** (bridge-only, not part of the core contract): stride 12 (2D transform plus per-archetype colour from `set_archetype_colors`).

**Changes from v3 (M3b design review):**
- the int record adds `hitstop` (stride 12) and the float record adds `reach` (stride 11);
- new commands `SlotAim` and `SelectElement` (prototype).

**v3 (M3b):**
- the int record adds action state (5 ints) and the float record adds the aim (2 floats);
- new events `action_started` and `action_ended`;
- new slot commands.

**v2 (M3a):** team, health and attribution; 8-int events; actor-carrying commands.

Every per-entity buffer lists live entities in the **same stable slot order**. Order can change when entities spawn or despawn, so use `(index, generation)` as identity. The contract is **renderer-independent**.

| Buffer | Bridge call | Type | Stride | Record |
| --- | --- | --- | --- | --- |
| Entity ints | `entity_ints()` | PackedInt32Array | 12 | `index, generation, archetype, team, health, max_health, action(-1), phase(0 none/1 windup/2 active/3 recovery), action_tick, element(-1), meter, hitstop` |
| Entity floats | `entity_floats()` | PackedFloat32Array | 11 | `x, y, prev_x, prev_y, vx, vy, facing(rad), radius, aim_x, aim_y, reach` (aim is 0,0 when idle; reach is the point-aim distance, else 0) |
| Events | `drain_events()` | PackedInt32Array | 8 | `type, a.index, a.gen, b.index, b.gen, c.index, c.gen, value`; absent id = `-1, -1` |

- **`archetype` / `team`** are indexes into the gameplay pack. Resolve names with `Sim.archetype_name(i)` and `Sim.team_name(i)`.

| Event type | a | b | c | value |
| --- | --- | --- | --- | --- |
| 0 spawned | entity | – | – | archetype |
| 1 despawned | entity | – | – | archetype |
| 2 damaged | target | owner (caused it) | credited (gets credit) | amount |
| 3 died | entity | credited (killer) | – | 0 |
| 4 action_started | actor | **ints:** slot, bound element (-1 = none) | **ints:** action serial, -1 | action |
| 5 action_ended | actor | **ints:** interrupted (0/1), -1 | **ints:** action serial, -1 | action |

- `action`, `slot` and `element` are pack indexes. Resolve them with `Sim.action_name`, `Sim.slot_name`, or the pack. `Sim.action_hitbox(action)` returns hitbox geometry for debug views.
- **Animation must follow these phases:** the core owns timing (requirements §5.4).

- **Damage semantics:**
  - **Zero or negative** requested damage is a no-op: no state change and **no event**. A future "blocked/immune" feedback event would be a new event type.
  - **Overkill:** `damaged.value` is the health **actually removed**, capped at the target's remaining health. Health never goes below 0, and a target reaching 0 dies.
  - **Damaged** is emitted only for hits that pass the team filter. The filter uses the team captured when the hit was created, never a live lookup of the owner.
  - A direct `Damage` command from a dead or absent actor is rejected.
- **Died** precedes the entity's `despawned` event.
- Events accumulate until drained; the presentation must drain them every frame.
- **Coordinates:** world units come from the pack map (the graybox is 2400×1600), with +y pointing down. The camera follows the player inside the map bounds.
- **Defeat:** `died` and `despawned` arrive on the authoritative death tick. Threat, targeting and hitboxes are gone from that tick. Decorative defeat presentation uses the previous frame's snapshot position for the same (index, generation). An actor that spawned and died between two frames has no cached position, and the debug presentation skips its decoration. Events carry no positions; review that only if this demonstrably limits required cues.

## Inputs (commands)
Every command has a `tick`, an `actor` and a `kind`. Touch input and AI controllers produce the same commands.

| Kind | Bridge entry | Notes |
| --- | --- | --- |
| `Move{x,y}` | `submit_move(dir)` (actor = the player) | Clamped to unit length; ignored for non-steered or dead actors; persists until replaced. |
| `SlotPress{slot,aim}` | `submit_slot_press(slot, aim)` | Aim (0,0) means contextual auto-aim; non-zero means manual direction with aim assist (ADR 0007). Buffered for `rules.input_buffer_ticks`. Invalid slot or non-finite aim is ignored. |
| `SlotRelease{slot}` | `submit_slot_release(slot)` | Ends hold upgrades for that slot. |
| `SlotAim{slot,aim}` | `submit_slot_aim(slot, aim)` | Manual aim while held (drag). Re-aims that slot's action **only during windup**, plus a buffered press. For point actions, \|aim\| ≤ 1 is the fraction of range. |
| `SelectElement{index}` | `submit_select_element(i)` | **Prototype** element switch for touch ergonomics. M6 replaces it with real swap rules. |
| `ClearInput` | `submit_clear_input()`; also sent by `set_paused` | Clears held slots, the input buffer and the move intent. |
| `SetObstacle{index,enabled}` | none (core/system) | Enables or disables a map collider. Unknown indexes are ignored. Navigation rebuilds from the new walkability. |
| AI | none | AI actors issue `Move`, `SlotPress` and `SlotRelease` from the core think pass (ADR 0010). They are not queued, so replays need only external commands. |
| `Spawn{archetype,x,y}` | `debug_spawn(name, pos)` | Dev only. Validated (unknown archetype ignored). |
| `Damage{target,amount}` | `debug_pulse(radius, amount)` | Dev only. The actor must be alive; it is owner and credited. The team filter applies; amounts ≤ 0 are no-ops. |
| `AddModifier` / `RemoveModifiers` | `debug_add_modifier(stat, mul, value, source)` | Dev only now; upgrades use the same path in M10b. Validated when executed: the value must be finite, Add needs \|v\| ≤ 1e6 and Mul needs 0–100, or the modifier is rejected with no state change. |
| `GrantElement{element}` | `debug_grant_element(name)` | Dev only. Refused when the loadout is full or the element is unknown. |

Dev entries exist **only in builds with the `debug-commands` Cargo feature** (`scripts/build-bridge.sh --dev`, `scripts/build-ios.sh <udid> --dev`). Production builds don't contain them; `check.sh` verifies this with the Godot smoke test in production mode. `Sim.has_debug_commands()` reports which flavor is loaded.

Their return values mean **the submission was accepted** (well-formed and queued), not that it executed. The core may still reject or no-op the command when it runs.

## UI queries (not per-entity contract)
`slot_count()`, `slot_name(i)`, `action_name(i)`, `action_hitbox(i)` (geometry, aim mode, windup/active, damage, hitstop, knockback, point_range), `player_slot_action(slot)`, `player_slot_cooldown(slot)`, `player_meter_fraction()`, `player_preview_aim(slot)` (the tap target, from the same resolver as real starts), `player_elements()`, `player_active_element()`.

## Feedback sufficiency (M3b review)
| Feedback | Source |
| --- | --- |
| Hitstop | **Core-owned** (`on_hit.hitstop`). Frozen entities don't move, and `hitstop` is in the snapshot. |
| Knockback | **Core-owned** (`on_hit.knockback`), visible as velocity and position. |
| Hit flash, impact sound, camera impulse | `damaged` event (target, owner, amount). Intensity comes from the amount. |
| Attack trail, anticipation, phase transitions | action, phase, tick, aim, reach, plus `action_hitbox` geometry. |
| Dodge trail | action plus velocity. |
| Targeting indicator | `player_preview_aim`. |

**Gap:** no explicit "blocked/immune/invulnerable" event yet; add it when feedback for evasion is designed. Nothing else was missing.

## Time
`advance(delta)` runs 0–5 fixed 60 Hz ticks; a backlog beyond 5 is dropped. `set_paused` stops ticks, clears the backlog, and clears the player's transient input.

## Godot adapter (not part of the core contract)
`transform_buffer()` (bridge `multimesh.rs`) returns a MultiMesh 2D buffer, stride 8: `xx, yx, 0, ox, xy, yy, 0, oy`.
- Same slot order as the contract buffers.
- Interpolated, rotated by facing, and scaled so a **1×1 quad** spans the entity diameter.
- Set `instance_count` only when it changes.
