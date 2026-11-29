# Gameplay pack schema v1

**Source of truth:** `crates/game-core/src/pack.rs` (`SCHEMA_VERSION = 1`). The shipped pack is `packs/gameplay/elemental/pack.json`. The bridge embeds it at compile time for now; moving to a runtime `res://` load is a marked shortcut.

```json
{
  "schema_version": 1,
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
| `elements` | Opaque element ids for the stub loadout. Properties and reactions come in schema v2 (M5). |
| `archetypes[].motion` | Core behaviour primitive: `steered` (accelerates toward commanded intent), `ballistic` (constant velocity, reflects), `static` (immovable). |
| `archetypes[].stats` | **All** of `max_health` (≥1), `max_speed` (≥0), `accel` (≥0), `radius` (≥0.5). Read at runtime only through the stat/modifier resolver. |
| `archetypes[].loadout_capacity` | 0 means no loadout component. |

**Validation** happens at load and collects every error, each with a path:
- unknown fields (typos), unknown motion, wrong schema_version;
- duplicate or empty ids, unknown team references;
- unknown or missing stats, out-of-range or non-finite values.

The pack's text fingerprint is part of the world state hash.

**Stat resolution:** `value = max(min, (base + Σ add) × Π mul)`. Adds are always applied before muls, each in insertion order.
