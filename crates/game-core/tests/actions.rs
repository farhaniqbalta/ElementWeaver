//! M3b exit tests: action phases, buffering, cancels, combos, hold, dodge i-frames,
//! cooldowns, meter, element binding, aim, input clearing, data-only actions.
//! Uses only the public command/event API, like the bridge and AI controllers do.

use game_core::testing::{test_config, test_pack, test_world, TEST_PACK_JSON};
use game_core::{Command, CommandKind, EntityId, Event, Hit, Pack, Vec2, World};
use std::sync::Arc;

fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
    let a = w.pack().archetype(name).unwrap();
    w.spawn_actor(a, Vec2::new(x, y))
}

fn submit(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn press_aim(w: &mut World, a: EntityId, slot: &str, x: f32, y: f32) {
    let slot = w.pack().slot(slot).unwrap();
    submit(
        w,
        a,
        CommandKind::SlotPress {
            slot,
            aim_x: x,
            aim_y: y,
        },
    );
}

/// Press and keep holding (hold upgrades apply).
fn hold_press(w: &mut World, a: EntityId, slot: &str) {
    press_aim(w, a, slot, 0.0, 0.0);
}

/// Tap: press and release in the same tick (no hold upgrade).
fn press(w: &mut World, a: EntityId, slot: &str) {
    press_aim(w, a, slot, 0.0, 0.0);
    release(w, a, slot);
}

fn release(w: &mut World, a: EntityId, slot: &str) {
    let slot = w.pack().slot(slot).unwrap();
    submit(w, a, CommandKind::SlotRelease { slot });
}

/// (action name, ticks elapsed) of `a`'s current action.
fn current(w: &World, a: EntityId) -> Option<(String, u32)> {
    let c = w.entity(a)?.actions.as_ref()?.current.as_ref()?;
    Some((w.pack().action_def(c.action)?.name.clone(), c.t))
}

fn steps(w: &mut World, n: usize) {
    for _ in 0..n {
        w.step();
    }
}

/// Names of actions started by `a` among drained events.
fn started(w: &mut World, a: EntityId) -> Vec<String> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev.iter()
        .filter_map(|e| match *e {
            Event::ActionStarted { actor, action, .. } if actor == a => {
                Some(w.pack().action_def(action).unwrap().name.clone())
            }
            _ => None,
        })
        .collect()
}

fn health(w: &World, id: EntityId) -> i32 {
    w.entity(id).map_or(0, |e| e.health)
}

/// Player at (500,500) facing +x; dummy just in strike range ahead.
fn duel() -> (World, EntityId, EntityId) {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let d = spawn(&mut w, "dummy", 545.0, 500.0);
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    (w, p, d)
}

#[test]
fn phases_follow_data_and_hit_only_once_on_active_ticks() {
    let (mut w, p, d) = duel();
    press(&mut w, p, "strike");
    w.step(); // t=0 windup
    assert_eq!(started(&mut w, p), ["strike_1"]);
    steps(&mut w, 3); // t=1..3 windup
    assert_eq!(health(&w, d), 50, "no damage during windup");
    w.step(); // t=4 first active tick
    assert_eq!(health(&w, d), 40);
    steps(&mut w, 12); // rest of active + recovery
    assert_eq!(health(&w, d), 40, "each target hit once per action");
    // After N steps t = N; the 17-tick action is finished at the start of the next step.
    assert_eq!(current(&w, p), Some(("strike_1".into(), 17)));
    w.step();
    assert_eq!(
        current(&w, p),
        None,
        "ends after windup+active+recovery = 17"
    );
}

#[test]
fn buffered_press_fires_when_cancel_window_opens() {
    let (mut w, p, _) = duel();
    press(&mut w, p, "strike");
    steps(&mut w, 3); // strike t=0..2
    press(&mut w, p, "dodge"); // windup: not cancellable yet, so it is buffered
    steps(&mut w, 4); // strike t=3..6
    assert_eq!(started(&mut w, p), ["strike_1"]);
    w.step(); // strike t=7: cancel window opens -> dodge
    assert_eq!(started(&mut w, p), ["dodge"]);
}

#[test]
fn buffer_expires_and_disallowed_cancels_never_fire() {
    let (mut w, p, _) = duel();
    press(&mut w, p, "strike");
    w.step();
    press(&mut w, p, "control"); // strike_1 never cancels into control
    steps(&mut w, 30); // past strike end and past the 8-tick buffer
    assert_eq!(
        started(&mut w, p),
        ["strike_1"],
        "expired press must not fire later"
    );
}

