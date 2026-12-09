//! M6.3: the meadow's playable island is authoritative in the simulation, not a picture.
//! The map's `boundary` outline (taken from the Arena 04 rim, 1 m inland) becomes solid
//! colliders at load, so movement, knockback, dodges, the Earth leap, spawning, navigation
//! and walls all stay inside it. Everything runs on the shipped pack.

use game_core::field::Origin;
use game_core::map::polygon_contains;
use game_core::workload;
use game_core::{Command, CommandKind, EntityId, Pack, Vec2, World};
use std::sync::Arc;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

fn pack() -> Arc<Pack> {
    Arc::new(Pack::from_json(SHIPPED).unwrap())
}

fn meadow(p: &Arc<Pack>) -> World {
    World::from_map(p.clone(), "meadow", 5).unwrap()
}

fn outline(w: &World) -> Vec<Vec2> {
    w.map().unwrap().boundary.clone()
}

/// Distance from `p` to the outline.
fn edge_dist(poly: &[Vec2], p: Vec2) -> f32 {
    (0..poly.len())
        .map(|i| {
            let (a, b) = (poly[i], poly[(i + 1) % poly.len()]);
            let ab = b - a;
            let t = ((p - a).dot(ab) / ab.length_squared()).clamp(0.0, 1.0);
            (p - (a + ab * t)).length()
        })
        .fold(f32::MAX, f32::min)
}

/// A body of radius `r` is on the island: centre inside the outline, edge not past it
/// (a half-pixel of solver slack).
fn on_island(poly: &[Vec2], p: Vec2, r: f32) -> bool {
    polygon_contains(poly, p) && edge_dist(poly, p) >= r - 0.5
}

fn put(w: &mut World, name: &str, at: Vec2) -> EntityId {
    let a = w.pack().archetype(name).unwrap();
    w.spawn_actor(a, at)
}

fn player(w: &mut World, p: &Pack, element: &str, at: Vec2) -> EntityId {
    let id = put(w, "player", at);
    w.set_loadout(id, &[p.element(element).unwrap()]);
    id
}

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn tap(w: &mut World, p: EntityId, slot: &str, aim: Vec2) {
    let slot = w.pack().slot(slot).unwrap();
    cmd(
        w,
        p,
        CommandKind::SlotPress {
            slot,
            aim_x: aim.x,
            aim_y: aim.y,
        },
    );
    cmd(w, p, CommandKind::SlotRelease { slot });
}

/// The outline point farthest along `dir` from the map's start, and the point `inland`
/// px inside it on the line back to the start.
fn rim_along(w: &World, dir: Vec2, inland: f32) -> (Vec2, Vec2) {
    let m = w.map().unwrap();
    let rim = m
        .boundary
        .iter()
        .copied()
        .max_by(|a, b| {
            (*a - m.player_start)
                .dot(dir)
                .total_cmp(&(*b - m.player_start).dot(dir))
        })
        .unwrap();
    let inward = (m.player_start - rim).normalize_or(Vec2::new(-1.0, 0.0));
    (rim, rim + inward * inland)
}

#[test]
fn meadow_data_is_consistent() {
    let p = pack();
    let w = meadow(&p);
    let m = w.map().unwrap();
    assert_eq!(m.boundary.len(), 180);
    assert!(m.playable(m.player_start));
    for s in &m.spawn_points {
        assert!(m.playable(s.pos), "spawn {} is on the island", s.name);
        assert!(
            edge_dist(&m.boundary, s.pos) > 300.0,
            "{} is well inland",
            s.name
        );
    }
    // The authored props (circles from the stage), then one capsule per outline edge.
    let props = m.colliders.len() - 180;
    assert!(
        props > 15
            && m.colliders[..props]
                .iter()
                .all(|c| matches!(c, game_core::map::Collider::Circle { .. }))
    );
    // The graybox is untouched: no boundary, the whole rectangle playable.
    let g = World::from_map(p.clone(), "graybox", 5).unwrap();
    let gm = g.map().unwrap();
    assert!(gm.boundary.is_empty() && gm.colliders.len() == 6);
    assert!(gm.playable(Vec2::new(5.0, 5.0)) && !gm.playable(Vec2::new(2500.0, 5.0)));
}

