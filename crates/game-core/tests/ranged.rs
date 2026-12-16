//! M6.4e: the ranged basic attack and the Simple setting, on the shipped pack.
//! Spec: docs/superpowers/specs/2026-12-16-m6.4e-ranged-design.md.

use game_core::field::Origin;
use game_core::{Command, CommandKind, EntityId, Event, Pack, Vec2, World, WorldConfig};
use std::sync::Arc;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const ELEMENTS: [&str; 4] = ["fire", "water", "earth", "air"];
const AT: Vec2 = Vec2::new(600.0, 700.0);

/// An open field (no map, so no walls), `archetype` at `AT` facing east.
fn world_of(archetype: &str, element: &str) -> (World, EntityId) {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let cfg = WorldConfig {
        width: 2000.0,
        height: 1400.0,
        ..WorldConfig::default()
    };
    let mut w = World::new(cfg, pack.clone());
    let p = w.spawn_actor(pack.archetype(archetype).unwrap(), AT);
    w.set_loadout(p, &[pack.element(element).unwrap()]);
    (w, p)
}

fn world(element: &str) -> (World, EntityId) {
    world_of("player", element)
}

/// A dummy (radius 18, never moves) at `AT` + (x, y).
fn dummy(w: &mut World, x: f32, y: f32) -> EntityId {
    let a = w.pack().archetype("dummy").unwrap();
    w.spawn_actor(a, AT + Vec2::new(x, y))
}

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn press_at(w: &mut World, p: EntityId, slot: &str, aim: Vec2) {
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

fn press(w: &mut World, p: EntityId, slot: &str) {
    press_at(w, p, slot, Vec2::ZERO);
}

fn release(w: &mut World, p: EntityId, slot: &str) {
    let slot = w.pack().slot(slot).unwrap();
    cmd(w, p, CommandKind::SlotRelease { slot });
}

fn tap(w: &mut World, p: EntityId, slot: &str) {
    press(w, p, slot);
    release(w, p, slot);
}

fn steps(w: &mut World, n: u32) {
    for _ in 0..n {
        w.step();
    }
}

/// Step `n` ticks; the names of the actions `p` started.
fn starts(w: &mut World, p: EntityId, n: u32) -> Vec<String> {
    let mut events = Vec::new();
    w.drain_events(&mut events);
    steps(w, n);
    w.drain_events(&mut events);
    events
        .into_iter()
        .filter_map(|e| match e {
            Event::ActionStarted { actor, action, .. } if actor == p => {
                Some(w.pack().action_def(action).unwrap().name.clone())
            }
            _ => None,
        })
        .collect()
}

fn hp(w: &World, e: EntityId) -> i32 {
    w.entity(e).map_or(0, |e| e.health)
}

fn action(w: &World, p: EntityId) -> Option<String> {
    let id = w.entity(p)?.actions.as_ref()?.current.as_ref()?.action;
    Some(w.pack().action_def(id)?.name.clone())
}

/// Tap `slot` until three actions have started, then let everything land.
fn full_combo(w: &mut World, p: EntityId, slot: &str) -> Vec<String> {
    let mut names = Vec::new();
    for _ in 0..30 {
        if names.len() == 3 {
            break;
        }
        tap(w, p, slot);
        names.extend(starts(w, p, 8));
    }
    names.extend(starts(w, p, 150));
    names
}

// --- the ranged and heavy slots ---

#[test]
fn ranged_shot_hits_an_enemy_at_400() {
    for (element, damage) in ELEMENTS.into_iter().zip([8, 8, 10, 6]) {
        let (mut w, p) = world(element);
        let d = dummy(&mut w, 400.0, 0.0);
        let full = hp(&w, d);
        tap(&mut w, p, "ranged");
        steps(&mut w, 90);
        assert_eq!(full - hp(&w, d), damage, "{element}");
    }
}

#[test]
fn ranged_aims_at_480_and_not_past_it() {
    for (x, aimed) in [(470.0, true), (520.0, false)] {
        let (mut w, p) = world("fire");
        let d = dummy(&mut w, x, 0.0);
        let slot = w.pack().slot("ranged").unwrap();
        let target = w.preview_aim(p, slot).unwrap().target;
        assert_eq!(target, aimed.then_some(d), "at {x}");
    }
}

#[test]
fn third_hit_bursts_once_per_enemy() {
    // (element, shot, big shot, burst, small shots burst too)
    for (element, shot, big, burst, all_burst) in [
        ("fire", 8, 9, 8, false),
        ("water", 8, 7, 6, false),
        ("earth", 5, 8, 5, true),
        ("air", 6, 6, 6, false),
    ] {
        let (mut w, p) = world(element);
        let struck = dummy(&mut w, 300.0, 0.0);
        let beside = dummy(&mut w, 300.0, 45.0);
        let full = hp(&w, struck);
        full_combo(&mut w, p, "ranged");
        let small = if all_burst { burst } else { 0 };
        assert_eq!(
            full - hp(&w, struck),
            2 * (shot + small) + big + burst,
            "{element} struck"
        );
        assert_eq!(full - hp(&w, beside), 2 * small + burst, "{element} beside");
    }
}

#[test]
fn ranged_combo_runs_1_2_3() {
    for element in ELEMENTS {
        let (mut w, p) = world(element);
        dummy(&mut w, 400.0, 0.0);
        let want: Vec<String> = (1..=3).map(|i| format!("{element}_ranged_{i}")).collect();
        assert_eq!(full_combo(&mut w, p, "ranged"), want);
    }
}

#[test]
fn shots_leave_no_reaction() {
    let (mut w, p) = world("fire");
    let pool = w.pack().phenomenon("pool").unwrap();
    w.spawn_field(pool, AT + Vec2::new(200.0, 0.0), Origin::ENVIRONMENT);
    tap(&mut w, p, "ranged");
    steps(&mut w, 90);
    let left: Vec<_> = w.fields().iter().map(|(_, f)| f.def).collect();
    assert_eq!(left, [pool], "only the pool is left, unchanged");
}

#[test]
fn heavy_slot_starts_the_heavy_and_channels() {
    let (mut w, p) = world("fire");
    press(&mut w, p, "heavy");
    steps(&mut w, 60);
    assert_eq!(action(&w, p).as_deref(), Some("fire_strike_heavy"));
    release(&mut w, p, "heavy");
    steps(&mut w, 20);
    assert_eq!(action(&w, p), None);
}

#[test]
fn aim_range_is_validated() {
    let shot = r#"{ "id": "ranged_1","#;
    for bad in [
        r#""aim_range": 0,"#,
        r#""aim_range": 2000,"#,
        r#""aim": "point", "point_range": 100, "aim_range": 480,"#,
    ] {
        let json = SHIPPED.replacen(shot, &format!(r#"{{ "id": "bad", "windup": 1, "active": 1, "recovery": 1, {bad} "meter_cost": 0 }}, {shot}"#), 1);
        assert_ne!(json, SHIPPED, "the pack has ranged_1");
        let err = format!("{:?}", Pack::from_json(&json).unwrap_err());
        assert!(err.contains("aim_range"), "{bad}: {err}");
        assert!(!err.contains("unknown field"), "{err}");
    }
}
