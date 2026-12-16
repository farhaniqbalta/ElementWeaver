//! M6.1b shipped heavies and dodges (FH01, WH01, AH01, WD01, ED01, AD01; FD01 unchanged).
//! Spec: docs/superpowers/specs/2026-12-04-m61b-heavies-dodges-design.md.

use game_core::field::Origin;
use game_core::{Command, CommandKind, EntityId, Hit, Pack, Vec2, World};
use std::sync::Arc;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const EAST: Vec2 = Vec2::new(1.0, 0.0);

/// Shipped graybox world, player holding `element` at the map start. No Simple rule: these
/// test the moves themselves at any distance.
fn world(element: &str) -> (World, EntityId, Vec2) {
    let pack =
        Arc::new(Pack::from_json(&game_core::testing::without_simple_rule(SHIPPED)).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    w.set_loadout(p, &[pack.element(element).unwrap()]);
    (w, p, start)
}

fn put(w: &mut World, name: &str, at: Vec2) -> EntityId {
    let a = w.pack().archetype(name).unwrap();
    w.spawn_actor(a, at)
}

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn hold(w: &mut World, p: EntityId, slot: &str, aim: Vec2) {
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
}

fn release(w: &mut World, p: EntityId, slot: &str) {
    let slot = w.pack().slot(slot).unwrap();
    cmd(w, p, CommandKind::SlotRelease { slot });
}

fn tap(w: &mut World, p: EntityId, slot: &str, aim: Vec2) {
    hold(w, p, slot, aim);
    release(w, p, slot);
}

fn steps(w: &mut World, n: u32) {
    for _ in 0..n {
        w.step();
    }
}

fn hp(w: &World, e: EntityId) -> i32 {
    w.entity(e).map_or(0, |e| e.health)
}

fn action(w: &World, p: EntityId) -> Option<String> {
    let id = w.entity(p)?.actions.as_ref()?.current.as_ref()?.action;
    Some(w.pack().action_def(id)?.name.clone())
}

fn named(w: &World, name: &str) -> Vec<Vec2> {
    let def = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == def)
        .map(|(_, f)| f.pos)
        .collect()
}

#[test]
fn fire_heavy_burns_while_held_and_stops_on_release() {
    let (mut w, p, start) = world("fire");
    let d = put(&mut w, "dummy", start + Vec2::new(200.0, 0.0));
    let full = hp(&w, d);
    hold(&mut w, p, "strike", EAST);
    steps(&mut w, 120);
    assert_eq!(
        action(&w, p).as_deref(),
        Some("fire_strike_heavy"),
        "still breathing fire"
    );
    let burned = full - hp(&w, d);
    assert!(
        burned >= 6 * 5 && burned % 6 == 0,
        "repeated 6-damage hits: {burned}"
    );
    release(&mut w, p, "strike");
    steps(&mut w, 2);
    let after = hp(&w, d);
    steps(&mut w, 60);
    assert_eq!(hp(&w, d), after, "no burning after release");
    assert_eq!(action(&w, p), None);
}

#[test]
fn water_heavy_fires_bolts_with_no_wet_aftermath() {
    let (mut w, p, start) = world("water");
    let d = put(&mut w, "dummy", start + Vec2::new(250.0, 0.0));
    let full = hp(&w, d);
    hold(&mut w, p, "strike", EAST);
    let mut most = 0;
    for _ in 0..600 {
        w.step();
        most = most.max(named(&w, "water_bolt").len());
        let others = w.fields().iter().count() - named(&w, "water_bolt").len();
        assert_eq!(others, 0, "only bolts: no wet ground, pools or soak");
    }
    assert_eq!(action(&w, p).as_deref(), Some("water_strike_heavy"));
    assert!((1..=5).contains(&most), "live bolts bounded: {most}");
    assert!(
        full - hp(&w, d) >= 5 * 20,
        "the barrage landed: {}",
        full - hp(&w, d)
    );
}