#[test]
fn dodge_cancels_strike_inside_window() {
    let (mut w, p, _) = duel();
    press(&mut w, p, "strike");
    steps(&mut w, 8); // t=0..7
    press(&mut w, p, "dodge");
    w.step();
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    assert!(ev.iter().any(|e| matches!(
        e,
        Event::ActionEnded {
            interrupted: true,
            ..
        }
    )));
    assert_eq!(current(&w, p).unwrap().0, "dodge");
}

#[test]
fn combo_continues_in_window_and_restarts_outside() {
    let (mut w, p, _) = duel();
    press(&mut w, p, "strike");
    steps(&mut w, 8);
    press(&mut w, p, "strike"); // inside strike_1's cancel window
    w.step();
    assert_eq!(started(&mut w, p), ["strike_1", "strike_2"]);

    // Post-action combo window: let strike_1 finish, press within 10 ticks.
    let (mut w, p, _) = duel();
    press(&mut w, p, "strike");
    steps(&mut w, 17 + 5);
    press(&mut w, p, "strike");
    w.step();
    assert_eq!(started(&mut w, p), ["strike_1", "strike_2"]);

    // Outside the window the chain restarts.
    let (mut w, p, _) = duel();
    press(&mut w, p, "strike");
    steps(&mut w, 17 + 12);
    press(&mut w, p, "strike");
    w.step();
    assert_eq!(started(&mut w, p), ["strike_1", "strike_1"]);
}

#[test]
fn holding_upgrades_to_heavy_and_release_prevents_it() {
    let (mut w, p, _) = duel();
    hold_press(&mut w, p, "strike");
    steps(&mut w, 12); // held through t=11
    assert_eq!(started(&mut w, p), ["strike_1"]);
    w.step(); // t=12 >= hold.ticks
    assert_eq!(started(&mut w, p), ["strike_heavy"]);

    let (mut w, p, _) = duel();
    hold_press(&mut w, p, "strike");
    steps(&mut w, 3);
    release(&mut w, p, "strike");
    steps(&mut w, 20);
    assert_eq!(started(&mut w, p), ["strike_1"]);
}

#[test]
fn dodge_invulnerability_window() {
    let (mut w, p, d) = duel();
    let enemy = w.entity(d).unwrap().team;
    let hit = |w: &mut World| {
        w.deal_damage(Hit {
            target: p,
            amount: 1,
            owner: d,
            owner_team: Some(enemy),
            credited: d,
            meter: true,
        })
    };
    press(&mut w, p, "dodge");
    let mut landed = Vec::new();
    for _ in 0..16 {
        w.step();
        let t = current(&w, p).unwrap().1 - 1; // tick just simulated
        landed.push((t, hit(&mut w)));
    }
    for (t, ok) in landed {
        // A hit between steps sees the next tick's t; invulnerable ticks are 2..=12.
        let next_t = t + 1;
        assert_eq!(ok, !(2..=12).contains(&next_t), "t={next_t}");
    }
}

#[test]
fn cooldown_blocks_until_ready() {
    let (mut w, p, _) = duel();
    press(&mut w, p, "dodge");
    steps(&mut w, 20); // dodge lasts 16; cooldown 30 from start
    press(&mut w, p, "dodge"); // buffer tries ticks 20..27, all < 30
    steps(&mut w, 9);
    assert_eq!(started(&mut w, p), ["dodge"]);
    steps(&mut w, 2); // tick 31
    press(&mut w, p, "dodge");
    w.step();
    assert_eq!(started(&mut w, p), ["dodge"]);
}

#[test]
fn ultimate_requires_full_meter_gained_from_credited_damage() {
    let (mut w, p, d) = duel();
    let d2 = spawn(&mut w, "dummy", 300.0, 300.0);
    press(&mut w, p, "ultimate");
    steps(&mut w, 2);
    assert!(started(&mut w, p).is_empty(), "meter 0 < cost 100");
    let team = w.entity(p).unwrap().team;
    for target in [d, d2] {
        // 1000 requested, 50 actually removed (overkill capped) => +50 meter each.
        w.deal_damage(Hit {
            target,
            amount: 1000,
            owner: p,
            owner_team: Some(team),
            credited: p,
            meter: true,
        });
    }
    assert_eq!(w.entity(p).unwrap().actions.as_ref().unwrap().meter, 100.0);
    press(&mut w, p, "ultimate");
    w.step();
    assert_eq!(started(&mut w, p), ["ultimate"]);
    assert_eq!(w.entity(p).unwrap().actions.as_ref().unwrap().meter, 0.0);
}

