//! Test fixtures: a small pack independent of shipped content, so balance changes in
//! packs/ never break core tests. Public so integration tests (tests/*.rs) can use it.

use crate::entity::Entity;
use crate::pack::{ArchetypeId, Pack};
use crate::vec2::Vec2;
use crate::world::{World, WorldConfig};
use std::sync::Arc;

pub const TEST_PACK_JSON: &str = r#"{
  "schema_version": 4,
  "rules": { "friendly_fire": false, "input_buffer_ticks": 8, "meter_max": 100,
             "meter_per_damage": 1.0, "auto_aim_range": 300, "auto_aim_cone_deg": 120 },
  "teams": ["player", "enemy"],
  "tags": ["hot", "wet", "mobile", "ground", "force"],
  "elements": [ { "id": "fire", "tags": ["hot"] }, { "id": "water", "tags": ["wet"] },
                { "id": "earth", "tags": ["ground"] }, { "id": "air", "tags": ["mobile"] },
                { "id": "gravity", "tags": ["force"] } ],
  "environment": [ { "kind": "water", "phenomenon": "pool" } ],
  "statuses": [
    { "id": "scalded", "damage": 2, "every": 30 },
    { "id": "soaked", "max_speed_mul": 0.6 },
    { "id": "burning", "damage": 2, "every": 20 },
    { "id": "mired", "max_speed_mul": 0.35 }
  ],
  "phenomena": [
    { "id": "heat_patch", "shape": { "circle": { "radius": 50 } }, "lifetime": 300, "tags": ["hot"],
      "tick": { "every": 20, "damage": 2 },
      "on_vent": { "damage": 12, "impulse": 300, "radius": 90 } },
    { "id": "wake", "shape": { "circle": { "radius": 45 } }, "lifetime": 300, "tags": ["wet", "mobile"],
      "tick": { "every": 10, "status": "soaked", "status_ticks": 30 },
      "on_draw": { "speed": 240, "push": 260 },
      "on_carry": { "speed": 420, "drag": 2.5, "push": 300 } },
    { "id": "steam", "shape": { "circle": { "radius": 70 } }, "lifetime": 360, "tags": ["hot", "wet", "mobile"],
      "tick": { "every": 20, "damage": 3, "status": "scalded", "status_ticks": 60 },
      "on_vent": { "damage": 10, "impulse": 520, "radius": 120, "residue": "wet_ground" },
      "on_draw": { "speed": 260, "push": 30 },
      "on_carry": { "speed": 380, "drag": 2.0 } },
    { "id": "fault_line", "shape": { "line": { "length": 200, "width": 30 } }, "lifetime": 30, "tags": ["ground"] },
    { "id": "spit_bolt", "shape": { "circle": { "radius": 8 } }, "lifetime": 120, "tags": ["mobile"],
      "projectile": { "damage": 9, "impulse": 120 }, "on_carry": { "speed": 460 } },
    { "id": "crosswind", "shape": { "line": { "length": 220, "width": 70 } }, "lifetime": 120, "flow": 220 },
    { "id": "gravity_well", "shape": { "circle": { "radius": 140 } }, "lifetime": 180, "tags": ["force"], "pull": 200 },
    { "id": "pool", "shape": { "circle": { "radius": 90 } }, "lifetime": 36000, "permanent": true, "tags": ["wet"],
      "tick": { "every": 10, "status": "soaked", "status_ticks": 30 },
      "on_draw": { "speed": 240, "push": 200, "spawn": "wake" } },
    { "id": "magma_seam", "shape": { "line": { "length": 200, "width": 34 } }, "lifetime": 300, "tags": ["hot", "ground"],
      "tick": { "every": 15, "damage": 5, "status": "burning", "status_ticks": 60 },
      "on_vent": { "damage": 15, "impulse": 360, "radius": 110 } },
    { "id": "mud_trench", "shape": { "line": { "length": 200, "width": 34 } }, "lifetime": 300, "tags": ["ground"],
      "tick": { "every": 10, "status": "mired", "status_ticks": 30 } },
    { "id": "wet_ground", "shape": { "circle": { "radius": 80 } }, "lifetime": 240, "tags": ["wet"],
      "tick": { "every": 10, "status": "soaked", "status_ticks": 30 },
      "on_draw": { "speed": 200, "push": 60 } }
  ],
  "reactions": [
    { "id": "steam", "a": { "tags_all": ["hot"], "tags_none": ["wet"] },
      "b": { "tags_all": ["wet"], "tags_none": ["hot"] },
      "outputs": [ { "transform": { "who": "b", "into": "steam" } } ] },
    { "id": "pool_steam", "priority": 10, "a": { "tags_all": ["hot"], "tags_none": ["wet"] }, "b": { "def": "pool" },
      "outputs": [ { "spawn_field": { "phenomenon": "steam", "at": "a" } } ], "cooldown": 90 },
    { "id": "magma_seam", "priority": 10, "a": { "def": "fault_line" }, "b": { "tags_all": ["hot"], "tags_none": ["wet"] },
      "outputs": [ { "transform": { "who": "a", "into": "magma_seam" } }, { "consume": { "who": "b" } } ] },
    { "id": "mud_trench", "priority": 10, "a": { "def": "fault_line" }, "b": { "tags_all": ["wet"], "tags_none": ["hot"] },
      "outputs": [ { "transform": { "who": "a", "into": "mud_trench" } }, { "consume": { "who": "b" } } ] }
  ],
  "slots": ["strike", "control", "manipulate", "dodge", "ultimate"],
  "actions": [
    { "id": "strike_1", "windup": 4, "active": 3, "recovery": 10,
      "hitbox": { "shape": "arc", "range": 40, "angle_deg": 120, "damage": 10 },
      "movement": { "speed_mul": 0.4, "lunge_speed": 240, "lunge_from": 4, "lunge_ticks": 3 },
      "cancels": [ { "from": 7, "to": 16, "into": ["strike", "dodge"] } ],
      "combo_next": "strike_2", "combo_window": 10,
      "variants": { "water": "strike_water", "earth": "earth_front", "air": "air_sweep" },
      "hold": { "ticks": 12, "into": "strike_heavy" } },
    { "id": "earth_front", "windup": 7, "active": 6, "recovery": 12,
      "hitbox": { "shape": "circle", "offset": 40, "offset_to": 220, "radius": 34, "damage": 15 },
      "movement": { "speed_mul": 0.3 }, "on_hit": { "hitstop": 3, "knockback": 380 } },
    { "id": "air_sweep", "windup": 3, "active": 4, "recovery": 9,
      "hitbox": { "shape": "arc", "range": 150, "angle_deg": 50, "sweep_deg": 110, "damage": 9 },
      "movement": { "speed_mul": 0.85 }, "on_hit": { "hitstop": 1, "knockback": 360 } },
    { "id": "strike_water", "windup": 4, "active": 3, "recovery": 10,
      "hitbox": { "shape": "arc", "range": 70, "angle_deg": 40, "damage": 10 },
      "movement": { "speed_mul": 0.4 },
      "cancels": [ { "from": 7, "to": 16, "into": ["strike", "dodge"] } ] },
    { "id": "strike_2", "windup": 4, "active": 3, "recovery": 12,
      "hitbox": { "shape": "arc", "range": 44, "angle_deg": 140, "damage": 14 },
      "movement": { "speed_mul": 0.4 },
      "cancels": [ { "from": 7, "to": 18, "into": ["dodge"] } ] },
    { "id": "strike_heavy", "windup": 8, "active": 4, "recovery": 14,
      "hitbox": { "shape": "circle", "offset": 20, "radius": 40, "damage": 30 },
      "movement": { "speed_mul": 0.0 }, "variants": { "water": "heavy_water" } },
    { "id": "heavy_water", "windup": 8, "active": 4, "recovery": 14,
      "hitbox": { "shape": "circle", "offset": 20, "radius": 40, "damage": 30 },
      "movement": { "speed_mul": 0.0 } },
    { "id": "dodge", "windup": 0, "active": 0, "recovery": 16,
      "movement": { "speed_mul": 0.0, "lunge_speed": 600, "lunge_from": 0, "lunge_ticks": 8 },
      "invulnerable": [2, 12], "cooldown": 30, "aim": "movement" },
    { "id": "control_placeholder", "windup": 6, "active": 2, "recovery": 12,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 90, "damage": 3 }, "cooldown": 60,
      "aim": "point", "point_range": 200,
      "variants": { "fire": "fire_patch", "water": "water_surge", "air": "air_crosswind", "gravity": "gravity_cast" } },
    { "id": "gravity_cast", "windup": 6, "active": 2, "recovery": 10, "cooldown": 30,
      "aim": "point", "point_range": 220,
      "outputs": [ { "spawn": "gravity_well", "at": "aim_point" } ] },
    { "id": "air_crosswind", "windup": 5, "active": 2, "recovery": 10, "cooldown": 30,
      "aim": "point", "point_range": 200,
      "outputs": [ { "spawn": "crosswind", "at": "actor", "offset": 130 } ] },
    { "id": "fire_patch", "windup": 6, "active": 2, "recovery": 10, "cooldown": 30,
      "aim": "point", "point_range": 200,
      "outputs": [ { "spawn": "heat_patch", "at": "aim_point" } ] },
    { "id": "water_surge", "windup": 6, "active": 2, "recovery": 10, "cooldown": 30,
      "aim": "point", "point_range": 200,
      "outputs": [ { "spawn": "wake", "at": "actor", "offset": 50, "count": 3, "spacing": 60 } ] },
    { "id": "manipulate_placeholder", "windup": 5, "active": 3, "recovery": 10,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 40, "damage": 5 },
      "aim": "point", "point_range": 160,
      "variants": { "fire": "fire_vent", "water": "water_draw", "earth": "earth_fault", "air": "air_carry" } },
    { "id": "air_carry", "windup": 4, "active": 2, "recovery": 10, "aim": "point", "point_range": 260,
      "manipulate": { "verb": "carry", "eligible": ["mobile"], "select_range": 260,
                      "standalone": { "radius": 30, "impulse": 200 } } },
    { "id": "spit", "windup": 20, "active": 2, "recovery": 40,
      "outputs": [ { "spawn": "spit_bolt", "at": "actor", "offset": 20, "speed": 300 } ] },
    { "id": "earth_fault", "windup": 10, "active": 2, "recovery": 14, "aim": "point", "point_range": 240,
      "manipulate": { "verb": "fault",
                      "rupture": { "length": 200, "width": 30, "damage": 6, "impulse": 500, "spawn": "fault_line" } } },
    { "id": "fire_vent", "windup": 5, "active": 2, "recovery": 10, "aim": "point", "point_range": 220,
      "manipulate": { "verb": "vent", "eligible": ["hot"], "select_range": 260,
                      "standalone": { "radius": 30, "damage": 3 } } },
    { "id": "water_draw", "windup": 6, "active": 2, "recovery": 12, "aim": "point", "point_range": 260,
      "manipulate": { "verb": "draw", "eligible": ["wet"], "select_range": 300,
                      "standalone": { "radius": 30, "impulse": 80 } } },
    { "id": "ultimate", "windup": 12, "active": 4, "recovery": 20,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 200, "damage": 80 },
      "movement": { "speed_mul": 0.0 }, "meter_cost": 100 },
    { "id": "bite", "windup": 10, "active": 2, "recovery": 20,
      "hitbox": { "shape": "arc", "range": 22, "angle_deg": 90, "damage": 3 },
      "movement": { "speed_mul": 0.2 } },
    { "id": "lunge", "windup": 30, "active": 8, "recovery": 40,
      "hitbox": { "shape": "circle", "offset": 0, "radius": 18, "damage": 10 },
      "movement": { "speed_mul": 0.0, "lunge_speed": 500, "lunge_from": 30, "lunge_ticks": 8 } }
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
      "slots": { "strike": "strike_1" } },
    { "id": "swarm", "team": "enemy", "motion": "steered",
      "stats": { "max_health": 4, "max_speed": 110, "accel": 900, "radius": 9 },
      "slots": { "strike": "bite" },
      "ai": { "nav_class": "ground", "role": "swarm", "attack_slot": "strike", "attack_range": 14 } },
    { "id": "rusher", "team": "enemy", "motion": "steered",
      "stats": { "max_health": 30, "max_speed": 90, "accel": 600, "radius": 14 },
      "slots": { "strike": "lunge" },
      "ai": { "nav_class": "large", "role": "rusher", "attack_slot": "strike", "attack_range": 120 } },
    { "id": "bulwark", "team": "enemy", "motion": "steered",
      "stats": { "max_health": 300, "max_speed": 80, "accel": 600, "radius": 16, "mass": 3 },
      "slots": { "strike": "bite" },
      "ai": { "nav_class": "large", "role": "bulwark", "attack_slot": "strike", "attack_range": 14 } },
    { "id": "spitter", "team": "enemy", "motion": "steered",
      "stats": { "max_health": 40, "max_speed": 60, "accel": 500, "radius": 12 },
      "slots": { "strike": "spit" },
      "ai": { "nav_class": "large", "role": "spitter", "attack_slot": "strike", "attack_range": 240 } },
    { "id": "carrier_earth", "team": "enemy", "motion": "static", "offers_element": "earth",
      "stats": { "max_health": 50, "max_speed": 0, "accel": 0, "radius": 16 } },
    { "id": "carrier_water", "team": "enemy", "motion": "static", "offers_element": "water",
      "stats": { "max_health": 50, "max_speed": 0, "accel": 0, "radius": 16 } }
  ],
  "nav_classes": [ { "id": "ground", "clearance": 10 }, { "id": "large", "clearance": 16 } ],
  "pressure": [
    { "id": "default", "max_attackers": 2, "role_caps": { "rusher": 1 }, "attack_gap_ticks": 20, "retarget_ticks": 30 },
    { "id": "harder", "max_attackers": 5, "role_caps": { "rusher": 2 }, "attack_gap_ticks": 6, "retarget_ticks": 30 }
  ],
  "encounters": [
    { "id": "test_wave", "map": "test_arena", "live_cap": 20, "max_spawns_per_tick": 4,
      "groups": [
        { "archetype": "swarm", "count": 30, "pattern": "front", "points": ["north"], "width": 200,
          "at": 0, "every": 60, "times": 3, "jitter": 5 },
        { "archetype": "rusher", "count": 2, "pattern": "lanes", "points": ["north", "west"], "stagger": 30, "at": 10 }
      ] },
    { "id": "test_single", "map": "test_arena", "live_cap": 10,
      "groups": [ { "archetype": "swarm", "count": 3, "pattern": "front", "points": ["west"], "width": 60 } ] },
    { "id": "other_gap", "map": "other_arena", "live_cap": 10,
      "groups": [ { "archetype": "swarm", "count": 3, "pattern": "lanes", "points": ["gap"] } ] }
  ],
  "maps": [
    { "id": "test_arena", "width": 1000, "height": 1000, "nav_cell": 25, "player_start": [500, 800],
      "colliders": [
        { "shape": "aabb", "min": [200, 480], "max": [800, 520] },
        { "shape": "circle", "center": [150, 200], "radius": 40 }
      ],
      "spawn_points": [ { "id": "north", "pos": [500, 100] }, { "id": "west", "pos": [60, 500] } ],
      "sources": [ { "id": "pool", "kind": "water", "pos": [850, 850] } ] },
    { "id": "other_arena", "width": 600, "height": 600, "nav_cell": 20, "player_start": [50, 50],
      "colliders": [
        { "shape": "aabb", "min": [200, 0], "max": [300, 100] },
        { "shape": "aabb", "min": [304, 0], "max": [400, 100] },
        { "shape": "aabb", "min": [430, 430], "max": [570, 450] },
        { "shape": "aabb", "min": [430, 550], "max": [570, 570] },
        { "shape": "aabb", "min": [430, 450], "max": [450, 550] },
        { "shape": "aabb", "min": [550, 450], "max": [570, 550] }
      ],
      "spawn_points": [ { "id": "gap", "pos": [302, 50] }, { "id": "open", "pos": [100, 300] } ] }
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
        manipulate_select: 0,
        strike_hold: 0,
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

/// `pack_json` with every archetype's `simple` rule removed (M6.4e): Strike is melee at any
/// distance, for tests of the strikes and heavies themselves against far enemies.
pub fn without_simple_rule(pack_json: &str) -> String {
    let mut json: serde_json::Value = serde_json::from_str(pack_json).expect("valid JSON");
    for a in json["archetypes"].as_array_mut().expect("archetypes") {
        a.as_object_mut().expect("archetype").remove("simple");
    }
    json.to_string()
}

/// Put the pre-M6.5a moves back on the spell slots (Control, Manipulate and Ultimate
/// following the active element), for tests of those moves.
pub fn equip_old_moves(world: &mut World, actor: crate::entity::EntityId) {
    for (slot, action) in [
        ("control", "control_placeholder"),
        ("manipulate", "manipulate_placeholder"),
        ("ultimate", "ultimate"),
    ] {
        let (s, a) = (world.pack().slot(slot), world.pack().action(action));
        if let (Some(s), Some(a)) = (s, a) {
            world.equip(actor, s, a);
        }
    }
}
