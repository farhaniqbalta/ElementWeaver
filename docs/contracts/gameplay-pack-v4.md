# Gameplay pack schema v4

**Source of truth:** `crates/game-core/src/pack.rs`, `action.rs`, `map.rs`, `ai.rs`, `encounter.rs`, `phenomena.rs` and `reaction.rs` (`SCHEMA_VERSION = 4`).
- **v4 (M5a)** adds a tag registry, elements as objects with tags, `statuses`, `phenomena`, `reactions`, action `variants`, `outputs` and `manipulate`, archetype starting `elements`, the optional `mass` stat, and M5 bound rules. It is a breaking change: `schema_version` must be 4, and `elements` are objects. See [M5a magic data](#m5a-magic-data).
- **v3 (M4)** adds `maps`, `nav_classes`, the archetype `ai` block, `pressure` profiles and `encounters`. It is a breaking change: `schema_version` must be 3. See [M4 data](#m4-maps-ai-pressure-and-encounters).
- **v2** added `slots`, `actions`, the archetype `slots` map, and input/aim/meter rules. The shipped pack is `packs/gameplay/elemental/pack.json`. The bridge embeds it at compile time for now; moving to a runtime `res://` load is a marked shortcut.

```json
{
  "schema_version": 4,
  "rules": { "friendly_fire": false },
  "teams": ["player", "enemy"],
  "elements": ["fire", "water", "earth", "air"],
  "archetypes": [
    { "id": "player", "team": "player", "motion": "steered", "loadout_capacity": 2,
      "stats": { "max_health": 100, "max_speed": 300, "accel": 3000, "radius": 14 } }
  ]
}
```

| Field | Meaning |
| --- | --- |
| `rules.friendly_fire` | Whether same-team hits apply. Default false. |
| `teams` | Team ids. Index = `TeamId`. At least 1, at most 255. |
| `elements` | Opaque element ids for the stub loadout. M5 plans properties and reactions. Select the next schema version when that change is implemented. |
| `archetypes[].motion` | Core behaviour primitive: `steered` (accelerates toward commanded intent), `ballistic` (constant velocity, reflects), `static` (immovable). |
| `archetypes[].stats` | **All** of `max_health` [1, 1e6], `max_speed` [0, 1e4], `accel` [0, 1e6], `radius` [0.5, 256]. Read at runtime only through the stat/modifier resolver. |
| `archetypes[].loadout_capacity` | 0 means no loadout component. |
| `archetypes[].slots` | `{slot name: base action id}`. An archetype with any slot gets an action-state component. |
| `slots` | Ordered slot names (at most 32). Index = `SlotId`. The default five are strike, control, manipulate, dodge, ultimate; they are **not** hardcoded. |
| `rules.input_buffer_ticks` | Default 8 (≤ 120). |
| `rules.meter_max`, `rules.meter_per_damage` | Ultimate meter cap and gain per point of credited damage. Defaults 100 and 1. |
| `rules.auto_aim_range`, `rules.auto_aim_cone_deg` | Contextual auto-aim for taps. Defaults 300 and 120. |
| `rules.aim_assist_cone_deg`, `rules.aim_assist_strength` | Optional assist on manual `enemy` aim. Defaults 30 and **0** (manual overrides; point aim is never assisted). **Provisional.** |

## Actions
```json
{ "id": "strike_1", "windup": 4, "active": 3, "recovery": 10,
  "hitbox": { "shape": "arc", "range": 46, "angle_deg": 120, "damage": 12 },
  "movement": { "speed_mul": 0.4, "lunge_speed": 240, "lunge_from": 4, "lunge_ticks": 3 },
  "cancels": [ { "from": 7, "to": 16, "into": ["strike", "dodge"] } ],
  "combo_next": "strike_2", "combo_window": 10,
  "hold": { "ticks": 12, "into": "strike_heavy" },
  "invulnerable": [2, 12], "cooldown": 30, "meter_cost": 0 }
```

| Field | Meaning |
| --- | --- |
| `windup` / `active` / `recovery` | Phase lengths in ticks (each ≤ 600, total ≥ 1). |
| `hitbox` | `circle {offset, radius, damage}` or `arc {range, angle_deg, damage}`, applied during active ticks. Each target is hit once per action instance. |
| `movement` | `speed_mul` scales steering (0 = rooted, 1 = free, ≤ 4). The optional lunge sets velocity along the aim for `lunge_ticks` from `lunge_from`. |
| `cancels` | During action-local ticks `from..=to`, a press of a listed slot may start its action. |
| `combo_next` / `combo_window` | Pressing the same slot inside a cancel window, or within `combo_window` ticks after the end, continues the chain. |
| `hold` | Still holding the slot `ticks` after the press cancels into `into`. |
| `invulnerable` | Action-local ticks during which hits are ignored. |
| `cooldown` / `meter_cost` | Cooldown starts at action start; the meter cost is paid at start. |
| `aim` | `enemy` (default; Strike), `point` (a world position; requires `point_range`), or `movement` (move intent, else facing; Dodge). See ADR 0007. |
| `point_range` | Max target distance for `point` aim. With no target the action fires at half range. |
| `on_hit` | `{hitstop ≤ 30 ticks, knockback 0–5000}`. Core-owned impact response on a landed hit: both sides freeze, and the target is pushed away from the attacker (static targets ignore the push). |

Validation rejects unknown slot and action references, windows outside the action, out-of-range geometry, damage, movement or cost, and zero-length actions.

**Validation** happens at load and collects every error, each with a path:
- unknown fields (typos), unknown motion, wrong schema_version;
- duplicate or empty ids, unknown team references;
- unknown or missing stats, out-of-range or non-finite values.

The pack's text fingerprint is part of the world state hash.

**Stat resolution:** `value = clamp((base + Σ add) × Π mul, min, max)`. Adds are always applied before muls, each in insertion order.
- Every intermediate step saturates (±1e30), so resolved stats are **always finite and within bounds**, even after modifiers are removed.
- A single modifier must be finite, with Add |v| ≤ 1e6 and Mul in [0, 100]. Otherwise it is rejected and state is unchanged.

**Immutability:** `Pack` fields are private and only `Pack::from_json` builds one, so the validated contents can't drift from the fingerprint.

## M4: maps, AI, pressure and encounters

All of these fields are optional and default to empty. Validation collects every error, each with a path.

```json
"maps": [ { "id": "graybox", "width": 2400, "height": 1600, "nav_cell": 32, "player_start": [1200, 1000],
  "colliders": [ { "shape": "aabb", "min": [300, 500], "max": [900, 560] },
                 { "shape": "circle", "center": [1500, 600], "radius": 60 } ],
  "spawn_points": [ { "id": "north", "pos": [1200, 60] } ],
  "sources": [ { "id": "pool_east", "kind": "water", "pos": [2050, 1350] } ] } ],
"nav_classes": [ { "id": "small", "clearance": 10 } ],
"pressure": [ { "id": "default", "max_attackers": 2, "role_caps": { "rusher": 1 },
                "attack_gap_ticks": 30, "retarget_ticks": 30 } ],
"encounters": [ { "id": "small_swarm", "map": "graybox", "live_cap": 40, "max_spawns_per_tick": 8,
  "groups": [ { "archetype": "swarm", "count": 14, "pattern": "front", "points": ["north"],
                "width": 500, "jitter": 20, "at": 60, "every": 0, "times": 1, "max_alive": 0 } ] } ]
```

### Maps
| Field | Meaning |
| --- | --- |
| `width`, `height` | World size in [64, 16384]. Arena bounds, the spatial grid and camera limits come from this. |
| `nav_cell` | Navigation cell size in [8, 256]; at most 65,536 cells. |
| `player_start` | Inside the map and outside every collider. |
| `colliders` | Static `aabb {min, max}` (min < max) and `circle {center, radius}`. Actors are pushed out of them. Runtime enable and disable go through the `SetObstacle` command (state hash and nav rebuild). |
| `spawn_points` | Unique ids, inside the map and outside colliders. |
| `sources` | `{id, kind, pos}` placements prepared for M5/M9. M4 only validates and exposes them. |

Walkability is derived per `nav_classes` entry: a cell is walkable when an actor of that clearance centred there stays inside the map and clear of every enabled collider.

### Archetype `ai`
`{nav_class, role, attack_slot, attack_range, attack_needs_clear_path}`. It requires `motion: "steered"`, an action for `attack_slot` on that archetype, and a `nav_class` whose clearance is at least the archetype's base radius. `attack_needs_clear_path` defaults to true: the attack is only requested when the segment to the target is obstacle-free, and otherwise the actor navigates. False is reserved for abilities that intentionally pass obstacles. `role` is a free label, used by pressure `role_caps`. `attack_range` is the edge-to-edge distance in [0, 1024] at which the actor may request its attack. Behaviour is defined in [ADR 0010](../decisions/0010-horde-ai-navigation.md).

### Pressure
| Field | Meaning |
| --- | --- |
| `max_attackers` | [1, 1024] committed attackers (windup or active) per target. |
| `role_caps` | Per role, committed attackers of that role per target. Unknown roles are rejected. |
| `attack_gap_ticks` | ≤ 600 ticks between two admitted attack starts on the same target. |
| `retarget_ticks` | [1, 600] ticks an actor keeps its target before re-reading the flow field. |

A pressure profile is selected when an encounter starts. Worlds without a selection use the pack's first profile, or an unbounded one if the pack defines none.

### Encounters
| Field | Meaning |
| --- | --- |
| `map` | The map whose world runs the encounter. |
| `live_cap` | [1, 4096] live encounter actors. Due spawns beyond it wait in order. |
| `max_spawns_per_tick` | [1, 1024] spawn budget per tick. Default 8. |
| `groups[].pattern` | `front`: `count` spread evenly over `width`, perpendicular to the direction from each point to the map centre. `lanes`: round-robin over `points`; lane k enters `stagger` ticks after lane k−1. |
| `groups[].at` / `every` / `times` | First wave (ticks after start), repeat interval, and number of waves (0 = unlimited; repeats need `every` > 0). |
| `groups[].jitter` | Seeded random offset radius in [0, 1024]. |
| `groups[].max_alive` | Skip a wave while that many of the group's actors are alive or pending (0 = no limit). |

The pending spawn queue is bounded at 2 × `live_cap`. Requests beyond it are dropped and counted (`dropped` in the encounter status). A due request whose position is still blocked after collision correction is rejected and counted (`rejected`). Starting an encounter tears down the previous encounter's actors first; a rejected start changes nothing. Encounters whose ids start with `bench_` are benchmark workloads ([workload spec](../bench/horde-workload.md)) and are hidden from the fixture menu.

## M5a magic data

Everything below is pack data, validated at load with every error collected. Core code matches tags and ids, never element names. Decisions: [R51-D01–D07](../design-decisions.md#r51-workshop-review-2026-11-30).

```json
"tags": ["hot", "wet", "mobile", "ground"],
"elements": [ { "id": "fire", "tags": ["hot"] }, { "id": "water", "tags": ["wet"] } ],
"statuses": [ { "id": "soaked", "max_speed_mul": 0.6 }, { "id": "scalded", "damage": 2, "every": 30 } ],
"phenomena": [
  { "id": "steam", "shape": { "circle": { "radius": 72 } }, "lifetime": 480, "tags": ["hot", "wet", "mobile"],
    "tick": { "every": 20, "damage": 2, "status": "scalded", "status_ticks": 60 },
    "on_vent": { "damage": 12, "impulse": 640, "radius": 140, "residue": "wet_ground" },
    "on_draw": { "speed": 240, "push": 200 } } ],
"reactions": [
  { "id": "steam", "a": { "tags_all": ["hot"], "tags_none": ["wet"] },
    "b": { "tags_all": ["wet"], "tags_none": ["hot"] },
    "outputs": [ { "transform": { "who": "b", "into": "steam" } } ], "cooldown": 60 } ]
```

| Field | Meaning |
| --- | --- |
| `tags` | Property registry, at most 32 (a bitmask). Tags decide **eligibility** for reactions and Manipulate verbs. |
| `elements[].tags` | An element's properties. Ids stay opaque and extensible. |
| `statuses[]` | `max_speed_mul` in (0, 1] (a slow, applied as a stat modifier), periodic `damage` every `every` ticks. Refresh, not stack. |
| `phenomena[].shape` | `circle {radius}` (≤ 512). The line shape arrives in M5b. |
| `phenomena[].lifetime` | 1–36000 ticks. Expiry emits `field_ended`. |
| `phenomena[].tick` | Effect on non-team actors inside every `every` ticks: damage and/or a status for `status_ticks`. No pulse on the expiry tick. |
| `phenomena[].on_vent` | Fire Vent consequence: consume into a radial burst (damage, impulse divided by target mass, radius) and optionally spawn a `residue` phenomenon. |
| `phenomena[].on_draw` | Water Draw consequence: travel to the destination at `speed`; bodies inside are carried at least at `push / mass`. |
| `reactions[]` | `a`/`b` matchers (`tags_all`, `tags_any`, `tags_none`, optional `def` for signature overrides) and `priority`. Closed `outputs`: `transform {who, into}`, `consume {who}`, `spawn_field {phenomenon, at}`, `damage`, `impulse`, `status` (radial, at a participant). Plus `cooldown` per pair. **Equal-priority rules that could match the same pair are rejected.** No match is valid. |
| action `variants` | `{element: action}`: with that element active, the variant starts instead. Combos follow the base chain across swaps, and the element binds at start. Variants cannot have variants. |
| action `outputs` | `[{spawn, at: aim_point|actor, offset, count ≤ 8, spacing}]`: spawned once when the action reaches its active phase. |
| action `manipulate` | `{verb: vent|draw, eligible: [tags], select_range, standalone?}`. **Every phenomenon whose tags intersect `eligible` must define the verb's consequence** (bounded, explicit eligibility). |
| archetype `elements` | Starting loadout (first active), ≤ `loadout_capacity`. |
| stat `mass` | Optional, default 1.0 (0.1–1000). Knockback, impulses and flow divide by it. |
| rules | `max_phenomena` 256, `max_reaction_candidates` 256, `max_reactions_per_tick` 64, `max_deferred_reactions` 64, `max_lineage_depth` 4. |

Reaction ordering, bounds, attribution and lineage are in [plan §2.3](../milestones/M5-implementation-plan.md#23-reaction-resolver-m5-spec-requirements). Player Manipulate results restart lineage at 0.

## M5b additions (still schema v4)
| Field | Meaning |
| --- | --- |
| `phenomena[].shape: line {length, width}` | An oriented segment (≤ 2048 × 512) centred on the field position, along its angle (spawned along the action's aim). Containment and overlap are exact for circle–line and line–line. |
| `phenomena[].on_carry {speed, drag, push}` | Air Carry consequence: launched along the aim at `speed`; momentum decays by `drag` per second; bodies inside the moving field are carried at `push / mass`. |
| `phenomena[].projectile {damage, impulse}` | Hits the first non-team actor touched (lowest slot), impulse divided by mass, then is consumed. |
| `projectile.pierce` | Travelling wave: hits every non-team actor it touches once (generation-safe hit list, hashed, kept when carried) and ends after 16 hits, instead of being consumed. |
| `phenomena[].flow` | Constant push along the field's angle for bodies inside (a crosswind lane). |
| `phenomena[].pull` | Attraction: bodies inside move toward the centre at least at `pull / mass`; movable fields (those with `on_carry`) drift toward it at `pull`. |
| `phenomena[].permanent` | Never expires (environment sources). |
| `on_draw.spawn` | For sources: Draw pulls this phenomenon out of the source and moves it, leaving the source in place. |
| action `outputs[].speed` | Launch speed along the aim (projectiles). |
| `manipulate.verb: fault` + `rupture {length, width, offset, damage, impulse, spawn}` | Earth: a segment along the aim from `offset`. Actors touching it are shoved away from its axis by `impulse / mass` and damaged; `spawn` marks it. A fault has no eligible tags. |
| `manipulate.verb: carry` | Air: captures up to 4 eligible fields with `on_carry` within `select_range`, in a 90° sector around the aim; launches them, and the caster's team takes over (turned projectiles hit their former allies). |
| `environment [{kind, phenomenon}]` | Map source kind → environment phenomenon (owner none, team none). |
| `encounters[].sources` | Spawn the map's environment sources at encounter start (default false; the sandbox always does). |

**Progressive action hitboxes ([R51-C01](../design-decisions.md#r51-c01)):** optional fields; when absent, the hitbox is static as before. Progress runs from 0 on the first active tick to 1 on the last.

| Field | Meaning |
| --- | --- |
| circle `offset_to` | The centre travels from `offset` to `offset_to` (≤ 1024). |
| circle `radius_from` | The radius grows from `radius_from` to `radius`. |
| arc `range_from` | The reach extends from `range_from` to `range`. |
| arc `band` | Only the outer ring `range − band … range` hits (a travelling wave front). 0 = full sector. |
| arc `sweep_deg` | The sector centre turns from −sweep/2 to +sweep/2 across the aim; negative reverses. |

Validation: per-tick travel must not skip space. Circle travel per tick ≤ 2 × the smallest radius; band ≥ range change per tick; sweep per tick ≤ `angle_deg`.

**Ambiguity check:** for a matcher that pins a phenomenon (`def`), the phenomenon's actual tags are checked against the other rule's matcher, so signature rules on different pinned participants can share a priority when they cannot match the same pair.

## Reaction semantics (post-merge hardening, 2026-11-30)
See [ADR 0011 items 21–26](../decisions/0011-phenomena-reactions-manipulate.md#amendment-2026-11-30-post-merge-engineering-hardening).

**Admission and roles:**
- Candidate admission keeps the best `max_reaction_candidates` by (priority desc, rule id, serial a, serial b). `truncated` counts every candidate beyond the bound.
- Deferred and fresh candidates are ordered by priority, FIFO within a priority.
- On a symmetric match, the lower spawn serial is `a`.

**Outputs:**
- Consumes run first; spawn and effect positions come from the participants before the reaction.
- A participant may be consumed or transformed **at most once**; anything else is rejected at load.
- `spawn_field` products are required. A reaction without room for them (after its own consumes) is held back and deferred, never half-executed.

**Transforms** keep id, position and orientation. They answer to `a`, and keep motion or pierce history only where the product supports it.

**Permanent phenomena** can't be consumed or transformed by any rule; such a rule simply doesn't match them.

**Projectiles:** carry, draw and launch speeds must satisfy speed × tick ≤ 2 × the narrowest half-extent (no tunnelling). Inherited (transform) and attraction motion are capped to the same limit at runtime.

**Action `outputs`** are best-effort: they're skipped when the store is full, and the action's hitbox still applies.

## Element Ultimate additions (2026-12-01, still schema v4)
All optional; absent means previous behaviour. See [ADR 0011 items 27–31](../decisions/0011-phenomena-reactions-manipulate.md#amendment-2026-12-01-implemented-on-m5-ultimates-element-ultimate-primitives).

| Field | Meaning and limits |
| --- | --- |
| `rules.reserved_phenomena` | Slots of `max_phenomena` only sources may use (< max; default 0; shipped 8). Other spawns and the reaction capacity preflight see the difference. |
| `phenomena[].source` | Created only by action outputs; one per (owner, definition); never consumed or transformed; no tags, `on_vent`/`on_draw`/`on_carry` or `permanent`. |
| `phenomena[].emit[]` (≤ 4) | `every` ≥ 1, `start` ≥ 1 (default 1), `count` ≥ 1, `at` 1–32 `[x, y]` in the field frame, `spawn` and/or `burst {radius ≤ 1024, damage, impulse ≤ 5000}`, `turn_deg`. Children may not be sources, emitters or permanent; `ceil(child lifetime / every) × count` ≤ 64. Emitters and sources can't be named by reaction outputs, residue, `on_draw.spawn` or `rupture.spawn`. A field's tick effect doesn't run on its final age; emissions do. A source that is also a projectile ends at the arena edge. |
| `phenomena[].meter` | Default true. False: its damage (tick, projectile, burst) gives no meter; it may not apply a damaging status. |
| `phenomena[].swirl` | 0–5000: non-team bodies circle the centre at least at `swirl / mass`. |
| `phenomena[].turns_projectiles` | A non-team, non-source projectile inside takes this team and credit and leaves along the tangent, speed capped, hit history kept. |
| `phenomena[].solid` | Optional, default false. While live, the field is an obstacle (a capsule along a line, a disc for a circle): bodies are pushed out, navigation routes around it, projectile fields that touch it stop. A rising solid field moves bodies it lands on to the far side from its owner. May not have `on_draw`, `on_carry` or `projectile`, and no output may launch it (`speed` 0). Map colliders cannot be capsules. |
| `projectile.max_hits` | 1–1024, default 16. |
| action `outputs[].turn_deg` | Field orientation relative to the aim (velocity follows the aim). |
| action `variants` | A variant's `meter_cost` must equal the base action's. |

## M6 additions (optional fields; schema stays 4)

| Field | Meaning |
| --- | --- |
| `archetypes[].offers_element` | A special enemy: dying from damage leaves an orb of this element. Unknown elements are rejected. |
| `rules.offer_lifetime_ticks` | Orb lifetime. Default 1800 (≥ 1). |
| `rules.offer_radius` | How close an actor must be to claim an orb. Default 60, in (0, 1024]. |
| `rules.max_offers` | Orbs that can exist at once; a further drop removes the oldest. Default 8, in [1, 64]. |

An archetype may map **at most one slot** to a base action with `hold`: the held aim that repeats use is one value per actor. A pack with more is rejected.

## M6.1b additions (optional fields; schema stays 4)

Heavies and dodges ([design](../superpowers/specs/2026-12-04-m61b-heavies-dodges-design.md)). Every field defaults off; existing data behaves the same.

| Field | Meaning |
| --- | --- |
| action `channel` | `{turn_deg 0–180, rehit_every, emit_every}` (both ≤ 3600; 0 = off). While the starting slot is held, the action stays on its last active tick (`windup + active − 1`); release moves on to recovery. On those ticks the aim turns toward the latest drag on the action's own slot (`movement` aim: the move intent) by at most `turn_deg` per tick; drags on other slots never steer it, and a channel never writes the hold slot's held aim (one per archetype, M6); every `rehit_every` channel ticks targets can be hit again; every `emit_every` ticks the non-attached outputs fire again along the current aim. Needs `active` > 0; `emit_every` needs outputs; `invulnerable` must end before the channel tick. The attacker's hitstop applies on its first landed hit only. Rehit and re-emission re-arm once per channel tick, never twice across a hitstop pause. The channel counter is a u32 advancing once per held tick; it would wrap only after about 2.27 years held at 60 Hz, so it is not saturated. |
| action `outputs[].attach` | The field follows its caster at `offset` along the current aim, angle aim + `turn_deg`, never expires by lifetime while attached, and ends as soon as the action leaves its active phase (release, cancel, finish, death). Needs `speed` 0, `at: "actor"`, `count` 1. The phenomenon may not be `solid` (walls never move), a projectile, have `on_draw` or `on_carry`, or have tags (so no reaction or Manipulate verb selects it by tag). A reaction that names it by definition and transforms it releases the product, which keeps its own lifetime. Fires once, not on re-emission. Final effect: an attached field acts on the tick its action leaves the active phase (release, `ClearInput`, cancel) and never after; if the caster dies or is removed between ticks, it ends before acting again. `source` and `max_per_owner` are allowed. |
| action `outputs[].after_active` | (M6.1d) The output fires on the first tick after the active phase instead of at its start (for a held channel: on release). Cancels, interruption or death before then suppress it. Needs `active` > 0, `recovery` > 0 and no `attach`. |
| `phenomena[].leaves` | (M6.1d) A phenomenon spawned where this one ends by itself (lifetime over, its hit, or blocked), with its angle, owner, team and credit. Nothing is left when it is consumed, broken, replaced or detached. The named phenomenon must exist and may not itself `leaves`, be a source or `emit`. |
| `movement.lunge_ease_in` / `lunge_ease_out` | Ticks the lunge speed ramps up over at its start and down over at its end (linear). Their sum ≤ `lunge_ticks`. |
| `movement.pass_through` | While lunging, the body ignores map colliders, solid fields and other bodies, except on the last lunge tick, which resolves the landing normally. Arena bounds still apply. |
| `movement.yields` | While the action runs, body collisions move only this body, never the other one. |
| `phenomena[].flow_fields` | Needs `flow` > 0. Like `pull`, it does not test walls. The flow also carries fields with `on_carry` (never projectiles, sources or fields being Drawn) at `flow` px/s along the field's angle. |
| `phenomena[].max_per_owner` | ≤ 64 (0 = no limit). A new field of this definition ends the owner's oldest when the owner already has that many; environment fields are not limited. Enforced at spawn only: a reaction transform into such a definition is not counted (no shipped reaction does this). |

A drag (`SlotAim`) never re-aims an action while it lunges.

## EH01 additions (optional fields; schema stays 4)

Monument Drive ([design](../superpowers/specs/2026-12-04-eh01-monument-drive-design.md)). Every field defaults off; existing data behaves the same.

| Field | Meaning |
| --- | --- |
| `phenomena[].drag` | 0–20. A spawned field's launch velocity decays at this rate per second (the Carry rule) until the rest threshold (10 px/s) stops it. Travel ≈ launch speed ÷ drag. |
| `projectile.impulse_spread_deg` | 0–90. The push turns away from the field's centre line by up to this angle, in proportion to the target's offset along the field's long axis (0: straight along the velocity, as before). |
| `phenomena[].settle` | `{ into }`. A travelling field is replaced by `into`, at its position and angle and with its owner, team, credit and lineage, when it stops: at rest, at its last clear position in front of a solid field, a map collider or the arena edge (it never enters one, and the replacement lies wholly inside the arena), when its lifetime ends or when its hit cap is spent. A field consumed by a reaction or Manipulate does not settle. The replacement goes through the normal spawn path (rising-wall clearing); the settling field's slot is freed first. The replacement's `max_per_owner` is enforced when the settling field launches, so the owner's older ones end then — only if the launch is placed (a refused launch ends nothing), and they never block that launch's placement. The field's hits on its last tick land before it is replaced; the replacement is placed only if its whole shape lies inside the arena, clear of map colliders and solid fields. A settling output with no clear room in front of the caster (solid fields, map colliders, arena edge) is not placed. Needs a projectile that is not a `source` or `solid`; `into` must exist and may not settle. |

## M6.4e additions (optional fields; schema stays 4)

Ranged basic attack ([design](../superpowers/specs/2026-12-16-m6.4e-ranged-design.md)). The shipped pack adds the slots `ranged` and `heavy`.

| Field | Meaning |
| --- | --- |
| action `aim_range` | Target search distance in (0, 1024], in place of `rules.auto_aim_range`. Only with `aim` `enemy`. |
| archetype `simple` | `{slot, far, margin}`: one button for two combos. While the actor's `simple_attack` state is on (the default), a press of `slot` starts `far`'s combo when the nearest enemy that way is beyond the reach of `slot`'s first hit (its edge, for the active element) and within `far`'s `aim_range`; otherwise `slot`'s own. A running `slot` combo switches only `margin` px further out. Switching starts the other combo at its first hit. A held press keeps `slot`'s `hold` upgrade either way. Both slots need an action; `margin` in [0, 1024]. |