#[test]
fn clear_input_drops_buffer_and_hold() {
    let (mut w, p, _) = duel();
    hold_press(&mut w, p, "strike");
    steps(&mut w, 2);
    hold_press(&mut w, p, "dodge");
    submit(&mut w, p, CommandKind::ClearInput);
    steps(&mut w, 25);
    assert_eq!(
        started(&mut w, p),
        ["strike_1"],
        "no buffered dodge, no hold upgrade"
    );
    let st = w.entity(p).unwrap().actions.as_ref().unwrap();
    assert_eq!((st.held, st.buffer), (0, None));
}

#[test]
fn auto_aim_prefers_enemy_in_facing_cone() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0); // facing +x
    let ahead = spawn(&mut w, "dummy", 600.0, 530.0); // ~17 deg, dist ~104
    spawn(&mut w, "dummy", 440.0, 500.0); // closer but behind
    press(&mut w, p, "strike");
    w.step();
    let aim = w
        .entity(p)
        .unwrap()
        .actions
        .as_ref()
        .unwrap()
        .current
        .as_ref()
        .unwrap()
        .aim;
    let want = (w.entity(ahead).unwrap().pos - Vec2::new(500.0, 500.0)).normalize_or(Vec2::ZERO);
    assert!((aim - want).length() < 1e-4, "aim {aim:?} want {want:?}");
}

#[test]
fn tap_never_redirects_outside_player_intent() {
    // Only enemy is behind: the strike goes where the player faces, not backwards.
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0); // facing +x
    spawn(&mut w, "dummy", 440.0, 500.0);
    press(&mut w, p, "strike");
    w.step();
    let (aim, _, target) = aim_of(&w, p);
    assert!(close(aim, Vec2::new(1.0, 0.0)) && target.is_none());

    // No enemy at all: still executes along facing.
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    press(&mut w, p, "strike");
    w.step();
    assert!(close(aim_of(&w, p).0, Vec2::new(1.0, 0.0)));
}

#[test]
fn tap_intent_follows_movement_direction() {
    // Moving up: an enemy up-ahead is picked; the one straight along old facing (+x) is not.
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let up = spawn(&mut w, "dummy", 520.0, 380.0);
    spawn(&mut w, "dummy", 580.0, 500.0);
    submit(&mut w, p, CommandKind::Move { x: 0.0, y: -1.0 });
    press(&mut w, p, "strike");
    w.step();
    assert_eq!(aim_of(&w, p).2, Some(up));
}

#[test]
fn combo_target_dropped_when_outside_intent() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let a = spawn(&mut w, "dummy", 560.0, 500.0);
    press(&mut w, p, "strike");
    w.step();
    assert_eq!(aim_of(&w, p).2, Some(a));
    steps(&mut w, 7);
    submit(&mut w, p, CommandKind::Move { x: -1.0, y: 0.0 }); // player turns away
    press(&mut w, p, "strike");
    w.step();
    let (aim, _, target) = aim_of(&w, p);
    assert!(
        target.is_none() && aim.x < -0.99,
        "continuity must not pull behind the player"
    );
}