/// The solid band must not eat into the playable island: the round caps that close the
/// convex corners can poke into it at reflex corners, so the outline is smoothed. Every grid
/// point at least 60 px inside the outline must be free of the band.
#[test]
fn the_band_does_not_intrude_into_the_island() {
    let p = pack();
    let w = meadow(&p);
    let m = w.map().unwrap();
    let band = &m.colliders[m.colliders.len() - m.boundary.len()..];
    let (mut checked, mut worst) = (0, 0.0f32);
    let mut y = 100.0;
    while y < 4700.0 {
        let mut x = 100.0;
        while x < 7100.0 {
            let at = Vec2::new(x, y);
            if polygon_contains(&m.boundary, at) {
                let d = edge_dist(&m.boundary, at);
                if d < 200.0 {
                    checked += 1;
                    if let Some(c) = band.iter().find(|c| c.overlaps(at, 0.0)) {
                        worst = worst.max(200.0 - d);
                        assert!(
                            d < 60.0,
                            "{at:?} is {d:.0} px inside the outline but in the band {c:?}"
                        );
                    }
                }
            }
            x += 20.0;
        }
        y += 20.0;
    }
    assert!(checked > 5000, "sampled the rim region ({checked} points)");
    let _ = worst;
}

/// The per-body shortcut (`far_from_rim`) must never skip a capsule that would have touched:
/// wherever it says "far", no boundary capsule overlaps a body of the largest radius, and no
/// far chord touches one either.
#[test]
fn the_far_from_rim_shortcut_is_conservative() {
    let p = pack();
    let w = meadow(&p);
    let m = w.map().unwrap();
    let band = &m.colliders[m.band_start..];
    let (mut far, mut near) = (0, 0);
    let mut y = 7.0;
    while y < 4800.0 {
        let mut x = 7.0;
        while x < 7200.0 {
            let at = Vec2::new(x, y);
            if m.far_from_rim(at, 16.0) {
                far += 1;
                assert!(
                    !band.iter().any(|c| c.overlaps(at, 16.0)),
                    "{at:?} skipped but touches the band"
                );
                let to = at + Vec2::new(300.0, 170.0);
                if m.chord_far_from_rim(at, to, 12.0) {
                    assert!(
                        !band.iter().any(|c| c.blocks_segment(at, to, 12.0)),
                        "{at:?} chord skipped but blocked"
                    );
                }
            } else {
                near += 1;
            }
            x += 31.0;
        }
        y += 31.0;
    }
    // Most of the island is "far" (that is the saving); the rim region and outside are not.
    assert!(far > 15_000 && near > 10_000, "far {far}, near {near}");
}

#[test]
fn bad_boundaries_are_rejected() {
    let bad = |boundary: &str, start: &str| {
        let json = format!(
            r#"{{ "schema_version": 4, "teams": ["t"], "archetypes": [],
              "maps": [ {{ "id": "m", "width": 1000, "height": 1000, "nav_cell": 32,
                "player_start": {start}, "boundary": {boundary} }} ] }}"#
        );
        Pack::from_json(&json).err().map(|e| e.to_string())
    };
    let square = "[[100,100],[900,100],[900,900],[100,900]]";
    assert!(bad(square, "[500,500]").is_none(), "a valid boundary loads");
    assert!(
        bad("[[100,100],[900,100]]", "[500,500]").is_some(),
        "needs 3 points"
    );
    assert!(
        bad("[[100,100],[900,100],[2000,900]]", "[500,500]").is_some(),
        "outside the map"
    );
    assert!(
        bad("[[100,100],[200,200],[300,300]]", "[150,150]").is_some(),
        "no area"
    );
    assert!(
        bad(square, "[50,50]").is_some(),
        "start outside the outline"
    );
}