#[test]
fn air_heavy_pushes_enemies_and_steam_but_not_spit_bolts() {
    let (mut w, p, start) = world("air");
    let enemy = put(&mut w, "rusher", start + Vec2::new(150.0, 40.0));
    let steam_def = w.pack().phenomenon("steam").unwrap();
    let bolt_def = w.pack().phenomenon("spit_bolt").unwrap();
    let steam_at = start + Vec2::new(180.0, -30.0);
    let bolt_at = start + Vec2::new(160.0, 0.0);
    w.spawn_field_oriented(steam_def, steam_at, 0.0, Origin::ENVIRONMENT)
        .unwrap();
    w.spawn_field_oriented(bolt_def, bolt_at, 0.0, Origin::ENVIRONMENT)
        .unwrap();
    hold(&mut w, p, "strike", EAST);
    steps(&mut w, 60); // windup 22 (was 8)
    assert_eq!(
        named(&w, "heaven_breath").len(),
        1,
        "the wind blows while held"
    );
    assert!(
        w.entity(enemy).unwrap().pos.x > start.x + 180.0,
        "enemy pushed away"
    );
    assert!(
        named(&w, "steam")[0].x > steam_at.x + 40.0,
        "steam carried downwind"
    );
    assert_eq!(
        named(&w, "spit_bolt")[0],
        bolt_at,
        "projectiles are not redirected"
    );
    release(&mut w, p, "strike");
    steps(&mut w, 2);
    assert!(
        named(&w, "heaven_breath").is_empty(),
        "the wind stops on release"
    );
}

#[test]
fn water_dodge_leaves_one_pool_at_the_destination() {
    let (mut w, p, start) = world("water");
    tap(&mut w, p, "dodge", EAST);
    w.step();
    assert_eq!(action(&w, p).as_deref(), Some("water_dodge"));
    steps(&mut w, 14);
    let pools = named(&w, "ski_pool");
    let at = w.entity(p).unwrap().pos;
    assert_eq!(pools.len(), 1);
    let off = (pools[0] - at).length();
    assert!(
        off < 4.0,
        "pool under the stop point (residual slide): {off}"
    );
    assert!(at.x - start.x > 60.0, "skied forward: {}", at.x - start.x);
    steps(&mut w, 30);
    tap(&mut w, p, "dodge", Vec2::new(-1.0, 0.0));
    steps(&mut w, 20);
    assert_eq!(named(&w, "ski_pool").len(), 1, "one pool per caster");
}

#[test]
fn earth_dodge_lands_with_a_radial_hit_and_crosses_a_wall() {
    let (mut w, p, start) = world("earth");
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let wall = start + Vec2::new(60.0, 0.0);
    w.spawn_field_oriented(def, wall, std::f32::consts::FRAC_PI_2, Origin::ENVIRONMENT)
        .unwrap();
    let d = put(&mut w, "dummy", start + Vec2::new(240.0, 0.0));
    let behind = put(&mut w, "rusher", start + Vec2::new(240.0, 50.0));
    let full = hp(&w, d);
    tap(&mut w, p, "dodge", EAST);
    steps(&mut w, 20);
    let x = w.entity(p).unwrap().pos.x;
    assert!(
        x >= wall.x + 40.0 + 14.0 - 0.5,
        "landed past the wall: {}",
        x - start.x
    );
    assert_eq!(full - hp(&w, d), 8, "landing impact");
    steps(&mut w, 2);
    let v = w.entity(behind).unwrap().pos - start - Vec2::new(240.0, 50.0);
    assert!(v.y > 0.0, "knocked radially away from the landing: {v:?}");
}

#[test]
fn air_dodge_rides_while_held_and_is_vulnerable_after_the_window() {
    let (mut w, p, start) = world("air");
    let foe = put(&mut w, "dummy", start + Vec2::new(-300.0, -300.0));
    let team = w.entity(foe).unwrap().team;
    let hit = |w: &mut World| {
        w.deal_damage(Hit {
            target: p,
            amount: 1,
            owner: foe,
            owner_team: Some(team),
            credited: foe,
            meter: true,
        })
    };
    cmd(&mut w, p, CommandKind::Move { x: 1.0, y: 0.0 });
    hold(&mut w, p, "dodge", EAST);
    steps(&mut w, 3);
    assert_eq!(action(&w, p).as_deref(), Some("air_dodge"));
    assert!(!hit(&mut w), "initial window");
    cmd(&mut w, p, CommandKind::Move { x: 0.0, y: 1.0 });
    for _ in 0..600 {
        w.step();
    }
    assert_eq!(
        action(&w, p).as_deref(),
        Some("air_dodge"),
        "rides while held"
    );
    assert!(
        hit(&mut w),
        "vulnerable after the window, however long the ride"
    );
    let e = w.entity(p).unwrap();
    assert!(
        e.pos.y > start.y + 100.0,
        "steered by movement: {:?}",
        e.pos - start
    );
    release(&mut w, p, "dodge");
    steps(&mut w, 30); // the 24-tick dismount
    assert_eq!(action(&w, p), None, "dismounted");
}