#[test]
fn manual_aim_overrides_assist_by_default() {
    let angle = |v: Vec2| v.y.atan2(v.x).to_degrees();
    let run = |enemy_deg: f32, strength: Option<&str>, slot: &str, aim: (f32, f32)| {
        let json = match strength {
            Some(s) => TEST_PACK_JSON.replace(
                r#""auto_aim_cone_deg": 120 }"#,
                &format!(r#""auto_aim_cone_deg": 120, "aim_assist_strength": {s} }}"#),
            ),
            None => TEST_PACK_JSON.to_string(),
        };
        let mut w = World::new(test_config(), Arc::new(Pack::from_json(&json).unwrap()));
        let p = spawn(&mut w, "player", 500.0, 500.0);
        let r = enemy_deg.to_radians();
        spawn(
            &mut w,
            "dummy",
            500.0 + 100.0 * r.cos(),
            500.0 + 100.0 * r.sin(),
        );
        press_aim(&mut w, p, slot, aim.0, aim.1);
        w.step();
        let (a, reach, target) = aim_of(&w, p);
        (angle(a), reach, target)
    };
    // Default (strength 0): manual is exactly the drag, even with an enemy 10 deg off.
    let (deg, _, target) = run(10.0, None, "strike", (1.0, 0.0));
    assert!(deg.abs() < 1e-3 && target.is_none());
    // Configurable assist still works when enabled, and only inside the assist cone.
    let (pulled, _, _) = run(10.0, Some("0.6"), "strike", (1.0, 0.0));
    assert!(pulled > 4.0 && pulled < 8.0, "{pulled}");
    assert!(run(40.0, Some("0.6"), "strike", (1.0, 0.0)).0.abs() < 1e-3);
    // Point aim is never assisted: direction and distance are exactly the drag.
    let (deg, reach, target) = run(10.0, Some("1.0"), "control", (0.5, 0.0));
    assert!(deg.abs() < 1e-3 && reach == 100.0 && target.is_none());
}

#[test]
fn ally_uses_same_commands_as_player() {
    let mut w = test_world();
    let a = spawn(&mut w, "ally", 500.0, 500.0);
    let d = spawn(&mut w, "dummy", 545.0, 500.0);
    press(&mut w, a, "strike");
    steps(&mut w, 6);
    assert_eq!(health(&w, d), 40);
    press(&mut w, a, "dodge"); // ally's archetype has no dodge slot: ignored
    steps(&mut w, 20);
    assert!(current(&w, a).is_none());
}

#[test]
fn new_action_through_data_only() {
    let json = TEST_PACK_JSON
        .replace(
            r#""actions": ["#,
            r#""actions": [
    { "id": "spin", "windup": 2, "active": 2, "recovery": 6,
      "hitbox": { "shape": "arc", "range": 60, "angle_deg": 360, "damage": 7 } },"#,
        )
        .replace(
            r#""control": "control_placeholder""#,
            r#""control": "spin""#,
        );
    let mut w = World::new(test_config(), Arc::new(Pack::from_json(&json).unwrap()));
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let behind = spawn(&mut w, "dummy", 450.0, 500.0);
    let ahead = spawn(&mut w, "dummy", 550.0, 500.0);
    press(&mut w, p, "control");
    steps(&mut w, 4);
    assert_eq!(
        (health(&w, behind), health(&w, ahead)),
        (43, 43),
        "360 deg arc hits both"
    );
}

#[test]
fn slot_commands_validate_input() {
    let (mut w, p, _) = duel();
    submit(
        &mut w,
        p,
        CommandKind::SlotPress {
            slot: game_core::SlotId(31),
            aim_x: 0.0,
            aim_y: 0.0,
        },
    );
    press_aim(&mut w, p, "strike", f32::NAN, 0.0);
    steps(&mut w, 3);
    assert!(current(&w, p).is_none());
    let _ = test_pack();
}

// --- M3b design review: aim modes, continuity, re-aim, impact, switching prototype ---

fn aim_of(w: &World, a: EntityId) -> (Vec2, f32, Option<EntityId>) {
    let c = w
        .entity(a)
        .unwrap()
        .actions
        .as_ref()
        .unwrap()
        .current
        .as_ref()
        .unwrap();
    (c.aim, c.reach, c.target)
}

fn close(a: Vec2, b: Vec2) -> bool {
    (a - b).length() < 1e-3
}

#[test]
fn dodge_follows_movement_direction_and_manual_overrides() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0); // facing +x
    spawn(&mut w, "dummy", 545.0, 500.0); // an enemy ahead must NOT pull the dodge
    submit(&mut w, p, CommandKind::Move { x: 0.0, y: -1.0 });
    press(&mut w, p, "dodge");
    w.step();
    assert!(
        close(aim_of(&w, p).0, Vec2::new(0.0, -1.0)),
        "move direction"
    );

    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    press(&mut w, p, "dodge");
    w.step();
    assert!(
        close(aim_of(&w, p).0, Vec2::new(1.0, 0.0)),
        "no movement: facing"
    );

    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    submit(&mut w, p, CommandKind::Move { x: 0.0, y: -1.0 });
    press_aim(&mut w, p, "dodge", -1.0, 0.0);
    w.step();
    assert!(
        close(aim_of(&w, p).0, Vec2::new(-1.0, 0.0)),
        "manual overrides"
    );
}