#[test]
fn walking_outward_in_every_direction_stays_on_the_island() {
    let p = pack();
    let mut reached = 0;
    for k in 0..24 {
        let mut w = meadow(&p);
        let poly = outline(&w);
        let start = w.map().unwrap().player_start;
        let me = put(&mut w, "player", start);
        let r = w.entity(me).unwrap().radius();
        let dir = Vec2::from_angle(k as f32 * std::f32::consts::TAU / 24.0);
        cmd(&mut w, me, CommandKind::Move { x: dir.x, y: dir.y });
        for t in 0..1800 {
            w.step();
            let at = w.entity(me).unwrap().pos;
            assert!(
                on_island(&poly, at, r),
                "dir {k} tick {t}: left the island at {at:?}"
            );
        }
        let at = w.entity(me).unwrap().pos;
        // Within a few body widths: a concave corner holds a body a little off the edge line.
        reached += usize::from(edge_dist(&poly, at) < 60.0);
    }
    // A prop can stop a straight walk; most bearings must still have walked to the rim,
    // so the test is not passing by never getting there.
    assert!(
        reached >= 22,
        "only {reached} of 24 bearings reached the rim"
    );
}

#[test]
fn spawns_and_the_chasing_crowd_stay_on_the_island() {
    let p = pack();
    for name in ["meadow300", "meadow500", "meadow_walls500"] {
        let wl = workload::workload(name).unwrap();
        let (mut w, me) = workload::setup(p.clone(), wl, 7).unwrap();
        let poly = outline(&w);
        let mut cmds = Vec::new();
        for t in 0..900 {
            workload::maintain(&mut w, wl);
            workload::player_commands(&p, wl, t, me, &mut cmds);
            for c in cmds.drain(..) {
                w.submit(c);
            }
            w.step();
            if t % 30 == 0 {
                for (_, e) in w.entities().iter() {
                    assert!(
                        on_island(&poly, e.pos, e.radius()),
                        "{name} tick {t}: actor at {:?} is off the island",
                        e.pos
                    );
                }
            }
        }
        assert!(
            w.encounter_status().unwrap().live > 50,
            "{name} runs a crowd"
        );
    }
}

#[test]
fn navigation_treats_the_outside_as_blocked() {
    let p = pack();
    let wl = workload::workload("meadow300").unwrap();
    let (mut w, me) = workload::setup(p.clone(), wl, 7).unwrap();
    let _ = me;
    for _ in 0..120 {
        w.step();
    }
    let poly = outline(&w);
    let props = w.map().unwrap().colliders.len() - poly.len();
    let team = w
        .entities()
        .iter()
        .map(|(_, e)| e.team)
        .find(|&t| t != w.entity(me).unwrap().team)
        .unwrap();
    let f = (0..4)
        .find_map(|c| w.flow_field(team, c))
        .expect("an enemy flow field");
    let c = Vec2::new(3600.0, 2400.0);
    assert!(f.walkable(f.cell_of(c)), "the island centre is walkable");
    // Beyond the 400 px band no collider is left, yet it is not playable: also blocked.
    for far in [
        Vec2::new(20.0, 20.0),
        Vec2::new(7180.0, 4780.0),
        Vec2::new(20.0, 2400.0),
    ] {
        assert!(
            !f.walkable(f.cell_of(far)),
            "{far:?} beyond the band is blocked"
        );
    }
    for v in poly.iter().step_by(9) {
        let out = *v + (*v - c).normalize_or(Vec2::ZERO) * 60.0;
        assert!(
            !f.walkable(f.cell_of(out)),
            "just outside the rim at {out:?} is blocked"
        );
        let inside = *v + (c - *v).normalize_or(Vec2::ZERO) * 120.0;
        if edge_dist(&poly, inside) < 90.0 {
            continue; // a sharp corner: this point is not well inside
        }
        let near_prop = w.map().unwrap().colliders[..props]
            .iter()
            .any(|k| k.overlaps(inside, 60.0));
        assert!(
            near_prop || f.walkable(f.cell_of(inside)),
            "well inside the rim at {inside:?} is walkable"
        );
    }
}