#[test]
fn air_dodge_dismounts_into_a_strike() {
    let (mut w, p, _) = world("air");
    hold(&mut w, p, "dodge", EAST);
    steps(&mut w, 12); // riding on the channel tick, where the dismount window opens
    tap(&mut w, p, "strike", EAST);
    w.step();
    assert_eq!(action(&w, p).as_deref(), Some("air_strike_1"));
}

#[test]
fn fire_dodge_is_unchanged() {
    let (mut w, p, _) = world("fire");
    tap(&mut w, p, "dodge", EAST);
    w.step();
    assert_eq!(action(&w, p).as_deref(), Some("dodge"));
}

#[test]
fn a_held_barrage_keeps_its_rate_while_the_caster_is_bitten() {
    // Review finding: hitstop on the caster must not fire a re-emission twice.
    let (mut w, p, start) = world("water");
    let full = hp(&w, p);
    hold(&mut w, p, "strike", EAST);
    put(&mut w, "swarm", start - Vec2::new(30.0, 0.0));
    let bolt = w.pack().phenomenon("water_bolt").unwrap();
    let (mut ev, mut last, mut gap, mut most) = (Vec::new(), None::<u64>, u64::MAX, 0);
    for _ in 0..900 {
        w.step();
        w.drain_events(&mut ev);
        for e in ev.drain(..) {
            if let game_core::Event::FieldSpawned { def, .. } = e {
                if def == bolt {
                    if let Some(l) = last {
                        gap = gap.min(w.tick() - l);
                    }
                    last = Some(w.tick());
                }
            }
        }
        most = most.max(named(&w, "water_bolt").len());
    }
    assert!(hp(&w, p) < full, "the caster was bitten");
    assert!(gap >= 6, "bolts at most every 6 ticks: {gap}");
    assert!(most <= 5, "live bolts bounded: {most}");
}

#[test]
fn a_held_repeat_strike_does_not_cut_the_air_dodge_short() {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5)
        .unwrap()
        .with_strike_hold(1);
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    w.set_loadout(p, &[pack.element("air").unwrap()]);
    hold(&mut w, p, "strike", EAST);
    steps(&mut w, 30);
    tap(&mut w, p, "dodge", EAST);
    let mut ride = 0;
    for _ in 0..12 {
        w.step();
        ride += usize::from(action(&w, p).as_deref() == Some("air_dodge"));
    }
    assert!(
        ride >= 9,
        "the dodge played through its window: {ride} ticks"
    );
}

// --- PR #18 P2.1: Earth dodge landings (crossed walls, arena edge, a wall rising mid-leap) ---

/// Stone Bastion line: centre, angle, half-length 130, half-width 40 (capsule ends).
fn wall_at(w: &mut World, c: Vec2, angle: f32) {
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    w.spawn_field_oriented(def, c, angle, Origin::ENVIRONMENT)
        .unwrap();
}

/// No standing wall overlaps the player's body.
fn clear_of_walls(w: &World, p: EntityId) -> Result<(), String> {
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let e = w.entity(p).unwrap();
    for (_, f) in w.fields().iter().filter(|(_, f)| f.def == def) {
        let axis = Vec2::from_angle(f.angle);
        let along = (e.pos - f.pos).dot(axis).clamp(-130.0, 130.0);
        let gap = (e.pos - (f.pos + axis * along)).length() - 40.0 - 14.0;
        if gap < -0.5 {
            return Err(format!(
                "{:?} overlaps wall at {:?} by {}",
                e.pos, f.pos, -gap
            ));
        }
    }
    Ok(())
}

fn in_arena(w: &World, p: EntityId) -> bool {
    let (m, e) = (w.map().unwrap(), w.entity(p).unwrap());
    (14.0 - 0.01..=m.width - 14.0 + 0.01).contains(&e.pos.x)
        && (14.0 - 0.01..=m.height - 14.0 + 0.01).contains(&e.pos.y)
}