#[test]
fn point_actions_target_locations_and_work_without_enemies() {
    // Tap with an enemy in range: reach = its distance, and the hitbox lands there.
    let mut w = test_world();
    let p = spawn(&mut w, "player", 300.0, 500.0);
    let d = spawn(&mut w, "dummy", 450.0, 500.0); // 150 away, beyond any melee reach
    press(&mut w, p, "control");
    w.step();
    let (aim, reach, target) = aim_of(&w, p);
    assert!(close(aim, Vec2::new(1.0, 0.0)) && (reach - 150.0).abs() < 1e-3);
    assert_eq!(target, Some(d));
    steps(&mut w, 7); // windup 6 -> active
    assert!(
        health(&w, d) < 50,
        "point hitbox hit at the target location"
    );

    // No enemies: still executes, at half range along facing.
    let mut w = test_world();
    let p = spawn(&mut w, "player", 300.0, 500.0);
    press(&mut w, p, "control");
    w.step();
    let (_, reach, target) = aim_of(&w, p);
    assert_eq!((reach, target), (100.0, None));

    // Manual: |aim| is the fraction of range, clamped to 1.
    for (x, want) in [(0.5, 100.0), (3.0, 200.0)] {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 300.0, 500.0);
        press_aim(&mut w, p, "control", x, 0.0);
        w.step();
        assert_eq!(aim_of(&w, p).1, want);
    }
}

#[test]
fn combo_prefers_previous_target() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let a = spawn(&mut w, "dummy", 560.0, 500.0);
    press(&mut w, p, "strike");
    w.step();
    assert_eq!(aim_of(&w, p).2, Some(a));
    steps(&mut w, 7); // strike_1 lunges the player forward
                      // A closer enemy appears inside the facing cone mid-combo.
    let b = spawn(&mut w, "dummy", 545.0, 480.0);
    let pp = w.entity(p).unwrap().pos;
    let (db, da) = (w.entity(b).unwrap().pos - pp, w.entity(a).unwrap().pos - pp);
    let in_cone = db.normalize_or(Vec2::ZERO).dot(Vec2::new(1.0, 0.0)) > 60f32.to_radians().cos();
    assert!(
        db.length() < da.length() && in_cone,
        "b must be the plain auto-aim pick"
    );
    press(&mut w, p, "strike"); // strike_2
    w.step();
    assert_eq!(current(&w, p).unwrap().0, "strike_2");
    assert_eq!(
        aim_of(&w, p).2,
        Some(a),
        "continuity beats the closer {b:?}"
    );
}

#[test]
fn slot_aim_reaims_only_during_windup() {
    let (mut w, p, _) = duel();
    let strike = w.pack().slot("strike").unwrap();
    press(&mut w, p, "strike");
    w.step();
    submit(
        &mut w,
        p,
        CommandKind::SlotAim {
            slot: strike,
            aim_x: 0.0,
            aim_y: 1.0,
        },
    );
    w.step(); // t=1 windup
    assert!(close(aim_of(&w, p).0, Vec2::new(0.0, 1.0)));
    steps(&mut w, 3); // into active
    submit(
        &mut w,
        p,
        CommandKind::SlotAim {
            slot: strike,
            aim_x: -1.0,
            aim_y: 0.0,
        },
    );
    w.step();
    assert!(
        close(aim_of(&w, p).0, Vec2::new(0.0, 1.0)),
        "committed after windup"
    );
}

#[test]
fn preview_matches_actual_tap_aim() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    spawn(&mut w, "dummy", 600.0, 530.0);
    spawn(&mut w, "dummy", 440.0, 500.0);
    let strike = w.pack().slot("strike").unwrap();
    let preview = w.preview_aim(p, strike).unwrap();
    press(&mut w, p, "strike");
    w.step();
    let (aim, _, target) = aim_of(&w, p);
    assert!(close(aim, preview.aim) && target == preview.target);
}

