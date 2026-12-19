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

// --- Simple on: Strike picks by distance ---

/// Reach of each element's first strike, from the pack.
fn reach(w: &World, element: &str) -> f32 {
    let a = w.pack().action(&format!("{element}_strike_1")).unwrap();
    w.pack().action_def(a).unwrap().hitbox.unwrap().reach()
}

/// A dummy dead ahead whose near edge is `gap` away from the player's centre.
fn dummy_at_gap(w: &mut World, gap: f32) -> EntityId {
    dummy(w, gap + 18.0, 0.0)
}

fn kill(w: &mut World, by: EntityId, target: EntityId) {
    cmd(
        w,
        by,
        CommandKind::Damage {
            target,
            amount: 9999,
        },
    );
}

/// What one tap on Strike starts within a few ticks.
fn strike_starts(w: &mut World, p: EntityId) -> Vec<String> {
    tap(w, p, "strike");
    starts(w, p, 12)
}

#[test]
fn simple_picks_by_melee_reach() {
    for element in ELEMENTS {
        for (past, want) in [(-5.0, "strike"), (5.0, "ranged")] {
            let (mut w, p) = world(element);
            let r = reach(&w, element);
            dummy_at_gap(&mut w, r + past);
            assert_eq!(strike_starts(&mut w, p), [format!("{element}_{want}_1")]);
        }
    }
}

#[test]
fn simple_swings_when_nobody_is_there() {
    let (mut w, p) = world("fire");
    assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
    let (mut w, p) = world("fire");
    dummy(&mut w, 520.0, 0.0);
    assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
    let (mut w, p) = world("fire");
    dummy(&mut w, -400.0, 0.0);
    assert_eq!(
        strike_starts(&mut w, p),
        ["fire_ranged_1"],
        "behind: M6.5 taps aim all round, so it turns and shoots"
    );
}

#[test]
fn near_enemy_wins_over_far() {
    let (mut w, p) = world("fire");
    dummy(&mut w, 400.0, 0.0);
    dummy(&mut w, 100.0, 20.0);
    assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
}

#[test]
fn drag_decides_the_direction() {
    let (mut w, p) = world("fire");
    dummy(&mut w, 60.0, 0.0);
    let side = dummy(&mut w, 0.0, 400.0);
    let full = hp(&w, side);
    press_at(&mut w, p, "strike", Vec2::new(0.0, 1.0));
    release(&mut w, p, "strike");
    assert_eq!(starts(&mut w, p, 12), ["fire_ranged_1"]);
    steps(&mut w, 60);
    assert_eq!(full - hp(&w, side), 8, "the shot follows the drag");
}

/// The touch pad presses on touch-down with no aim; the drag follows as `SlotAim`.
#[test]
fn late_drag_chooses_again() {
    let south = Vec2::new(0.0, 1.0);
    let drag = |w: &mut World, p: EntityId, after: u32| {
        press(w, p, "strike");
        let mut names = starts(w, p, after);
        let slot = w.pack().slot("strike").unwrap();
        cmd(
            w,
            p,
            CommandKind::SlotAim {
                slot,
                aim_x: south.x,
                aim_y: south.y,
            },
        );
        release(w, p, "strike");
        names.extend(starts(w, p, 12));
        names
    };
    for element in ELEMENTS {
        // Near one ahead, far one at the side: the swing becomes a shot.
        let (mut w, p) = world(element);
        dummy(&mut w, 60.0, 0.0);
        let side = dummy(&mut w, 0.0, 400.0);
        let full = hp(&w, side);
        let (swing, shot) = (format!("{element}_strike_1"), format!("{element}_ranged_1"));
        assert_eq!(drag(&mut w, p, 2), [swing.clone(), shot.clone()]);
        steps(&mut w, 60);
        assert!(hp(&w, side) < full, "{element}: the shot follows the drag");
        // Far one ahead, near one at the side: M6.5 taps aim all round, so the tap already swings at the near one.
        let (mut w, p) = world(element);
        dummy(&mut w, 400.0, 0.0);
        dummy(&mut w, 0.0, 60.0);
        assert_eq!(drag(&mut w, p, 2), std::slice::from_ref(&swing));
        // Same choice: the swing turns and goes on, as before.
        let (mut w, p) = world(element);
        dummy(&mut w, 60.0, 0.0);
        dummy(&mut w, 0.0, 60.0);
        assert_eq!(drag(&mut w, p, 2), [swing]);
    }
}