#[test]
fn earth_dodge_into_crossed_walls_lands_clear() {
    let (mut w, p, start) = world("earth");
    // A cross centred on the diagonal landing point (240 px out): the start is 170 px
    // from both walls (clear of their 40 px half-width plus the body), the landing
    // point inside both.
    let dir = Vec2::new(1.0, 1.0).normalize_or(EAST);
    let at = start + dir * 240.0;
    wall_at(&mut w, at, 0.0);
    wall_at(&mut w, at, std::f32::consts::FRAC_PI_2);
    clear_of_walls(&w, p).unwrap();
    tap(&mut w, p, "dodge", dir);
    w.step();
    assert_eq!(action(&w, p).as_deref(), Some("earth_dodge"));
    steps(&mut w, 22);
    // Push-out takes the nearest clear side, which may be back toward the start.
    clear_of_walls(&w, p).unwrap();
    assert!(in_arena(&w, p));
}

#[test]
fn earth_dodge_into_the_arena_edge_stays_inside() {
    for dir in [
        EAST,
        Vec2::new(-1.0, 0.0),
        Vec2::new(0.0, 1.0),
        Vec2::new(0.0, -1.0),
    ] {
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
        let m = w.map().unwrap();
        let (cx, cy) = (m.width * 0.5, m.height * 0.5);
        let near = Vec2::new(cx + dir.x * (cx - 40.0), cy + dir.y * (cy - 40.0));
        let p = w.spawn_actor(pack.archetype("player").unwrap(), near);
        w.set_loadout(p, &[pack.element("earth").unwrap()]);
        tap(&mut w, p, "dodge", dir);
        for _ in 0..24 {
            w.step();
            assert!(in_arena(&w, p), "{dir:?}: {:?}", w.entity(p).unwrap().pos);
        }
    }
}

#[test]
fn a_wall_rising_on_the_landing_point_mid_leap_still_lands_clear() {
    for (rise_at, angle) in [
        (3, std::f32::consts::FRAC_PI_2),
        (7, std::f32::consts::FRAC_PI_2),
        (8, 0.0),
    ] {
        let (mut w, p, start) = world("earth");
        tap(&mut w, p, "dodge", EAST);
        steps(&mut w, rise_at);
        wall_at(&mut w, start + Vec2::new(90.0, 0.0), angle);
        steps(&mut w, 14 - rise_at);
        clear_of_walls(&w, p)
            .map_err(|e| format!("rise at {rise_at}: {e}"))
            .unwrap();
        assert!(in_arena(&w, p));
    }
}

// --- EH01 Monument Drive ---

/// Hold Strike long enough for the hold upgrade, then let go.
/// M6.4a: the heavy's windup follows its animation (32 ticks, was 12), so the tests that counted ticks
/// from the old windup start 20 ticks later.
const EARTH_HEAVY_SHIFT: u32 = 20;

fn cast_monument(w: &mut World, p: EntityId, aim: Vec2) {
    hold(w, p, "strike", aim);
    steps(w, 20);
    release(w, p, "strike");
    steps(w, EARTH_HEAVY_SHIFT);
}

fn walls_of(w: &World, name: &str) -> Vec<game_core::field::Field> {
    let def = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == def)
        .map(|(_, f)| f.clone())
        .collect()
}

#[test]
fn earth_heavy_drives_a_monument_and_leaves_a_wall() {
    let (mut w, p, start) = world("earth");
    // Past the Earth light strike's reach (it rolls out to 220 px before the upgrade).
    let ds: Vec<_> = [(300.0, 0.0), (340.0, 90.0)]
        .iter()
        .map(|&(x, y)| put(&mut w, "dummy", start + Vec2::new(x, y)))
        .collect();
    let full = hp(&w, ds[0]);
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 10); // the heavy's 12-tick windup ends after the hold upgrade
    assert_eq!(
        walls_of(&w, "monument").len(),
        1,
        "the monument is travelling"
    );
    steps(&mut w, 110);
    for &d in &ds {
        assert_eq!(full - hp(&w, d), 30, "hit once");
    }
    assert!(walls_of(&w, "monument").is_empty());
    let walls = walls_of(&w, "monument_wall");
    assert_eq!(walls.len(), 1, "it settled into a wall");
    let ahead = walls[0].pos.x - start.x;
    assert!(
        (380.0..=500.0).contains(&ahead),
        "about 400 px out: {ahead}"
    );
    assert_eq!(walls[0].owner, p);
}

