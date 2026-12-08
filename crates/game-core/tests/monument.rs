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

// --- Task 2: settle ---

const SETTLE: &str = r#", "drag": 3.5, "settle": { "into": "slab_wall" }"#;

fn drive_at(w: &mut World, p: EntityId, x: f32, y: f32) {
    let slot = w.pack().slot("control").unwrap();
    let tick = w.tick();
    for kind in [
        CommandKind::SlotPress {
            slot,
            aim_x: x,
            aim_y: y,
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

/// Distance from `p` to the wall's core segment, minus the wall's half-width.
fn gap_to(wall: &game_core::field::Field, p: Vec2) -> f32 {
    let axis = Vec2::from_angle(wall.angle);
    let along = (p - wall.pos).dot(axis).clamp(-130.0, 130.0);
    (p - (wall.pos + axis * along)).length() - 40.0
}

fn settled(phenomena: &str, at: Vec2) -> (World, EntityId) {
    let mut w = world(phenomena);
    let p = spawn(&mut w, "player", at.x, at.y);
    drive(&mut w, p);
    steps(&mut w, 130);
    (w, p)
}

#[test]
fn a_field_settles_into_a_wall_where_it_comes_to_rest() {
    let (w, p) = settled(&slab(SETTLE), Vec2::new(100.0, 500.0));
    assert!(slabs(&w, "slab").is_empty(), "the slab is replaced");
    let walls = slabs(&w, "slab_wall");
    assert_eq!(walls.len(), 1);
    let wall = &walls[0];
    assert!(
        (370.0..=430.0).contains(&(wall.pos.x - 100.0)),
        "at rest: {:?}",
        wall.pos
    );
    assert!(
        (wall.angle - std::f32::consts::FRAC_PI_2).abs() < 1e-4,
        "same angle"
    );
    assert_eq!(wall.owner, p, "same owner");
}

#[test]
fn settles_in_front_of_a_stone_bastion() {
    let mut w = world(&slab(SETTLE));
    let def = w.pack().phenomenon("slab_wall").unwrap();
    let o = game_core::field::Origin::ENVIRONMENT;
    let bastion = w
        .spawn_field_oriented(def, Vec2::new(350.0, 500.0), std::f32::consts::FRAC_PI_2, o)
        .unwrap();
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    let mut furthest = 0.0f32;
    for _ in 0..130 {
        w.step();
        if let Some(s) = slabs(&w, "slab").first() {
            furthest = furthest.max(s.pos.x);
        }
    }
    assert!(
        furthest <= 270.0 + 0.01,
        "never overlapped the bastion: {furthest}"
    );
    let walls: Vec<_> = slabs(&w, "slab_wall")
        .into_iter()
        .filter(|f| w.fields().get(bastion).map(|b| b.serial) != Some(f.serial))
        .collect();
    assert_eq!(walls.len(), 1, "settled in front");
    assert!(
        (240.0..=270.01).contains(&walls[0].pos.x),
        "{:?}",
        walls[0].pos
    );
}

#[test]
fn settles_in_front_of_a_map_wall() {
    // test_arena: a bar wall y 480..520 across x 200..800.
    let pack = Arc::new(Pack::from_json(&json(&slab(SETTLE))).unwrap());
    let mut w = World::from_map(pack, "test_arena", 3).unwrap();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    drive_at(&mut w, p, 0.0, -1.0);
    let mut nearest = f32::MAX;
    for _ in 0..130 {
        w.step();
        if let Some(s) = slabs(&w, "slab").first() {
            nearest = nearest.min(s.pos.y);
        }
    }
    assert!(
        nearest >= 560.0 - 0.01,
        "never crossed into the bar: {nearest}"
    );
    let walls = slabs(&w, "slab_wall");
    assert_eq!(walls.len(), 1);
    assert!(
        (560.0 - 0.01..=590.0).contains(&walls[0].pos.y),
        "{:?}",
        walls[0].pos
    );
}

#[test]
fn settles_at_the_arena_edge() {
    let mut w = world(&slab(SETTLE));
    let p = spawn(&mut w, "player", 700.0, 500.0);
    // Between the stopping point and the edge: no room to push them out past the wall.
    let pinned: Vec<_> = [470.0, 530.0]
        .iter()
        .map(|&y| spawn(&mut w, "ally", 990.0, y))
        .collect();
    drive(&mut w, p);
    steps(&mut w, 130);
    let walls = slabs(&w, "slab_wall");
    assert_eq!(walls.len(), 1);
    // Vertical slab, half-width 40: wholly inside the arena.
    assert!(walls[0].pos.x <= 960.0 + 0.01, "{:?}", walls[0].pos);
    for e in pinned {
        let e = w.entity(e).unwrap();
        assert!(
            gap_to(&walls[0], e.pos) >= e.radius() - 0.5,
            "inside: {:?}",
            e.pos
        );
    }
}

#[test]
fn settles_when_its_lifetime_ends() {
    // No drag: 1400 px/s for 10 ticks.
    let short = slab(r#", "settle": { "into": "slab_wall" }"#).replacen(
        r#""lifetime": 120"#,
        r#""lifetime": 10"#,
        1,
    );
    let (w, _) = settled(&short, Vec2::new(100.0, 500.0));
    let walls = slabs(&w, "slab_wall");
    assert_eq!(walls.len(), 1);
    assert!(
        (300.0..=360.0).contains(&walls[0].pos.x),
        "{:?}",
        walls[0].pos
    );
}

#[test]
fn settles_when_its_hit_cap_is_spent() {
    let capped = slab(SETTLE).replace(r#""max_hits": 64"#, r#""max_hits": 2"#);
    let mut w = world(&capped);
    let p = spawn(&mut w, "player", 100.0, 500.0);
    let near: Vec<_> = [480.0, 520.0]
        .iter()
        .map(|&y| spawn(&mut w, "dummy", 250.0, y))
        .collect();
    let far = spawn(&mut w, "dummy", 420.0, 500.0);
    drive(&mut w, p);
    steps(&mut w, 130);
    assert!(near.iter().all(|&d| w.entity(d).unwrap().health < 50));
    let walls = slabs(&w, "slab_wall");
    assert_eq!(walls.len(), 1);
    assert!(
        walls[0].pos.x < 300.0,
        "settled where the cap ran out: {:?}",
        walls[0].pos
    );
    assert_eq!(
        w.entity(far).unwrap().health,
        50,
        "nothing beyond it was hit"
    );
}

#[test]
fn a_consumed_field_does_not_settle() {
    let rule = r#""reactions": [
    { "id": "slab_quench", "priority": 99, "a": { "def": "slab" }, "b": { "tags_all": ["wet"] },
      "outputs": [ { "consume": { "who": "a" } } ] },"#;
    let j = json(&slab(SETTLE)).replace(r#""reactions": ["#, rule);
    let mut w = World::new(test_config(), Arc::new(Pack::from_json(&j).unwrap()));
    let steam = w.pack().phenomenon("steam").unwrap();
    w.spawn_field_oriented(
        steam,
        Vec2::new(250.0, 500.0),
        0.0,
        game_core::field::Origin::ENVIRONMENT,
    );
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    steps(&mut w, 130);
    assert!(slabs(&w, "slab").is_empty(), "consumed");
    assert!(
        slabs(&w, "slab_wall").is_empty(),
        "no wall from a consumed slab"
    );
}

#[test]
fn a_settled_wall_never_moves() {
    let (mut w, _) = settled(&slab(SETTLE), Vec2::new(100.0, 500.0));
    let at = slabs(&w, "slab_wall")[0].pos;
    for _ in 0..40 {
        w.step();
        assert_eq!(slabs(&w, "slab_wall")[0].pos, at);
    }
}

#[test]
fn settling_on_a_crowd_leaves_no_body_inside() {
    let mut w = world(&slab(SETTLE));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    // Same team as the caster: the slab passes them untouched, the wall lands on them.
    let crowd: Vec<_> = (0..20)
        .map(|i| {
            spawn(
                &mut w,
                "ally",
                470.0 + 15.0 * (i % 4) as f32,
                420.0 + 40.0 * (i / 4) as f32,
            )
        })
        .collect();
    drive(&mut w, p);
    steps(&mut w, 130);
    let wall = slabs(&w, "slab_wall")[0].clone();
    for c in crowd {
        let e = w.entity(c).unwrap();
        assert!(
            gap_to(&wall, e.pos) >= e.radius() - 0.5,
            "inside: {:?}",
            e.pos
        );
    }
}

#[test]
fn settling_with_a_full_field_store_still_leaves_the_wall() {
    // The slab's own slot is freed before the wall is placed.
    let mut w = world(&slab(SETTLE));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    steps(&mut w, 3);
    let cap = w.field_cap(false);
    let steam = w.pack().phenomenon("steam").unwrap();
    while w.fields().len() < cap {
        w.spawn_field_oriented(
            steam,
            Vec2::new(900.0, 900.0),
            0.0,
            game_core::field::Origin::ENVIRONMENT,
        );
    }
    steps(&mut w, 127);
    assert_eq!(slabs(&w, "slab_wall").len(), 1);
}

#[test]
fn settle_is_validated() {
    assert!(pack_error(&slab(r#", "settle": { "into": "nowhere" }"#)).contains("settle"));
    let chain = slab(SETTLE).replace(
        r#""tags": ["ground"], "solid": true"#,
        r#""tags": ["ground"], "solid": true, "settle": { "into": "slab" }"#,
    );
    assert!(pack_error(&chain).contains("settle"));
    let still = slab(SETTLE).replace(
        r#""projectile": { "damage": 1, "impulse": 500, "pierce": true, "max_hits": 64 }"#,
        r#""flow": 10"#,
    );
    assert!(
        pack_error(&still).contains("settle"),
        "{}",
        pack_error(&still)
    );
}

// --- PR #20 hardening: final impact, exact geometry ---

/// Runs `build` to the tick the slab is replaced, then runs it again to the tick before,
/// puts a dummy where the slab will stand and takes that last step.
fn final_tick_dummy(build: impl Fn() -> (World, EntityId)) -> (World, EntityId, EntityId) {
    let (mut w, _) = build();
    let (mut n, mut seen) = (0, false);
    loop {
        w.step();
        n += 1;
        assert!(n < 300);
        let live = !slabs(&w, "slab").is_empty();
        if live {
            seen = true;
        } else if seen {
            break;
        }
    }
    let (mut w, p) = build();
    steps(&mut w, n - 1);
    let s = slabs(&w, "slab")[0].clone();
    assert!(s.hit.is_empty(), "nothing hit before the last tick");
    let d = spawn(
        &mut w,
        "dummy",
        s.pos.x + s.vel.x / 60.0,
        s.pos.y + s.vel.y / 60.0,
    );
    w.step();
    assert!(slabs(&w, "slab").is_empty(), "replaced on this tick");
    (w, p, d)
}

fn assert_final_hit(w: &World, p: EntityId, d: EntityId) {
    assert!(w.entity(d).unwrap().health < 50, "the final impact landed");
    let walls = slabs(w, "slab_wall");
    assert_eq!(walls.len(), 1);
    assert_eq!(walls[0].owner, p);
}

fn launched(phenomena: &str) -> (World, EntityId) {
    let mut w = world(phenomena);
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    (w, p)
}

#[test]
fn the_final_impact_lands_when_it_comes_to_rest() {
    let (w, p, d) = final_tick_dummy(|| launched(&slab(SETTLE)));
    assert_final_hit(&w, p, d);
}

#[test]
fn the_final_impact_lands_when_its_lifetime_ends() {
    let short = slab(r#", "settle": { "into": "slab_wall" }"#).replacen(
        r#""lifetime": 120"#,
        r#""lifetime": 10"#,
        1,
    );
    let (w, p, d) = final_tick_dummy(|| launched(&short));
    assert_final_hit(&w, p, d);
}

#[test]
fn the_final_impact_lands_when_it_meets_an_obstacle() {
    let (w, p, d) = final_tick_dummy(|| {
        let (mut w, p) = launched(&slab(SETTLE));
        let def = w.pack().phenomenon("slab_wall").unwrap();
        let o = game_core::field::Origin::ENVIRONMENT;
        w.spawn_field_oriented(def, Vec2::new(350.0, 500.0), std::f32::consts::FRAC_PI_2, o);
        (w, p)
    });
    assert!(w.entity(d).unwrap().health < 50, "the final impact landed");
    assert!(
        slabs(&w, "slab_wall").iter().any(|f| f.owner == p),
        "and its wall rose"
    );
}

#[test]
fn two_slabs_settling_into_one_spot_on_one_tick_leave_one_wall() {
    // Two casters side by side: their slabs travel together and stop on the same tick.
    let mut w = world(&slab(SETTLE));
    let ps = [
        spawn(&mut w, "player", 100.0, 470.0),
        spawn(&mut w, "player", 100.0, 530.0),
    ];
    for &p in &ps {
        drive(&mut w, p);
    }
    for _ in 0..130 {
        w.step();
        let walls = slabs(&w, "slab_wall");
        assert!(
            walls.len() <= 1,
            "overlapping walls: {:?}",
            walls.iter().map(|f| f.pos).collect::<Vec<_>>()
        );
    }
    assert_eq!(slabs(&w, "slab_wall").len(), 1);
}

/// Independent overlap check of a capsule (segment `a`–`b`, radius `r`) against a box:
/// dense sampling of the box outline, with a 0.05 px tolerance.
fn capsule_hits_box(a: Vec2, b: Vec2, r: f32, min: Vec2, max: Vec2) -> bool {
    let seg = |p: Vec2| {
        let ab = b - a;
        let t = ((p - a).dot(ab) / ab.length_squared().max(1e-12)).clamp(0.0, 1.0);
        (a + ab * t - p).length()
    };
    let inside = |p: Vec2| p.x > min.x && p.x < max.x && p.y > min.y && p.y < max.y;
    if inside(a) || inside(b) {
        return true;
    }
    let n = ((max - min).x.max((max - min).y) / 0.25) as usize;
    (0..=n).any(|i| {
        let f = i as f32 / n as f32;
        let (x, y) = (min.x + (max.x - min.x) * f, min.y + (max.y - min.y) * f);
        [
            Vec2::new(x, min.y),
            Vec2::new(x, max.y),
            Vec2::new(min.x, y),
            Vec2::new(max.x, y),
        ]
        .iter()
        .any(|&p| seg(p) < r - 0.05)
    })
}

/// Slab capsule: core ±130 along its angle, radius 40.
fn slab_hits_box(f: &game_core::field::Field, min: Vec2, max: Vec2) -> bool {
    let axis = Vec2::from_angle(f.angle);
    capsule_hits_box(f.pos - axis * 130.0, f.pos + axis * 130.0, 40.0, min, max)
}

/// A world on a map whose only colliders are `boxes`.
fn boxed_world(boxes: &[(Vec2, Vec2)]) -> World {
    let colliders: Vec<String> = boxes
        .iter()
        .map(|(a, b)| {
            format!(
                r#"{{ "shape": "aabb", "min": [{}, {}], "max": [{}, {}] }}"#,
                a.x, a.y, b.x, b.y
            )
        })
        .collect();
    let map = format!(
        r#""maps": [
    {{ "id": "boxes", "width": 2000, "height": 1000, "nav_cell": 25, "player_start": [100, 500],
      "colliders": [ {} ], "spawn_points": [], "sources": [] }},"#,
        colliders.join(", ")
    );
    let j = json(&slab(SETTLE)).replacen(r#""maps": ["#, &map, 1);
    World::from_map(Arc::new(Pack::from_json(&j).unwrap()), "boxes", 3).unwrap()
}

/// Casts from `at` toward `aim` and checks every tick that neither the slab nor its wall
/// overlaps any box (independent check). Returns the walls left.
fn cast_between(boxes: &[(Vec2, Vec2)], at: Vec2, aim: Vec2) -> Vec<game_core::field::Field> {
    let mut w = boxed_world(boxes);
    let p = spawn(&mut w, "player", at.x, at.y);
    drive_at(&mut w, p, aim.x, aim.y);
    for _ in 0..130 {
        w.step();
        for f in slabs(&w, "slab")
            .iter()
            .chain(slabs(&w, "slab_wall").iter())
        {
            for &(min, max) in boxes {
                assert!(
                    !slab_hits_box(f, min, max),
                    "{:?} at {:?} overlaps {min:?}..{max:?}",
                    f.angle,
                    f.pos
                );
            }
        }
    }
    slabs(&w, "slab_wall")
}

#[test]
fn a_slab_fits_a_corridor_one_px_wider_than_itself() {
    // Slab span across its travel: 260 + 2 × 40 = 340. Corridor 342 tall, x 600..1400.
    let boxes = [
        (Vec2::new(600.0, 0.0), Vec2::new(1400.0, 329.0)),
        (Vec2::new(600.0, 671.0), Vec2::new(1400.0, 1000.0)),
    ];
    let walls = cast_between(&boxes, Vec2::new(400.0, 500.0), Vec2::new(1.0, 0.0));
    assert_eq!(walls.len(), 1);
    assert!(
        walls[0].pos.x > 750.0,
        "travelled into the corridor: {:?}",
        walls[0].pos
    );
}

#[test]
fn a_slab_wider_than_the_corridor_stops_at_its_mouth() {
    let boxes = [
        (Vec2::new(600.0, 0.0), Vec2::new(1400.0, 333.0)),
        (Vec2::new(600.0, 667.0), Vec2::new(1400.0, 1000.0)),
    ];
    let walls = cast_between(&boxes, Vec2::new(400.0, 500.0), Vec2::new(1.0, 0.0));
    assert_eq!(walls.len(), 1);
    assert!(
        walls[0].pos.x < 600.0,
        "stopped in front: {:?}",
        walls[0].pos
    );
}

#[test]
fn an_oblique_slab_never_overlaps_a_box_corner() {
    for (i, aim) in [(1.0, 0.35), (1.0, -0.6), (0.8, 1.0)].iter().enumerate() {
        let aim = Vec2::new(aim.0, aim.1).normalize_or(Vec2::new(1.0, 0.0));
        let boxes = [(
            Vec2::new(700.0 + 37.0 * i as f32, 380.0),
            Vec2::new(900.0, 520.0),
        )];
        cast_between(
            &boxes,
            Vec2::new(400.0, 520.0 - 150.0 * aim.y.signum()),
            aim,
        );
    }
}

// --- Presentation provenance (snapshot v9): never read by a rule ---

use game_core::field::FieldEnd;
use game_core::world::Event;

fn events(w: &mut World) -> Vec<Event> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev
}

fn def_named(w: &World, name: &str) -> game_core::phenomena::PhenomenonId {
    w.pack().phenomenon(name).unwrap()
}

#[test]
fn a_settled_wall_names_the_field_it_replaced_and_the_drive_names_the_slab() {
    let mut w = world(&slab(SETTLE));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    let mut ev = Vec::new();
    for _ in 0..130 {
        w.step();
        ev.extend(events(&mut w));
    }
    let serial = ev
        .iter()
        .find_map(|e| match *e {
            Event::ActionStarted { serial, .. } => Some(serial),
            _ => None,
        })
        .expect("the drive started");
    let (slab_def, wall_def) = (def_named(&w, "slab"), def_named(&w, "slab_wall"));
    let (slab_id, action) = ev
        .iter()
        .find_map(|e| match *e {
            Event::FieldSpawned {
                field, def, action, ..
            } if def == slab_def => Some((field, action)),
            _ => None,
        })
        .expect("slab spawned");
    assert_eq!(action, Some(serial), "the slab came from this drive");
    let ended = ev.iter().find_map(|e| match *e {
        Event::FieldEnded {
            field, reason, pos, ..
        } if field == slab_id => Some((reason, pos)),
        _ => None,
    });
    let (reason, at) = ended.expect("slab ended");
    assert_eq!(reason, FieldEnd::Replaced);
    let wall = ev
        .iter()
        .find_map(|e| match *e {
            Event::FieldSpawned {
                def,
                parent,
                action,
                field,
            } if def == wall_def => Some((parent, action, field)),
            _ => None,
        })
        .expect("wall spawned");
    assert_eq!(wall.0, Some(slab_id), "the wall names the slab");
    assert_eq!(wall.1, None, "the wall is not an action output");
    assert_eq!(
        w.fields().get(wall.2).unwrap().pos,
        at,
        "rises where the slab ended"
    );
}

#[test]
fn a_slab_stopped_by_a_bastion_ends_blocked_where_it_stopped() {
    let mut w = world(&slab(""));
    let def = def_named(&w, "slab_wall");
    let o = game_core::field::Origin::ENVIRONMENT;
    w.spawn_field_oriented(def, Vec2::new(350.0, 500.0), std::f32::consts::FRAC_PI_2, o)
        .unwrap();
    let p = spawn(&mut w, "player", 100.0, 500.0);
    drive(&mut w, p);
    let slab_def = def_named(&w, "slab");
    let mut ended = None;
    for _ in 0..130 {
        w.step();
        for e in events(&mut w) {
            if let Event::FieldEnded {
                def, reason, pos, ..
            } = e
            {
                if def == slab_def {
                    ended = Some((reason, pos));
                }
            }
        }
    }
    let (reason, pos) = ended.expect("slab ended");
    assert_eq!(reason, FieldEnd::Blocked);
    assert!(pos.x < 350.0, "short of the bastion: {pos:?}");
}

#[test]
fn a_slab_that_runs_out_ends_expired() {
    let mut w = world(&slab(""));
    let p = spawn(&mut w, "player", 100.0, 300.0);
    drive_at(&mut w, p, 0.0, 1.0);
    let slab_def = def_named(&w, "slab");
    let mut reasons = Vec::new();
    for _ in 0..130 {
        w.step();
        for e in events(&mut w) {
            if let Event::FieldEnded { def, reason, .. } = e {
                if def == slab_def {
                    reasons.push(reason);
                }
            }
        }
    }
    assert_eq!(reasons, vec![FieldEnd::Expired]);
}

#[test]
fn a_single_hit_slab_ends_spent_at_its_target() {
    let mut w = world(&slab("").replace(r#""max_hits": 64"#, r#""max_hits": 1"#));
    let p = spawn(&mut w, "player", 100.0, 500.0);
    spawn(&mut w, "bouncer", 300.0, 500.0);
    drive(&mut w, p);
    let slab_def = def_named(&w, "slab");
    let mut ended = None;
    for _ in 0..60 {
        w.step();
        for e in events(&mut w) {
            if let Event::FieldEnded {
                def,
                reason,
                consumed,
                pos,
                ..
            } = e
            {
                if def == slab_def {
                    ended = Some((reason, consumed, pos));
                }
            }
        }
    }
    let (reason, consumed, pos) = ended.expect("slab ended");
    assert_eq!(reason, FieldEnd::Hit);
    assert!(consumed, "v5 flag unchanged for hits");
    assert!((200.0..=360.0).contains(&pos.x), "at the target: {pos:?}");
}

#[test]
fn every_action_instance_has_its_own_serial_and_a_new_world_restarts_them() {
    let run = || {
        let mut w = world(&slab(""));
        let p = spawn(&mut w, "player", 100.0, 300.0);
        let mut ev = Vec::new();
        for _ in 0..3 {
            drive_at(&mut w, p, 0.0, 1.0);
            for _ in 0..8 {
                w.step();
                ev.extend(events(&mut w));
            }
        }
        ev
    };
    let ev = run();
    let started: Vec<u32> = ev
        .iter()
        .filter_map(|e| match *e {
            Event::ActionStarted { serial, .. } => Some(serial),
            _ => None,
        })
        .collect();
    let ended: Vec<u32> = ev
        .iter()
        .filter_map(|e| match *e {
            Event::ActionEnded { serial, .. } => Some(serial),
            _ => None,
        })
        .collect();
    assert_eq!(
        started,
        vec![0, 1, 2],
        "same action three times: three instances"
    );
    assert_eq!(ended, started, "each end names its instance");
    let again: Vec<u32> = run()
        .iter()
        .filter_map(|e| match *e {
            Event::ActionStarted { serial, .. } => Some(serial),
            _ => None,
        })
        .collect();
    assert_eq!(again, started, "serials restart with the world");
}
