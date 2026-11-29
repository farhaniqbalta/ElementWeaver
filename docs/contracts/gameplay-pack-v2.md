# Gameplay pack schema v2

**Source of truth:** `crates/game-core/src/pack.rs` and `action.rs` (`SCHEMA_VERSION = 2`). **v2 adds** `slots`, `actions`, the archetype `slots` map, and input/aim/meter rules. The shipped pack is `packs/gameplay/elemental/pack.json`. The bridge embeds it at compile time for now; moving to a runtime `res://` load is a marked shortcut.

```json
{
  "schema_version": 2,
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