#[test]
fn earth_heavy_throws_rushers_aside() {
    let (mut w, p, start) = world("earth");
    let at = |dy: f32| start + Vec2::new(300.0, dy); // past the light strike's reach
    let (mid, top, bottom) = (
        put(&mut w, "rusher", at(0.0)),
        put(&mut w, "rusher", at(-100.0)),
        put(&mut w, "rusher", at(100.0)),
    );
    cast_monument(&mut w, p, EAST);
    // Furthest sideways displacement over the impact (their AI then walks them back).
    let (mut up, mut down, mut mid_side) = (0.0f32, 0.0f32, 0.0f32);
    for _ in 0..30 {
        w.step();
        let y = |e: EntityId| w.entity(e).unwrap().pos.y - start.y;
        up = up.min(y(top) + 100.0);
        down = down.max(y(bottom) - 100.0);
        mid_side = mid_side.max(y(mid).abs());
    }
    assert!(up < -10.0, "top thrown up: {up}");
    assert!(down > 10.0, "bottom thrown down: {down}");
    assert!(
        mid_side < down.min(-up),
        "middle mostly forward: {mid_side}"
    );
}

#[test]
fn earth_heavy_stops_in_front_of_stone_bastion() {
    let (mut w, p, start) = world("earth");
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let bastion = start + Vec2::new(300.0, 0.0);
    w.spawn_field_oriented(
        def,
        bastion,
        std::f32::consts::FRAC_PI_2,
        Origin::ENVIRONMENT,
    )
    .unwrap();
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 120);
    let walls = walls_of(&w, "monument_wall");
    assert_eq!(walls.len(), 1);
    assert!(
        walls[0].pos.x <= bastion.x - 75.0 + 0.01,
        "in front: {}",
        walls[0].pos.x - start.x
    );
}

#[test]
fn a_second_monument_replaces_the_first_wall() {
    let (mut w, p, _) = world("earth");
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 100);
    cast_monument(&mut w, p, Vec2::new(0.0, 1.0));
    steps(&mut w, 100);
    let walls = walls_of(&w, "monument_wall");
    assert_eq!(walls.len(), 1, "one wall per caster");
    // East cast: a vertical wall; south cast: a horizontal one.
    assert!(
        walls[0].angle.cos().abs() > 0.999,
        "the newer (southward-cast) wall stands"
    );
}

/// Whether a field's capsule overlaps any map collider (sampled along its core).
fn overlaps_map(w: &World, f: &game_core::field::Field) -> bool {
    let axis = Vec2::from_angle(f.angle);
    (0..=18).any(|i| {
        let p = f.pos + axis * (-90.0 + 10.0 * i as f32);
        w.map()
            .unwrap()
            .colliders
            .iter()
            .any(|c| c.push_out(p, 35.0).is_some())
    })
}

fn monument_at(at: Vec2, aim: Vec2) -> (World, EntityId) {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let p = w.spawn_actor(pack.archetype("player").unwrap(), at);
    w.set_loadout(p, &[pack.element("earth").unwrap()]);
    cast_monument(&mut w, p, aim);
    (w, p)
}

#[test]
fn a_point_blank_monument_places_nothing() {
    // graybox bar: x 300..900, y 500..560; the player just below it, casting north.
    let (mut w, _) = monument_at(Vec2::new(600.0, 576.0), Vec2::new(0.0, -1.0));
    for _ in 0..120 {
        w.step();
        assert!(walls_of(&w, "monument").is_empty() && walls_of(&w, "monument_wall").is_empty());
    }
}

#[test]
fn a_monument_cast_too_close_along_a_corridor_wall_places_nothing() {
    // 90 px below the bar, casting east: the monument's ends would reach into it.
    let (mut w, _) = monument_at(Vec2::new(450.0, 650.0), EAST);
    for _ in 0..120 {
        w.step();
        assert!(walls_of(&w, "monument").is_empty() && walls_of(&w, "monument_wall").is_empty());
    }
}