/// A surrounded player's shot must not start beyond the enemy it aims at.
#[test]
fn shots_hit_an_enemy_in_contact() {
    for element in ELEMENTS {
        for n in 1..=3 {
            let (mut w, p) = world(element);
            set_simple(&mut w, p, false);
            press_at(&mut w, p, "ranged", Vec2::new(1.0, 0.0));
            let name = format!("{element}_ranged_{n}");
            for _ in 0..120 {
                if action(&w, p).as_deref() == Some(&name) {
                    break;
                }
                w.step();
            }
            assert_eq!(action(&w, p).as_deref(), Some(&*name));
            release(&mut w, p, "ranged");
            let small = w.pack().archetype("swarm").unwrap();
            let at = w.entity(p).unwrap().pos + Vec2::new(24.0, 0.0);
            let e = w.spawn_actor(small, at);
            let full = hp(&w, e);
            steps(&mut w, 20);
            assert!(hp(&w, e) < full, "{name}");
        }
    }
}

/// Every move that cancels into Strike cancels into the two buttons split from it.
#[test]
fn strike_cancels_include_ranged_and_heavy() {
    let (w, _) = world("fire");
    let slot = |n: &str| w.pack().slot(n).unwrap();
    for a in w.pack().actions() {
        for t in 0..a.total() {
            if a.can_cancel_into(t, slot("strike")) {
                for s in ["ranged", "heavy"] {
                    assert!(
                        a.can_cancel_into(t, slot(s)),
                        "{} tick {t} into {s}",
                        a.name
                    );
                }
            }
        }
    }
}

#[test]
fn melee_combo_survives_knockback() {
    for (past, want) in [(40.0, "fire_strike_2"), (80.0, "fire_ranged_1")] {
        let (mut w, p) = world("fire");
        let near = dummy(&mut w, 60.0, 0.0);
        let r = reach(&w, "fire");
        dummy_at_gap(&mut w, r + past);
        assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
        kill(&mut w, p, near);
        assert_eq!(strike_starts(&mut w, p), [want], "gap reach + {past}");
    }
}

#[test]
fn ranged_to_melee_restarts() {
    let (mut w, p) = world("fire");
    dummy(&mut w, 400.0, 0.0);
    assert_eq!(strike_starts(&mut w, p), ["fire_ranged_1"]);
    dummy(&mut w, 60.0, 0.0);
    assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
}

#[test]
fn strike_runs_the_whole_ranged_combo() {
    for element in ELEMENTS {
        let (mut w, p) = world(element);
        dummy(&mut w, 400.0, 0.0);
        let want: Vec<String> = (1..=3).map(|i| format!("{element}_ranged_{i}")).collect();
        assert_eq!(full_combo(&mut w, p, "strike"), want);
    }
}

#[test]
fn hold_at_range_becomes_the_heavy() {
    let (mut w, p) = world("fire");
    dummy(&mut w, 400.0, 0.0);
    let shot = w.pack().phenomenon("fire_shot").unwrap();
    press(&mut w, p, "strike");
    assert_eq!(starts(&mut w, p, 12), ["fire_ranged_1"]);
    let shots = w.fields().iter().filter(|(_, f)| f.def == shot).count();
    assert_eq!(shots, 1, "the shot left first");
    assert_eq!(starts(&mut w, p, 2), ["fire_strike_heavy"]);
    steps(&mut w, 60);
    assert_eq!(action(&w, p).as_deref(), Some("fire_strike_heavy"));
}

#[test]
fn preview_matches_the_start() {
    let (mut w, p) = world("fire");
    let d = dummy(&mut w, 400.0, 0.0);
    let slot = w.pack().slot("strike").unwrap();
    assert_eq!(w.preview_aim(p, slot).unwrap().target, Some(d));
}

#[test]
fn no_rule_no_change() {
    let (mut w, p) = world_of("bench_mage", "fire");
    dummy(&mut w, 400.0, 0.0);
    assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
}