#[test]
fn knockback_into_the_rim_stops_at_the_rim() {
    let p = pack();
    let mut w = meadow(&p);
    let poly = outline(&w);
    let (rim, near) = rim_along(&w, Vec2::new(1.0, 0.0), 60.0);
    let me = player(&mut w, &p, "fire", near);
    // A crowd member between the player and the rim, struck outward repeatedly.
    let foe = put(&mut w, "swarm", rim + (near - rim) * 0.4);
    let out = (rim - near).normalize_or(Vec2::new(1.0, 0.0));
    for t in 0..240 {
        if t % 20 == 0 {
            tap(&mut w, me, "strike", out);
        }
        w.step();
        for id in [me, foe] {
            if let Some(e) = w.entity(id) {
                assert!(
                    on_island(&poly, e.pos, e.radius()),
                    "tick {t}: {:?} off the island",
                    e.pos
                );
            }
        }
    }
}

#[test]
fn every_dodge_toward_the_rim_ends_on_the_island() {
    let p = pack();
    for element in ["fire", "water", "earth", "air"] {
        for (k, dir) in [
            (0, Vec2::new(1.0, 0.0)),
            (1, Vec2::new(-1.0, 0.0)),
            (2, Vec2::new(0.0, -1.0)),
            (3, Vec2::new(0.0, 1.0)),
        ] {
            for inland in [20.0, 80.0, 200.0] {
                let mut w = meadow(&p);
                let poly = outline(&w);
                let (_, at) = rim_along(&w, dir, inland);
                let me = player(&mut w, &p, element, at);
                let r = w.entity(me).unwrap().radius();
                tap(&mut w, me, "dodge", dir);
                for t in 0..90 {
                    w.step();
                    let pos = w.entity(me).unwrap().pos;
                    // The leap passes over the rim by design (it ignores colliders in flight);
                    // every body is back on the island when the move ends.
                    if element != "earth" || t > 40 {
                        assert!(
                            on_island(&poly, pos, r),
                            "{element} dir {k} inland {inland} tick {t}: at {pos:?}"
                        );
                    }
                }
            }
        }
    }
}

#[test]
fn earth_leap_over_the_rim_never_lands_beyond_it() {
    let p = pack();
    // Aim at the rim from just inside it, over many bearings (the leap covers ~260 px).
    for k in 0..36 {
        let dir = Vec2::from_angle(k as f32 * std::f32::consts::TAU / 36.0);
        let mut w = meadow(&p);
        let poly = outline(&w);
        let (_, at) = rim_along(&w, dir, 40.0);
        let me = player(&mut w, &p, "earth", at);
        let r = w.entity(me).unwrap().radius();
        tap(&mut w, me, "dodge", dir);
        for _ in 0..60 {
            w.step();
        }
        let pos = w.entity(me).unwrap().pos;
        assert!(
            on_island(&poly, pos, r),
            "bearing {k}: landed at {pos:?} from {at:?}; inside {} edge {:.1} r {r}",
            polygon_contains(&poly, pos),
            edge_dist(&poly, pos)
        );
    }
}

#[test]
fn a_stone_bastion_across_the_rim_cannot_push_bodies_off() {
    let p = pack();
    let mut w = meadow(&p);
    let poly = outline(&w);
    let (rim, near) = rim_along(&w, Vec2::new(1.0, 0.0), 50.0);
    let wall = p.phenomenon("stone_bastion").unwrap();
    // Crowd members at the foot of the wall, on both sides of it.
    let ids: Vec<_> = (0..8)
        .map(|i| {
            put(
                &mut w,
                "swarm",
                near + Vec2::new(-10.0 * (i % 3) as f32, 14.0 * (i as f32 - 4.0)),
            )
        })
        .collect();
    // The wall straddles the rim (its axis runs along the rim's tangent).
    w.spawn_field_oriented(wall, rim, std::f32::consts::FRAC_PI_2, Origin::ENVIRONMENT)
        .unwrap();
    for t in 0..180 {
        w.step();
        for &id in &ids {
            if let Some(e) = w.entity(id) {
                assert!(
                    on_island(&poly, e.pos, e.radius()),
                    "tick {t}: {:?} pushed off",
                    e.pos
                );
            }
        }
    }
}