#[test]
fn a_monument_fits_a_corridor_140_px_from_its_wall() {
    let (mut w, _) = monument_at(Vec2::new(450.0, 700.0), EAST);
    steps(&mut w, 120);
    let walls = walls_of(&w, "monument_wall");
    assert_eq!(walls.len(), 1);
    assert!(
        walls[0].pos.x - 450.0 > 350.0,
        "travelled: {:?}",
        walls[0].pos
    );
    assert!(!overlaps_map(&w, &walls[0]));
}

#[test]
fn a_second_monument_travels_its_full_distance() {
    let (mut w, p, _) = world("earth");
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 100);
    let first = walls_of(&w, "monument_wall")[0].pos;
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 10);
    assert!(
        walls_of(&w, "monument_wall").is_empty(),
        "the old wall ends at launch"
    );
    steps(&mut w, 100);
    let walls = walls_of(&w, "monument_wall");
    assert_eq!(walls.len(), 1);
    assert!(
        (walls[0].pos.x - first.x).abs() < 20.0,
        "{:?} vs {:?}",
        walls[0].pos,
        first
    );
}

// --- PR #20 hardening: launch atomicity and saturation ---

/// Fills the store to its absolute limit with long-lived environment sources, far away.
fn fill_with_sources(w: &mut World) {
    let torrent = w.pack().phenomenon("torrent").unwrap();
    let far = Vec2::new(150.0, 1450.0);
    while w
        .spawn_field_oriented(torrent, far, 0.0, Origin::ENVIRONMENT)
        .is_some()
    {}
}

#[test]
fn a_refused_monument_launch_keeps_the_previous_wall() {
    let (mut w, p, _) = world("earth");
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 100);
    let wall = walls_of(&w, "monument_wall")[0].serial;
    // Sources fill the reserved slots too: no non-source field can be placed.
    fill_with_sources(&mut w);
    let refused = w.refused_fields();
    cast_monument(&mut w, p, Vec2::new(0.0, 1.0));
    steps(&mut w, 12);
    assert!(w.refused_fields() > refused, "the launch was refused");
    assert!(walls_of(&w, "monument").is_empty());
    let walls: Vec<_> = walls_of(&w, "monument_wall")
        .iter()
        .map(|f| f.serial)
        .collect();
    assert_eq!(walls, vec![wall], "the previous wall still stands");
}

#[test]
fn a_full_non_source_store_still_launches_by_replacing_the_wall() {
    let (mut w, p, _) = world("earth");
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 100);
    let wall = walls_of(&w, "monument_wall")[0].serial;
    // Fill exactly to the non-source cap: only the old wall's own slot can make room.
    let steam = w.pack().phenomenon("steam").unwrap();
    while w.fields().len() < w.field_cap(false) {
        w.spawn_field_oriented(steam, Vec2::new(150.0, 1450.0), 0.0, Origin::ENVIRONMENT);
    }
    cast_monument(&mut w, p, Vec2::new(0.0, 1.0));
    steps(&mut w, 12);
    assert_eq!(walls_of(&w, "monument").len(), 1, "launched");
    assert!(walls_of(&w, "monument_wall")
        .iter()
        .all(|f| f.serial != wall));
}

#[test]
fn a_monument_settling_into_a_source_saturated_store_leaves_no_wall() {
    // Reserved slots belong to sources: a wall is never placed in them.
    let (mut w, p, _) = world("earth");
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 14);
    assert_eq!(walls_of(&w, "monument").len(), 1);
    fill_with_sources(&mut w);
    steps(&mut w, 110);
    assert!(walls_of(&w, "monument").is_empty(), "the stone ended");
    assert!(walls_of(&w, "monument_wall").is_empty());
}

#[test]
fn a_point_blank_recast_beside_your_own_wall_launches() {
    // East edge of graybox (2400 wide): the first stone stops at once against the edge.
    let (mut w, p) = monument_at(Vec2::new(2300.0, 300.0), EAST);
    steps(&mut w, 80);
    let first = walls_of(&w, "monument_wall");
    assert_eq!(first.len(), 1);
    // The player's own capsule-sized spot overlaps that wall: only launching ends it.
    cast_monument(&mut w, p, EAST);
    steps(&mut w, 80);
    let walls = walls_of(&w, "monument_wall");
    assert_eq!(walls.len(), 1);
    assert_ne!(
        walls[0].serial, first[0].serial,
        "a new wall replaced the old one"
    );
}

