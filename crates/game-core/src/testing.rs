//! Test fixtures: a small pack independent of shipped content, so balance changes in
//! packs/ never break core tests. Public so integration tests (tests/*.rs) can use it.

use crate::entity::Entity;
use crate::pack::{ArchetypeId, Pack};
use crate::vec2::Vec2;
use crate::world::{World, WorldConfig};
use std::sync::Arc;

pub const TEST_PACK_JSON: &str = r#"{
  "schema_version": 1,
  "rules": { "friendly_fire": false },
  "teams": ["player", "enemy"],
  "elements": ["fire", "water"],
  "archetypes": [
    { "id": "player", "team": "player", "motion": "steered", "loadout_capacity": 2,
      "stats": { "max_health": 100, "max_speed": 300, "accel": 3000, "radius": 14 } },
    { "id": "bouncer", "team": "enemy", "motion": "ballistic",
      "stats": { "max_health": 10, "max_speed": 200, "accel": 0, "radius": 4 } },
    { "id": "dummy", "team": "enemy", "motion": "static",
      "stats": { "max_health": 50, "max_speed": 0, "accel": 0, "radius": 16 } },
    { "id": "ally", "team": "player", "motion": "steered",
      "stats": { "max_health": 80, "max_speed": 250, "accel": 2500, "radius": 12 } }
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