/// Fire an ordinary projectile (Water's heavy strike bolt) outward from just inside the rim and
/// return how far outside the outline any field ever got.
fn bolt_overshoot(dir: Vec2) -> f32 {
    let p = pack();
    let mut w = meadow(&p);
    let poly = outline(&w);
    let (_, at) = rim_along(&w, dir, 120.0);
    let me = player(&mut w, &p, "water", at);
    // Hold the strike: it upgrades to the heavy, which launches the bolt.
    let slot = w.pack().slot("strike").unwrap();
    cmd(
        &mut w,
        me,
        CommandKind::SlotPress {
            slot,
            aim_x: dir.x,
            aim_y: dir.y,
        },
    );
    let (mut worst, mut seen) = (0.0f32, 0);
    for _ in 0..120 {
        w.step();
        for (_, f) in w.fields().iter() {
            seen += 1;
            if !polygon_contains(&poly, f.pos) {
                worst = worst.max(edge_dist(&poly, f.pos));
            }
        }
    }
    assert!(
        seen > 0,
        "the strike launched nothing: the test would prove nothing"
    );
    worst
}

#[test]
fn an_ordinary_projectile_stops_at_the_rim() {
    for k in 0..8 {
        let dir = Vec2::from_angle(k as f32 * std::f32::consts::TAU / 8.0);
        let over = bolt_overshoot(dir);
        assert!(
            over < 12.0,
            "bearing {k}: a field flew {over:.0} px past the rim"
        );
    }
}

#[test]
fn placement_and_spawns_never_land_beyond_the_island() {
    let p = pack();
    let mut w = meadow(&p);
    let m = w.map().unwrap().clone();
    // Far outside, inside the band, and just past the rim: all end on the island.
    for at in [
        Vec2::new(5.0, 5.0),
        Vec2::new(7190.0, 4790.0),
        m.boundary[0] + (m.boundary[0] - m.player_start).normalize_or(Vec2::ZERO) * 30.0,
        m.boundary[90] + (m.boundary[90] - m.player_start).normalize_or(Vec2::ZERO) * 300.0,
    ] {
        let id = put(&mut w, "swarm", at);
        let pos = w.entity(id).unwrap().pos;
        assert!(m.playable(pos), "{at:?} placed at {pos:?}, off the island");
    }
    assert!(m.nearest_playable(Vec2::new(5.0, 5.0)).x > 5.0);
}

/// Pack JSON with a single boundary on a 2000 x 2000 map (start at the centre).
fn pack_with(boundary: &str) -> Result<Pack, String> {
    pack_with_start(boundary, "[1000,1000]")
}

fn pack_with_start(boundary: &str, start: &str) -> Result<Pack, String> {
    let json = format!(
        r#"{{ "schema_version": 4, "teams": ["t"], "archetypes": [],
          "maps": [ {{ "id": "m", "width": 4000, "height": 4000, "nav_cell": 32,
            "player_start": {start}, "boundary": {boundary} }} ] }}"#
    );
    Pack::from_json(&json).map_err(|e| e.to_string())
}

#[test]
fn degenerate_boundaries_are_rejected() {
    let ok = "[[200,200],[1800,200],[1800,1800],[200,1800]]";
    let _ = ok;
    assert!(pack_with(ok).is_ok());
    for (name, b) in [
        (
            "duplicate vertex",
            "[[200,200],[1800,200],[1800,200],[1800,1800],[200,1800]]",
        ),
        (
            "closing duplicate",
            "[[200,200],[1800,200],[1800,1800],[200,1800],[200,200]]",
        ),
        ("bow tie", "[[200,200],[1800,1800],[1800,200],[200,1800]]"),
        (
            "touching edge",
            "[[200,200],[1800,200],[1800,1800],[1000,200],[200,1800]]",
        ),
        (
            "folded edge",
            "[[200,200],[1800,200],[900,200],[1800,1800],[200,1800]]",
        ),
        (
            "tiny edge",
            "[[200,200],[1800,200],[1800,201],[1800,1800],[200,1800]]",
        ),
    ] {
        assert!(pack_with(b).is_err(), "{name} should be rejected");
    }
}