#[test]
fn simple_rule_is_validated() {
    let good = r#""simple": { "slot": "strike", "far": "ranged", "margin": 60 }"#;
    assert!(SHIPPED.contains(good));
    for bad in [
        r#""simple": { "slot": "strike", "far": "nope", "margin": 60 }"#,
        r#""simple": { "slot": "strike", "far": "strike", "margin": 60 }"#,
        r#""simple": { "slot": "strike", "far": "ranged", "margin": -1 }"#,
    ] {
        let err = Pack::from_json(&SHIPPED.replace(good, bad)).unwrap_err();
        assert!(format!("{err:?}").contains("simple"), "{bad}: {err:?}");
    }
    let unmapped = SHIPPED.replace(r#""ranged": "ranged_1", "#, "");
    let err = Pack::from_json(&unmapped).unwrap_err();
    assert!(format!("{err:?}").contains("simple"), "{err:?}");
}

// --- Simple off: Strike, Ranged and Heavy are separate ---

fn set_simple(w: &mut World, p: EntityId, on: bool) {
    cmd(w, p, CommandKind::SetSimpleAttack { on });
}

/// A world with Simple off and a dummy at 400 px.
fn split_world(element: &str) -> (World, EntityId) {
    let (mut w, p) = world(element);
    dummy(&mut w, 400.0, 0.0);
    set_simple(&mut w, p, false);
    w.step();
    (w, p)
}

#[test]
fn split_strike_stays_melee() {
    for element in ELEMENTS {
        let (mut w, p) = split_world(element);
        assert_eq!(strike_starts(&mut w, p), [format!("{element}_strike_1")]);
    }
}

#[test]
fn split_hold_repeats_and_never_upgrades() {
    for (slot, kind) in [("strike", "strike"), ("ranged", "ranged")] {
        let (mut w, p) = split_world("fire");
        press(&mut w, p, slot);
        let names = starts(&mut w, p, 120);
        let want: Vec<String> = (1..=3).map(|i| format!("fire_{kind}_{i}")).collect();
        assert_eq!(names[..3], want, "{names:?}");
        assert!(
            names.len() > 3 && !names.iter().any(|n| n.contains("heavy")),
            "{names:?}"
        );
        release(&mut w, p, slot);
        assert_eq!(starts(&mut w, p, 60).len(), 0, "released");
    }
}

#[test]
fn split_both_held_last_press_wins() {
    let (mut w, p) = split_world("fire");
    let aim = |w: &World| {
        let st = w.entity(p).unwrap().actions.as_ref().unwrap();
        st.current.as_ref().unwrap().aim
    };
    let south = Vec2::new(0.0, 1.0);
    press(&mut w, p, "strike");
    steps(&mut w, 20);
    press_at(&mut w, p, "ranged", south);
    steps(&mut w, 60);
    let names = starts(&mut w, p, 60);
    assert!(
        !names.is_empty() && names.iter().all(|n| n.contains("ranged")),
        "{names:?}"
    );
    assert!(aim(&w).dot(south) > 0.99, "its own aim");
    // A drag on the other finger must not steer it.
    let strike = w.pack().slot("strike").unwrap();
    cmd(
        &mut w,
        p,
        CommandKind::SlotAim {
            slot: strike,
            aim_x: -1.0,
            aim_y: 0.0,
        },
    );
    steps(&mut w, 60);
    assert!(aim(&w).dot(south) > 0.99, "still its own aim");
    release(&mut w, p, "ranged");
    steps(&mut w, 60);
    let names = starts(&mut w, p, 60);
    assert!(
        !names.is_empty() && names.iter().all(|n| n.contains("strike")),
        "{names:?}"
    );
}

#[test]
fn switching_drops_held_input() {
    let (mut w, p) = split_world("fire");
    press(&mut w, p, "strike");
    steps(&mut w, 5);
    set_simple(&mut w, p, true);
    assert_eq!(starts(&mut w, p, 60).len(), 0);

    let (mut w, p) = split_world("fire");
    press(&mut w, p, "heavy");
    steps(&mut w, 60);
    assert_eq!(action(&w, p).as_deref(), Some("fire_strike_heavy"));
    set_simple(&mut w, p, true);
    steps(&mut w, 20);
    assert_eq!(action(&w, p), None, "the channel ended");
}

#[test]
fn switching_mid_shot_gives_melee_next() {
    let (mut w, p) = world("fire");
    dummy(&mut w, 400.0, 0.0);
    assert_eq!(strike_starts(&mut w, p), ["fire_ranged_1"]);
    set_simple(&mut w, p, false);
    assert_eq!(strike_starts(&mut w, p), ["fire_strike_1"]);
}

#[test]
fn switching_is_replayed() {
    let run = |switch: bool| {
        let (mut w, p) = world("fire");
        dummy(&mut w, 400.0, 0.0);
        if switch {
            set_simple(&mut w, p, false);
        }
        press(&mut w, p, "strike");
        steps(&mut w, 40);
        w.state_hash()
    };
    assert_eq!(run(true), run(true));
    assert_ne!(run(true), run(false));
}
