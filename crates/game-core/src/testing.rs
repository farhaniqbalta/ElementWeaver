//! Test fixtures: a small pack independent of shipped content, so balance changes in
//! packs/ never break core tests. Public so integration tests (tests/*.rs) can use it.

use crate::entity::Entity;
use crate::pack::{ArchetypeId, Pack};
use crate::vec2::Vec2;
use crate::world::{World, WorldConfig};
use std::sync::Arc;

pub const TEST_PACK_JSON: &str = r#"{
  "schema_version": 3,
  "rules": { "friendly_fire": false, "input_buffer_ticks": 8, "meter_max": 100,
             "meter_per_damage": 1.0, "auto_aim_range": 300, "auto_aim_cone_deg": 120 },
  "teams": ["player", "enemy"],
  "elements": ["fire", "water"],
  "slots": ["strike", "control", "manipulate", "dodge", "ultimate"],
  "actions": [
    { "id": "strike_1", "windup": 4, "active": 3, "recovery": 10,
      "hitbox": { "shape": "arc", "range": 40, "angle_deg": 120, "damage": 10 },
      "movement": { "speed_mul": 0.4, "lunge_speed": 240, "lunge_from": 4, "lunge_ticks": 3 },
      "cancels": [ { "from": 7, "to": 16, "into": ["strike", "dodge"] } ],
      "combo_next": "strike_2", "combo_window": 10,
      "hold": { "ticks": 12, "into": "strike_heavy" } },
    { "id": "strike_2", "windup": 4, "active": 3, "recovery": 12,
      "hitbox": { "shape": "arc", "range": 44, "angle_deg": 140, "damage": 14 },
      "movement": { "speed_mul": 0.4 },
      "cancels": [ { "from": 7, "to": 18, "into": ["dodge"] } ] },
    { "id": "strike_heavy", "windup": 8, "active": 4, "recovery": 14,
      "hitbox": { "shape": "circle", "offset": 20, "radius": 40, "damage": 30 },
      "movement": { "speed_mul": 0.0 } },
    { "id": "dodge", "windup": 0, "active": 0, "recovery": 16,
      "movement": { "speed_mul": 0.0, "lunge_speed": 600, "lunge_from": 0, "lunge_ticks": 8 },
      "invulnerable": [2, 12], "cooldown": 30, "aim": "movement" },
    { "id": "control_placeholder", "windup": 6, "active": 2, "recovery": 12,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 90, "damage": 3 }, "cooldown": 60,
      "aim": "point", "point_range": 200 },
    { "id": "manipulate_placeholder", "windup": 5, "active": 3, "recovery": 10,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 40, "damage": 5 },
      "aim": "point", "point_range": 160 },
    { "id": "ultimate", "windup": 12, "active": 4, "recovery": 20,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 200, "damage": 80 },
      "movement": { "speed_mul": 0.0 }, "meter_cost": 100 }
  ],
  "archetypes": [
    { "id": "player", "team": "player", "motion": "steered", "loadout_capacity": 2,
      "stats": { "max_health": 100, "max_speed": 300, "accel": 3000, "radius": 14 },
      "slots": { "strike": "strike_1", "control": "control_placeholder",
                 "manipulate": "manipulate_placeholder", "dodge": "dodge", "ultimate": "ultimate" } },
    { "id": "bouncer", "team": "enemy", "motion": "ballistic",
      "stats": { "max_health": 10, "max_speed": 200, "accel": 0, "radius": 4 } },
    { "id": "dummy", "team": "enemy", "motion": "static",
      "stats": { "max_health": 50, "max_speed": 0, "accel": 0, "radius": 16 } },
    { "id": "ally", "team": "player", "motion": "steered",
      "stats": { "max_health": 80, "max_speed": 250, "accel": 2500, "radius": 12 },
      "slots": { "strike": "strike_1" } }
  ],
  "maps": [
    { "id": "test_arena", "width": 1000, "height": 1000, "nav_cell": 25, "player_start": [500, 800],
      "colliders": [
        { "shape": "aabb", "min": [200, 480], "max": [800, 520] },
        { "shape": "circle", "center": [150, 200], "radius": 40 }
      ],
      "spawn_points": [ { "id": "north", "pos": [500, 100] }, { "id": "west", "pos": [60, 500] } ],
      "sources": [ { "id": "pool", "kind": "water", "pos": [850, 850] } ] }
  ]
}"#;

pub fn test_pack() -> Arc<Pack> {
    Arc::new(Pack::from_json(TEST_PACK_JSON).expect("test pack is valid"))
}

pub fn test_config() -> WorldConfig {
    WorldConfig {
        width: 1000.0,
        height: 1000.0,
        seed: 3,
        cell_size: 32.0,
    }
}

pub fn test_world() -> World {
    World::new(test_config(), test_pack())
}

/// World built from the test pack's `test_arena` map.
pub fn test_map_world() -> World {
    World::from_map(test_pack(), "test_arena", 3).expect("test map")
}

pub fn archetype(world: &World, name: &str) -> ArchetypeId {
    world
        .pack()
        .archetype(name)
        .expect("archetype in test pack")
}

/// A bouncer entity at `pos` (for entity-store tests that need any entity).
pub fn entity_at(pos: Vec2) -> Entity {
    let pack = test_pack();
    let id = pack.archetype("bouncer").unwrap();
    Entity::from_archetype(id, pack.archetype_def(id).unwrap(), pos)
}