/// M6.1d: attack 3's ground effect arrives where and when its wave ends.
#[test]
fn attack_3_leaves_its_ground_when_the_wave_ends() {
    for (element, wave, ground) in [
        ("fire", "fire_wave", "heat_patch"),
        ("water", "tide_crest", "wake"),
    ] {
        let (mut w, p, _) = world(element);
        let mut last = None;
        for t in 0..600 {
            // tap until the finisher starts: each press lands inside the previous link's window
            if t % 4 == 0 && !action(&w, p).is_some_and(|a| a.ends_with("_3")) {
                tap(&mut w, p, "strike", EAST);
            }
            w.step();
            let waves = named(&w, wave);
            if let Some(&at) = waves.first() {
                last = Some(at);
                assert!(named(&w, ground).is_empty(), "{ground} before {wave} ended");
            } else if last.is_some() {
                break;
            }
        }
        let last = last.unwrap_or_else(|| panic!("{element} attack 3 never cast {wave}"));
        let got = named(&w, ground);
        assert_eq!(got.len(), 1, "one {ground} when {wave} ends");
        assert!(
            (got[0] - last).length() < 12.0,
            "{ground} {:?} where {wave} ended {:?}",
            got[0],
            last
        );
    }
}

#[test]
fn consumed_wave_leaves_nothing() {
    let (mut w, _, start) = world("fire");
    let def = w.pack().phenomenon("fire_wave").unwrap();
    let id = w
        .spawn_field_oriented(def, start, 0.0, Origin::ENVIRONMENT)
        .unwrap();
    assert!(w.end_field(id, true));
    w.step();
    assert!(named(&w, "heat_patch").is_empty());
}

/// M6.1d: the Water dodge is a held, steerable glide; its one pool drops where it ends.
#[test]
fn water_dodge_glides_while_held() {
    let (mut w, p, start) = world("water");
    hold(&mut w, p, "dodge", EAST);
    steps(&mut w, 40);
    assert_eq!(
        action(&w, p).as_deref(),
        Some("water_dodge"),
        "still gliding"
    );
    let at = w.entity(p).unwrap().pos;
    assert!(at.x - start.x > 200.0, "glided on: {}", at.x - start.x);
    assert!(named(&w, "ski_pool").is_empty(), "no pool while gliding");
    release(&mut w, p, "dodge");
    steps(&mut w, 3);
    let pools = named(&w, "ski_pool");
    assert_eq!(pools.len(), 1);
    let end = w.entity(p).unwrap().pos;
    assert!(
        (pools[0] - end).length() < 24.0,
        "pool where the glide ended"
    );
}

/// M6.1d: a real jump, about twice the old distance, untouchable until it lands.
#[test]
fn earth_dodge_jumps_far() {
    let (mut w, p, start) = world("earth");
    tap(&mut w, p, "dodge", EAST);
    steps(&mut w, 19);
    let landed = w.entity(p).unwrap().pos.x - start.x;
    steps(&mut w, 40);
    let d = w.entity(p).unwrap().pos.x - start.x;
    assert!((230.0..=265.0).contains(&d), "jump distance {d}");
    assert!(d - landed < 20.0, "lands, not skids: {}", d - landed);
    let a = w.pack().action("earth_dodge").unwrap();
    let a = w.pack().action_def(a).unwrap();
    assert_eq!(
        a.invulnerable,
        Some((0, a.windup + 1)),
        "covers the landing"
    );
}

/// A wall close to the arena edge leaves no room behind it: a leap landing there must
/// come out on the arena side, not be pushed outward and clamped back inside.
#[test]
fn earth_dodge_never_lands_stuck_between_a_wall_and_the_edge() {
    for from in (120..360).step_by(5) {
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
        let h = w.map().unwrap().height;
        let p = w.spawn_actor(
            pack.archetype("player").unwrap(),
            Vec2::new(1900.0, h - from as f32),
        );
        w.set_loadout(p, &[pack.element("earth").unwrap()]);
        wall_at(&mut w, Vec2::new(1900.0, h - 50.0), 0.0);
        w.step();
        tap(&mut w, p, "dodge", Vec2::new(0.0, 1.0));
        steps(&mut w, 40);
        clear_of_walls(&w, p).unwrap_or_else(|e| panic!("from {from}: {e:?}"));
        assert!(in_arena(&w, p), "from {from}");
    }
}

