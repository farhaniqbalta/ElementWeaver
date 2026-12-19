//! M6.5: no enemy dies to one ordinary hit (a combo strike or a ranged shot) on the shipped pack.
//! Heavies, Ultimates and big fields may still kill in one.

use serde_json::Value;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

fn damages(v: &Value, out: &mut Vec<f64>) {
    match v {
        Value::Object(m) => {
            for (k, x) in m {
                match (k.as_str(), x.as_f64()) {
                    ("damage", Some(d)) => out.push(d),
                    _ => damages(x, out),
                }
            }
        }
        Value::Array(a) => a.iter().for_each(|x| damages(x, out)),
        _ => {}
    }
}

#[test]
fn no_enemy_dies_to_one_ordinary_hit() {
    let pack: Value = serde_json::from_str(SHIPPED).unwrap();
    let mut hits = Vec::new();
    for a in pack["actions"].as_array().unwrap() {
        let id = a["id"].as_str().unwrap();
        if [
            "strike_1", "strike_2", "strike_3", "ranged_1", "ranged_2", "ranged_3",
        ]
        .iter()
        .any(|s| id.ends_with(s))
        {
            damages(a, &mut hits);
        }
    }
    for p in pack["phenomena"].as_array().unwrap() {
        if p["id"].as_str().unwrap().contains("_shot") {
            damages(p, &mut hits);
        }
    }
    let biggest = hits.iter().cloned().fold(0.0, f64::max);
    assert!(biggest >= 20.0, "found the combo finishers ({biggest})");
    for a in pack["archetypes"].as_array().unwrap() {
        let id = a["id"].as_str().unwrap();
        if a["team"] != "enemy" || id == "bouncer" {
            continue; // bouncer: a bench prop, not an enemy anyone fights
        }
        let health = a["stats"]["max_health"].as_f64().unwrap();
        assert!(
            health > biggest,
            "{id}: {health} health dies to one {biggest} hit"
        );
    }
}

/// M6.5: a tap aims at the nearest enemy in range wherever it stands, behind the player too.
#[test]
fn a_tap_turns_to_an_enemy_behind() {
    use game_core::{Pack, Vec2, World, WorldConfig};
    use std::sync::Arc;
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let cfg = WorldConfig {
        width: 2000.0,
        height: 1400.0,
        ..WorldConfig::default()
    };
    let mut w = World::new(cfg, pack.clone());
    let at = Vec2::new(600.0, 700.0);
    let p = w.spawn_actor(pack.archetype("player").unwrap(), at);
    w.set_loadout(p, &[pack.element("fire").unwrap()]);
    w.spawn_actor(
        pack.archetype("swarm").unwrap(),
        at + Vec2::new(-120.0, 0.0),
    ); // the player faces east
    let aim = w.resolve_aim(p, pack.action("fire_strike_1").unwrap(), Vec2::ZERO, None);
    assert!(
        aim.aim.x < -0.99,
        "the tap turns west to the enemy: {:?}",
        aim.aim
    );
}