/// Strike with core-owned impact (hitstop 3, knockback 200) against a steered enemy.
fn impact_world() -> (World, EntityId, EntityId) {
    let json = TEST_PACK_JSON
        .replace(
            r#""hold": { "ticks": 12, "into": "strike_heavy" } },"#,
            r#""hold": { "ticks": 12, "into": "strike_heavy" },
      "on_hit": { "hitstop": 3, "knockback": 200 } },"#,
        )
        .replace(
            r#""archetypes": ["#,
            r#""archetypes": [
    { "id": "grunt", "team": "enemy", "motion": "steered",
      "stats": { "max_health": 100, "max_speed": 100, "accel": 100, "radius": 12 } },"#,
        );
    let mut w = World::new(test_config(), Arc::new(Pack::from_json(&json).unwrap()));
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let g = spawn(&mut w, "grunt", 540.0, 500.0);
    (w, p, g)
}

#[test]
fn hitstop_freezes_attacker_and_target_then_knockback_applies() {
    let (mut w, p, g) = impact_world();
    press(&mut w, p, "strike");
    steps(&mut w, 5); // hit lands on t=4
    assert_eq!(health(&w, g), 90);
    let frozen_at = w.entity(g).unwrap().pos;
    let t_hit = current(&w, p).unwrap().1;
    for _ in 0..2 {
        w.step();
        assert_eq!(w.entity(g).unwrap().pos, frozen_at, "target frozen");
        assert_eq!(current(&w, p).unwrap().1, t_hit, "attacker action frozen");
    }
    steps(&mut w, 2);
    assert!(current(&w, p).unwrap().1 > t_hit, "attacker resumes");
    assert!(
        w.entity(g).unwrap().pos.x > frozen_at.x + 2.0,
        "knocked away from attacker"
    );
}

#[test]
fn hitstop_keeps_buffered_input_and_static_ignores_knockback() {
    let (mut w, p, _) = impact_world();
    let d = spawn(&mut w, "dummy", 470.0, 500.0); // behind: not hit by the forward arc
    press(&mut w, p, "strike");
    steps(&mut w, 5);
    let hs = w.entity(p).unwrap().hitstop;
    assert!(hs > 0);
    press(&mut w, p, "dodge");
    w.step();
    let st = w.entity(p).unwrap().actions.as_ref().unwrap();
    assert_eq!(
        st.buffer.unwrap().ticks_left,
        8,
        "buffer not consumed while frozen"
    );
    assert_eq!(w.entity(d).unwrap().vel, Vec2::ZERO);
}

#[test]
fn impact_is_deterministic() {
    let run = || {
        let (mut w, p, _) = impact_world();
        press(&mut w, p, "strike");
        steps(&mut w, 40);
        w.state_hash()
    };
    assert_eq!(run(), run());
}

#[test]
fn select_element_prototype_switches_active_element() {
    let (mut w, p, d) = duel();
    let (fire, water) = (
        w.pack().element("fire").unwrap(),
        w.pack().element("water").unwrap(),
    );
    submit(&mut w, p, CommandKind::GrantElement { element: fire });
    submit(&mut w, p, CommandKind::GrantElement { element: water });
    submit(&mut w, p, CommandKind::SelectElement { index: 1 });
    submit(&mut w, p, CommandKind::SelectElement { index: 9 }); // invalid: ignored
    submit(&mut w, d, CommandKind::SelectElement { index: 0 }); // no loadout: ignored
    w.step();
    let l = w.entity(p).unwrap().loadout.as_ref().unwrap();
    assert_eq!(l.active(), Some(water));
}

#[test]
fn holding_upgrades_to_the_active_elements_heavy() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let water = w.pack().element("water").unwrap();
    w.set_loadout(p, &[water]);
    hold_press(&mut w, p, "strike");
    steps(&mut w, 13);
    assert_eq!(started(&mut w, p), ["strike_water", "heavy_water"]);
}

#[test]
fn slot_cooldown_follows_the_active_element() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let els = [
        w.pack().element("fire").unwrap(),
        w.pack().element("water").unwrap(),
    ];
    w.set_loadout(p, &els);
    let slot = w.pack().slot("control").unwrap();
    let variant = |w: &World| {
        let id = w.slot_variant(p, slot).unwrap();
        w.pack().action_def(id).unwrap().name.clone()
    };
    press(&mut w, p, "control");
    steps(&mut w, 10);
    assert_eq!(variant(&w), "fire_patch");
    assert!(w.slot_cooldown(p, slot) > 0);
    submit(&mut w, p, CommandKind::SelectElement { index: 1 });
    w.step();
    assert_eq!(variant(&w), "water_surge");
    assert_eq!(w.slot_cooldown(p, slot), 0);
}
