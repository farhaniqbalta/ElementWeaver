//! EH01 Monument Drive core capabilities: field drag, outward impulse spread, settling
//! (design: docs/superpowers/specs/2026-12-04-eh01-monument-drive-design.md).
//! A test-pack `slab` launched from the Control slot exercises each one.

use game_core::testing::{test_config, TEST_PACK_JSON};
use game_core::{Command, CommandKind, EntityId, Pack, Vec2, World};
use std::sync::Arc;

/// `slab` (travelling line, broad face forward) with `extra` merged into its JSON.
fn slab(extra: &str) -> String {
    format!(
        r#""phenomena": [
    {{ "id": "slab", "shape": {{ "line": {{ "length": 260, "width": 80 }} }}, "lifetime": 120,
      "projectile": {{ "damage": 1, "impulse": 500, "pierce": true, "max_hits": 64{proj} }}{extra} }},
    {{ "id": "slab_wall", "shape": {{ "line": {{ "length": 260, "width": 80 }} }}, "lifetime": 180,
      "tags": ["ground"], "solid": true }},"#,
        proj = if extra.contains("SPREAD") {
            r#", "impulse_spread_deg": 60"#
        } else {
            ""
        },
        extra = extra.replace("SPREAD", ""),
    )
}

const DRIVE: &str = r#"{ "id": "drive", "windup": 1, "active": 1, "recovery": 4,
      "outputs": [ { "spawn": "slab", "at": "actor", "offset": 0, "speed": 1400, "turn_deg": 90 } ] },"#;

fn json(phenomena: &str) -> String {
    TEST_PACK_JSON
        .replace(r#""phenomena": ["#, phenomena)
        .replace(r#""actions": ["#, &format!("\"actions\": [\n    {DRIVE}"))
        .replace(
            r#""control": "control_placeholder""#,
            r#""control": "drive""#,
        )
}

fn world(phenomena: &str) -> World {
    World::new(
        test_config(),
        Arc::new(Pack::from_json(&json(phenomena)).unwrap()),
    )
}

fn pack_error(phenomena: &str) -> String {
    match Pack::from_json(&json(phenomena)) {
        Err(e) => format!("{e:?}"),
        Ok(_) => panic!("pack must be rejected"),
    }
}

fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
    let a = w.pack().archetype(name).unwrap();
    w.spawn_actor(a, Vec2::new(x, y))
}

fn drive(w: &mut World, p: EntityId) {
    let slot = w.pack().slot("control").unwrap();
    let tick = w.tick();
    for kind in [
        CommandKind::SlotPress {
            slot,
            aim_x: 1.0,
            aim_y: 0.0,
        },
        CommandKind::SlotRelease { slot },
    ] {
        w.submit(Command {
            tick,
            actor: p,
            kind,
        });
    }
}

fn steps(w: &mut World, n: usize) {
    for _ in 0..n {
        w.step();
    }
}

fn slabs(w: &World, name: &str) -> Vec<game_core::field::Field> {
    let def = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == def)
        .map(|(_, f)| f.clone())
        .collect()
}

// --- Task 1: drag and impulse spread ---

#[test]
fn drag_slows_a_launched_field_to_rest() {
    let mut w = world(&slab(r#", "drag": 3.5"#));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    steps(&mut w, 3);
    let from = slabs(&w, "slab")[0].pos.x;
    assert!(slabs(&w, "slab")[0].vel.x > 1000.0, "fast start");
    steps(&mut w, 110);
    let s = &slabs(&w, "slab")[0];
    assert_eq!(s.vel, Vec2::ZERO, "came to rest");
    let travelled = s.pos.x - 100.0;
    assert!(
        (370.0..=430.0).contains(&travelled),
        "about 400 px: {travelled} (from {from})"
    );
}

#[test]
fn spread_pushes_edge_targets_outward_and_centre_targets_forward() {
    let mut w = world(&slab("SPREAD"));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    // The slab's long axis is vertical (aim +x, turned 90 deg); half-length 130.
    let centre = spawn(&mut w, "bouncer", 300.0, 500.0);
    let below = spawn(&mut w, "bouncer", 300.0, 565.0); // offset 65: half way out
    let above = spawn(&mut w, "bouncer", 300.0, 435.0);
    drive(&mut w, p);
    steps(&mut w, 12);
    let deg = |e: EntityId| {
        let v = w.entity(e).unwrap().vel;
        v.y.atan2(v.x).to_degrees()
    };
    assert!(
        deg(centre).abs() < 1.0,
        "centre: straight ahead, {}",
        deg(centre)
    );
    assert!(
        (deg(below) - 30.0).abs() < 1.5,
        "below: 30 deg outward, {}",
        deg(below)
    );
    assert!(
        (deg(above) + 30.0).abs() < 1.5,
        "above: 30 deg outward, {}",
        deg(above)
    );
}

#[test]
fn zero_spread_keeps_todays_push() {
    let mut w = world(&slab(""));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    let below = spawn(&mut w, "bouncer", 300.0, 565.0);
    drive(&mut w, p);
    steps(&mut w, 12);
    let v = w.entity(below).unwrap().vel;
    assert!(
        v.y.abs() < 1e-3 && v.x > 0.0,
        "straight along the travel: {v:?}"
    );
}

#[test]
fn drag_and_spread_are_validated() {
    assert!(pack_error(&slab(r#", "drag": 25"#)).contains("drag"));
    let wide = slab("SPREAD").replace(r#""impulse_spread_deg": 60"#, r#""impulse_spread_deg": 95"#);
    assert!(pack_error(&wide).contains("impulse_spread_deg"));
}