/// Walls keep blocking a body that walks along the arena edge into a wall's end, or into
/// the narrowing wedge a tilted wall makes with the edge.
#[test]
fn walls_beside_the_arena_edge_still_block_walking() {
    for angle in [0.0f32, 0.35] {
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
        let p = w.spawn_actor(pack.archetype("player").unwrap(), Vec2::new(16.0, 640.0));
        wall_at(&mut w, Vec2::new(165.0, 800.0), angle);
        for _ in 0..140 {
            cmd(&mut w, p, CommandKind::Move { x: 0.0, y: 1.0 });
            w.step();
        }
        let y = w.entity(p).unwrap().pos.y;
        assert!(y < 800.0, "angle {angle}: walked through the wall to y {y}");
    }
}

/// Whatever walls meet around the landing point, a leap ends outside all of them.
#[test]
fn earth_dodge_lands_clear_among_several_walls() {
    let (_, _, start) = world("earth");
    let aim = Vec2::new(-0.908, -0.419);
    let (mut w, p, _) = world("earth");
    wall_at(&mut w, Vec2::new(1037.9, 804.5), 1.339);
    wall_at(&mut w, Vec2::new(919.1, 968.0), 2.307);
    wall_at(&mut w, Vec2::new(1067.8, 982.4), 0.078);
    w.step();
    tap(&mut w, p, "dodge", aim);
    steps(&mut w, 40);
    clear_of_walls(&w, p).unwrap_or_else(|e| panic!("from {start:?}: {e:?}"));
    assert!(in_arena(&w, p));
}

/// An action with no active phase still fires its outputs.
#[test]
fn outputs_of_an_action_without_an_active_phase_fire() {
    let mut json: serde_json::Value = serde_json::from_str(SHIPPED).unwrap();
    let dodge = json["actions"]
        .as_array_mut()
        .unwrap()
        .iter_mut()
        .find(|a| a["id"] == "dodge")
        .unwrap();
    assert_eq!(dodge["active"], 0);
    dodge["outputs"] = serde_json::json!([{ "spawn": "heat_patch", "at": "actor" }]);
    let pack = Arc::new(Pack::from_json(&json.to_string()).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    w.set_loadout(p, &[pack.element("fire").unwrap()]);
    tap(&mut w, p, "dodge", EAST);
    steps(&mut w, 4);
    assert_eq!(named(&w, "heat_patch").len(), 1);
}

/// A wall whose rounded end nearly touches the arena edge (graybox top, y = 0): a body walking
/// along the edge into the gap must stop outside the wall every tick. The edge clamp used to
/// put it back into the wall's cap after the push-out, so it sank in.
#[test]
fn a_body_at_the_arena_edge_never_sinks_into_a_wall_cap() {
    let (mut w, p, _) = world("earth");
    let def = w.pack().phenomenon("monument_wall").unwrap();
    // Vertical wall (angle pi/2), half-length 90, cap radius 35: its top cap reaches y = 128 - 125 = 3.
    let at = Vec2::new(1200.0, 128.0);
    w.spawn_field_oriented(def, at, std::f32::consts::FRAC_PI_2, Origin::ENVIRONMENT)
        .unwrap();
    let (a, b) = (at - Vec2::new(0.0, 90.0), at + Vec2::new(0.0, 90.0));
    let depth = |w: &World, e: EntityId| {
        let e = w.entity(e).unwrap();
        let t = ((e.pos - a).dot(b - a) / (b - a).length_squared()).clamp(0.0, 1.0);
        35.0 + e.radius() - (e.pos - (a + (b - a) * t)).length()
    };
    // The player walks west along the edge into the gap while a crowd chasing it shoves from behind.
    w.despawn(p);
    let p = put(&mut w, "player", Vec2::new(1262.0, 14.0));
    for i in 0..40 {
        put(
            &mut w,
            "swarm",
            Vec2::new(1300.0 + 22.0 * (i % 8) as f32, 14.0 + 22.0 * (i / 8) as f32),
        );
    }
    let mut worst = 0.0f32;
    for _ in 0..170 {
        // (the wall lasts 180 ticks)
        cmd(&mut w, p, CommandKind::Move { x: -1.0, y: -0.2 });
        w.step();
        worst = worst.max(depth(&w, p));
    }
    assert!(worst < 0.5, "the body sank {worst:.1} px into the wall");
}