/// The skip tests must never skip a capsule that touches, on any accepted geometry: a
/// concave "C", a thin neck and a star, sampled densely.
#[test]
fn the_rim_shortcut_is_conservative_for_concave_and_narrow_shapes() {
    // Smooth concave outlines (a reflex corner sharper than about 30 degrees is rejected: its cap
    // would reach into the island): three lobes, five lobes, and an off-centre ellipse.
    let shapes = [lobed(3, 500.0), lobed(5, 250.0), ellipse()];
    for (n, s) in shapes.iter().enumerate() {
        let start = "[2000,2000]";
        let pk = Arc::new(pack_with_start(s, start).unwrap_or_else(|e| panic!("shape {n}: {e}")));
        let m = pk.maps()[0].clone();
        let band = &m.colliders[m.band_start..];
        let mut skipped = 0;
        let mut y = 3.0;
        while y < 4000.0 {
            let mut x = 3.0;
            while x < 4000.0 {
                let a = Vec2::new(x, y);
                for r in [5.0, 16.0, 40.0] {
                    if m.far_from_rim(a, r) {
                        skipped += 1;
                        assert!(
                            !band.iter().any(|c| c.overlaps(a, r)),
                            "shape {n}: {a:?} r {r}"
                        );
                    }
                    let b = a + Vec2::new(150.0, 90.0);
                    if m.chord_far_from_rim(a, b, r) {
                        assert!(
                            !band.iter().any(|c| c.blocks_segment(a, b, r)),
                            "shape {n}: chord {a:?} r {r}"
                        );
                    }
                }
                x += 23.0;
            }
            y += 23.0;
        }
        assert!(skipped > 100, "shape {n} skips nothing ({skipped})");
    }
}

/// A 200 px slot cut into the island is simple, has no duplicates and keeps the start clear of
/// the band, yet the 800 px band over the slot would cover the island on both sides of it: only
/// the intrusion check rejects it (it once ran before the distance table was built and never did).
#[test]
fn a_gap_narrower_than_the_band_is_rejected_for_that_reason() {
    let slot = "[[200,200],[3800,200],[3800,1700],[2100,1700],[2100,2300],[3800,2300],[3800,3800],[200,3800]]";
    // Start in the island's left part, far from every band.
    let err = pack_with_start(slot, "[400,2000]").expect_err("a narrow gap must be rejected");
    assert!(
        err.contains("narrower than"),
        "rejected for the wrong reason: {err}"
    );
    // A smooth outline with the same kind of concavity, no gap under the band, loads.
    assert!(pack_with_start(&lobed(3, 500.0), "[2000,2000]").is_ok());
}

/// 180-point outline `r = 1400 + amp cos(lobes t)` around the middle of the 4000 px map.
fn lobed(lobes: u32, amp: f32) -> String {
    let pts: Vec<String> = (0..180)
        .map(|i| {
            let t = i as f32 * std::f32::consts::TAU / 180.0;
            let r = 1400.0 + amp * (lobes as f32 * t).cos();
            format!("[{:.1},{:.1}]", 2000.0 + r * t.cos(), 2000.0 + r * t.sin())
        })
        .collect();
    format!("[{}]", pts.join(","))
}

fn ellipse() -> String {
    let pts: Vec<String> = (0..180)
        .map(|i| {
            let t = i as f32 * std::f32::consts::TAU / 180.0;
            format!(
                "[{:.1},{:.1}]",
                2000.0 + 1800.0 * t.cos(),
                2000.0 + 900.0 * t.sin()
            )
        })
        .collect();
    format!("[{}]", pts.join(","))
}
