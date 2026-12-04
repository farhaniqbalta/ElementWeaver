//! M6.1b core capabilities for held heavies and element dodges
//! (design: docs/superpowers/specs/2026-12-04-m61b-heavies-dodges-design.md).
//! Test-pack actions on the Control slot exercise each capability in isolation.

use game_core::action::Phase;
use game_core::testing::{test_config, TEST_PACK_JSON};
use game_core::{Command, CommandKind, EntityId, Pack, Vec2, World};
use std::sync::Arc;

/// The test pack with `action` (JSON object) added and bound to Control.
/// Extra phenomena for these tests: a small bolt and a flowing gust.
const EXTRA: &str = r#""phenomena": [
    { "id": "bolt", "shape": { "circle": { "radius": 8 } }, "lifetime": 30,
      "projectile": { "damage": 1 } },
    { "id": "gust", "shape": { "line": { "length": 100, "width": 40 } }, "lifetime": 20, "flow": 100 },
    { "id": "breath", "shape": { "line": { "length": 400, "width": 200 } }, "lifetime": 600,
      "flow": 120, "flow_fields": true },
    { "id": "carried_bolt", "shape": { "circle": { "radius": 10 } }, "lifetime": 600,
      "projectile": { "damage": 1 }, "on_carry": { "speed": 300 } },
    { "id": "puddle", "shape": { "circle": { "radius": 30 } }, "lifetime": 600, "max_per_owner": 1 },
    { "id": "block", "shape": { "line": { "length": 200, "width": 30 } }, "lifetime": 600, "solid": true },
    { "id": "aura", "shape": { "circle": { "radius": 30 } }, "lifetime": 20,
      "tick": { "every": 1, "damage": 1 } },"#;

fn world_with(action: &str) -> World {
    let json = TEST_PACK_JSON
        .replace(r#""phenomena": ["#, EXTRA)
        .replace(r#""actions": ["#, &format!("\"actions\": [\n    {action},"))
        .replace(
            r#""control": "control_placeholder""#,
            r#""control": "held""#,
        );
    World::new(test_config(), Arc::new(Pack::from_json(&json).unwrap()))
}

fn pack_error(action: &str) -> String {
    let json = TEST_PACK_JSON
        .replace(r#""phenomena": ["#, EXTRA)
        .replace(r#""actions": ["#, &format!("\"actions\": [\n    {action},"))
        .replace(
            r#""control": "control_placeholder""#,
            r#""control": "held""#,
        );
    match Pack::from_json(&json) {
        Err(e) => format!("{e:?}"),
        Ok(_) => panic!("pack must be rejected"),
    }
}

fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
    let a = w.pack().archetype(name).unwrap();
    w.spawn_actor(a, Vec2::new(x, y))
}

fn submit(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn hold(w: &mut World, a: EntityId, x: f32, y: f32) {
    let slot = w.pack().slot("control").unwrap();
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

fn drag(w: &mut World, a: EntityId, x: f32, y: f32) {
    let slot = w.pack().slot("control").unwrap();
    submit(
        w,
        a,
        CommandKind::SlotAim {
            slot,
            aim_x: x,
            aim_y: y,
        },
    );
}

fn release(w: &mut World, a: EntityId) {
    let slot = w.pack().slot("control").unwrap();
    submit(w, a, CommandKind::SlotRelease { slot });
}

fn steps(w: &mut World, n: usize) {
    for _ in 0..n {
        w.step();
    }
}

/// (phase, t, aim) of `a`'s current action.
fn now(w: &World, a: EntityId) -> Option<(Phase, u32, Vec2)> {
    let c = w.entity(a)?.actions.as_ref()?.current.as_ref()?;
    let d = w.pack().action_def(c.action)?;
    Some((d.phase_at(c.t)?, c.t, c.aim))
}

fn health(w: &World, id: EntityId) -> i32 {
    w.entity(id).map_or(0, |e| e.health)
}

const BEAM: &str = r#"{ "id": "held", "windup": 2, "active": 3, "recovery": 5,
      "hitbox": { "shape": "arc", "range": 100, "angle_deg": 30, "damage": 1 },
      "channel": { "turn_deg": 5, "rehit_every": 10 } }"#;

#[test]
fn held_channel_stays_active_until_release() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 100);
    let (phase, t, _) = now(&w, p).unwrap();
    assert_eq!(
        (phase, t),
        (Phase::Active, 4),
        "frozen on the last active tick"
    );
    release(&mut w, p);
    steps(&mut w, 2);
    assert_eq!(now(&w, p).unwrap().0, Phase::Recovery);
}

#[test]
fn a_tapped_channel_plays_its_fixed_length() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    release(&mut w, p);
    steps(&mut w, 10);
    assert!(now(&w, p).is_none(), "2 + 3 + 5 ticks, no channel");
}

#[test]
fn channel_steers_toward_held_aim_at_turn_rate() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 3); // active
    drag(&mut w, p, 0.0, 1.0);
    let mut prev = now(&w, p).unwrap().2;
    for _ in 0..30 {
        w.step();
        let aim = now(&w, p).unwrap().2;
        let turned = (aim.y.atan2(aim.x) - prev.y.atan2(prev.x))
            .abs()
            .to_degrees();
        assert!(turned <= 5.0 + 1e-3, "turned {turned} deg in one tick");
        prev = aim;
    }
    assert!(
        (prev.y - 1.0).abs() < 1e-3,
        "reached the dragged direction: {prev:?}"
    );
    let facing = w.entity(p).unwrap().facing;
    assert!(
        (facing - std::f32::consts::FRAC_PI_2).abs() < 1e-3,
        "facing follows aim"
    );
}

#[test]
fn channel_ignores_a_stale_aim_from_an_earlier_hold() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 3);
    drag(&mut w, p, 0.0, 1.0);
    steps(&mut w, 30);
    release(&mut w, p);
    steps(&mut w, 10);
    hold(&mut w, p, -1.0, 0.0);
    steps(&mut w, 20);
    let aim = now(&w, p).unwrap().2;
    assert!(
        (aim.x + 1.0).abs() < 1e-3,
        "keeps its own press aim: {aim:?}"
    );
}

#[test]
fn channel_rehits_targets_every_n_ticks() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let d = spawn(&mut w, "dummy", 560.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    // Active from tick 2; channel tick (t=4) reached after 5 steps; then 50 channel ticks.
    steps(&mut w, 55);
    // One hit in the first active pass, then one per 10 channel ticks (ct = 10..50).
    assert_eq!(50 - health(&w, d), 6);
}

#[test]
fn channel_attacker_hitstop_only_once() {
    let beam = BEAM.replace(
        r#""damage": 1 },"#,
        r#""damage": 1 }, "on_hit": { "hitstop": 3, "knockback": 0 },"#,
    );
    let mut w = world_with(&beam);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let d = spawn(&mut w, "dummy", 560.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    let mut frozen = 0;
    for _ in 0..60 {
        w.step();
        frozen += usize::from(w.entity(p).unwrap().hitstop > 0);
    }
    assert!(50 - health(&w, d) >= 4, "rehits landed");
    // Hitstop 3 is set during a step and counted down once in it: 2 observed ticks.
    assert_eq!(frozen, 2, "the attacker froze for its first hit only");
}

#[test]
fn held_invulnerability_must_end_before_channel_tick() {
    let bad = BEAM.replace(r#""channel""#, r#""invulnerable": [0, 4], "channel""#);
    assert!(
        pack_error(&bad).contains("invulnerable"),
        "{}",
        pack_error(&bad)
    );
    let ok = BEAM.replace(r#""channel""#, r#""invulnerable": [0, 3], "channel""#);
    world_with(&ok);
}

#[test]
fn channel_turn_rate_is_bounded() {
    let bad = BEAM.replace(r#""turn_deg": 5"#, r#""turn_deg": 270"#);
    assert!(pack_error(&bad).contains("channel"));
}

// --- Task 2: re-emission and attached outputs ---

const BARRAGE: &str = r#"{ "id": "held", "windup": 1, "active": 1, "recovery": 4,
      "outputs": [ { "spawn": "bolt", "at": "actor", "offset": 20, "speed": 300 } ],
      "channel": { "turn_deg": 10, "emit_every": 6 } }"#;

const WIND: &str = r#"{ "id": "held", "windup": 1, "active": 2, "recovery": 8,
      "outputs": [ { "spawn": "gust", "at": "actor", "offset": 60, "attach": true } ],
      "cancels": [ { "from": 0, "to": 10, "into": ["dodge"] } ],
      "channel": { "turn_deg": 10 } }"#;

fn of(w: &World, name: &str) -> Vec<game_core::field::Field> {
    let def = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == def)
        .map(|(_, f)| f.clone())
        .collect()
}

#[test]
fn channel_reemits_outputs_along_current_aim() {
    let mut w = world_with(BARRAGE);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 2);
    assert_eq!(of(&w, "bolt").len(), 1, "first bolt on the active tick");
    steps(&mut w, 6);
    assert_eq!(
        of(&w, "bolt").len(),
        2,
        "again after emit_every channel ticks"
    );
    drag(&mut w, p, 0.0, 1.0);
    steps(&mut w, 12);
    let newest = of(&w, "bolt").into_iter().max_by_key(|f| f.serial).unwrap();
    assert!(
        newest.vel.y > 290.0,
        "fired along the steered aim: {:?}",
        newest.vel
    );
}

#[test]
fn held_barrage_live_projectiles_stay_bounded() {
    let mut w = world_with(BARRAGE);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    let mut most = 0;
    for _ in 0..3600 {
        w.step();
        most = most.max(of(&w, "bolt").len());
    }
    assert_eq!(most, 5, "ceil(lifetime 30 / every 6)");
}

#[test]
fn attached_field_follows_caster_and_aim() {
    let mut w = world_with(WIND);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    submit(&mut w, p, CommandKind::Move { x: 0.0, y: 1.0 });
    drag(&mut w, p, 0.0, 1.0);
    steps(&mut w, 30);
    let e = w.entity(p).unwrap();
    let aim = now(&w, p).unwrap().2;
    let g = of(&w, "gust");
    assert_eq!(g.len(), 1);
    assert!(
        (g[0].pos - (e.pos + aim * 60.0)).length() < 1e-3,
        "{:?} vs {:?}",
        g[0].pos,
        e.pos
    );
    assert!((g[0].angle - aim.y.atan2(aim.x)).abs() < 1e-4);
    assert!(e.pos.y > 520.0, "the caster moved");
}

#[test]
fn attached_field_outlives_its_lifetime_while_held() {
    let mut w = world_with(WIND);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 100);
    assert_eq!(of(&w, "gust").len(), 1, "lifetime 20, held 100");
}

#[test]
fn attached_field_ends_on_release() {
    let mut w = world_with(WIND);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 10);
    release(&mut w, p);
    w.step();
    assert!(of(&w, "gust").is_empty(), "the wind stops with the channel");
    assert_eq!(now(&w, p).unwrap().0, Phase::Recovery);
}

#[test]
fn attached_field_ends_on_dodge_cancel() {
    let mut w = world_with(WIND);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 10);
    let slot = w.pack().slot("dodge").unwrap();
    submit(
        &mut w,
        p,
        CommandKind::SlotPress {
            slot,
            aim_x: 0.0,
            aim_y: 0.0,
        },
    );
    w.step();
    assert!(of(&w, "gust").is_empty());
}

#[test]
fn attached_field_ends_on_death() {
    let mut w = world_with(WIND);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 10);
    w.despawn(p);
    w.step();
    assert!(of(&w, "gust").is_empty());
}

#[test]
fn attached_field_survives_an_element_swap_while_held() {
    // Ruling: a swap never ends an action (the element is bound at windup), so the
    // channel and its field go on until release.
    let mut w = world_with(WIND);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 10);
    submit(&mut w, p, CommandKind::CycleElement);
    steps(&mut w, 10);
    assert_eq!(of(&w, "gust").len(), 1);
    release(&mut w, p);
    w.step();
    assert!(of(&w, "gust").is_empty());
}

#[test]
fn attached_outputs_are_validated() {
    let launched = WIND.replace(r#""attach": true"#, r#""attach": true, "speed": 100"#);
    assert!(pack_error(&launched).contains("attach"));
    let at_point = WIND.replace(r#""at": "actor""#, r#""at": "aim_point""#);
    assert!(pack_error(&at_point).contains("attach"));
}

// --- Task 3: flow that moves fields, per-owner limit ---

use game_core::field::Origin;

fn place(w: &mut World, name: &str, x: f32, y: f32, origin: Origin) -> game_core::field::FieldId {
    let def = w.pack().phenomenon(name).unwrap();
    w.spawn_field_oriented(def, Vec2::new(x, y), 0.0, origin)
        .unwrap()
}

fn pos_of(w: &World, id: game_core::field::FieldId) -> Vec2 {
    w.fields().get(id).unwrap().pos
}

#[test]
fn flow_fields_moves_mobile_fields_not_projectiles() {
    let mut w = world_with(BEAM);
    place(&mut w, "breath", 500.0, 500.0, Origin::ENVIRONMENT);
    let steam = place(&mut w, "steam", 450.0, 500.0, Origin::ENVIRONMENT);
    let bolt = place(&mut w, "carried_bolt", 450.0, 540.0, Origin::ENVIRONMENT);
    steps(&mut w, 30);
    let moved = pos_of(&w, steam).x - 450.0;
    assert!(
        (moved - 60.0).abs() < 3.0,
        "steam carried at flow 120 px/s: {moved}"
    );
    assert_eq!(
        pos_of(&w, bolt),
        Vec2::new(450.0, 540.0),
        "projectiles are not pushed"
    );
}

#[test]
fn plain_flow_still_leaves_fields_alone() {
    // The A04 cyclone and crosswind keep their behaviour: flow without flow_fields.
    let mut w = world_with(BEAM);
    place(&mut w, "gust", 500.0, 500.0, Origin::ENVIRONMENT);
    let steam = place(&mut w, "steam", 480.0, 500.0, Origin::ENVIRONMENT);
    steps(&mut w, 15);
    assert_eq!(pos_of(&w, steam), Vec2::new(480.0, 500.0));
}

#[test]
fn max_per_owner_ends_the_oldest() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let team = w.entity(p).unwrap().team;
    let mine = Origin {
        owner: p,
        owner_team: Some(team),
        credited: p,
        lineage: 0,
    };
    let first = place(&mut w, "puddle", 100.0, 100.0, mine);
    let second = place(&mut w, "puddle", 300.0, 100.0, mine);
    place(&mut w, "puddle", 600.0, 600.0, Origin::ENVIRONMENT);
    assert!(w.fields().get(first).is_none(), "the older one ended");
    assert!(w.fields().get(second).is_some());
    assert_eq!(
        of(&w, "puddle").len(),
        2,
        "other owners are not limited by it"
    );
}

// --- Task 4: eased, pass-through and yielding lunges ---

fn lunge(extra: &str) -> String {
    format!(
        r#"{{ "id": "held", "windup": 9, "active": 2, "recovery": 6,
      "movement": {{ "speed_mul": 0.0, "lunge_speed": 600, "lunge_from": 0, "lunge_ticks": 9{extra} }},
      "hitbox": {{ "shape": "circle", "offset": 0, "radius": 70, "damage": 8 }} }}"#
    )
}

fn tap(w: &mut World, a: EntityId, x: f32, y: f32) {
    hold(w, a, x, y);
    release(w, a);
}

fn xs(w: &mut World, p: EntityId, n: usize) -> Vec<f32> {
    (0..n)
        .map(|_| {
            w.step();
            w.entity(p).unwrap().pos.x
        })
        .collect()
}

#[test]
fn eased_lunge_ramps_up_and_down() {
    let mut w = world_with(&lunge(r#", "lunge_ease_in": 3, "lunge_ease_out": 3"#));
    let p = spawn(&mut w, "player", 300.0, 500.0);
    tap(&mut w, p, 1.0, 0.0);
    let x = xs(&mut w, p, 9);
    let d: Vec<f32> = std::iter::once(x[0] - 300.0)
        .chain(x.windows(2).map(|v| v[1] - v[0]))
        .collect();
    let full = 600.0 / 60.0;
    let want = [
        1.0 / 3.0,
        2.0 / 3.0,
        1.0,
        1.0,
        1.0,
        1.0,
        1.0,
        2.0 / 3.0,
        1.0 / 3.0,
    ];
    for (k, (got, f)) in d.iter().zip(want).enumerate() {
        assert!(
            (got - full * f).abs() < 0.05,
            "tick {k}: {got} vs {}",
            full * f
        );
    }
}

#[test]
fn ease_must_fit_the_lunge() {
    let bad = lunge(r#", "lunge_ease_in": 5, "lunge_ease_out": 5"#);
    assert!(pack_error(&bad).contains("ease"));
}

#[test]
fn pass_through_lunge_crosses_a_wall_and_lands_clear() {
    let mut w = world_with(&lunge(r#", "pass_through": true"#));
    let p = spawn(&mut w, "player", 300.0, 500.0);
    // A vertical wall 40 px ahead; the 90 px leap ends past its far face.
    let def = w.pack().phenomenon("block").unwrap();
    w.spawn_field_oriented(
        def,
        Vec2::new(340.0, 500.0),
        std::f32::consts::FRAC_PI_2,
        Origin::ENVIRONMENT,
    )
    .unwrap();
    let d = spawn(&mut w, "dummy", 420.0, 500.0);
    tap(&mut w, p, 1.0, 0.0);
    steps(&mut w, 12);
    let x = w.entity(p).unwrap().pos.x;
    assert!(
        x >= 340.0 + 15.0 + 14.0 - 0.01,
        "landed clear past the wall: {x}"
    );
    assert_eq!(
        health(&w, d),
        42,
        "the landing hit the dummy beyond the wall"
    );
}

#[test]
fn a_lunge_without_pass_through_stops_at_the_wall() {
    let mut w = world_with(&lunge(""));
    let p = spawn(&mut w, "player", 300.0, 500.0);
    let def = w.pack().phenomenon("block").unwrap();
    w.spawn_field_oriented(
        def,
        Vec2::new(340.0, 500.0),
        std::f32::consts::FRAC_PI_2,
        Origin::ENVIRONMENT,
    )
    .unwrap();
    tap(&mut w, p, 1.0, 0.0);
    steps(&mut w, 12);
    assert!(w.entity(p).unwrap().pos.x < 340.0);
}

#[test]
fn pass_through_lunge_stays_in_the_arena() {
    let mut w = world_with(&lunge(r#", "pass_through": true"#));
    let width = test_config().width;
    let p = spawn(&mut w, "player", width - 30.0, 500.0);
    tap(&mut w, p, 1.0, 0.0);
    for _ in 0..12 {
        w.step();
        let x = w.entity(p).unwrap().pos.x;
        assert!(x <= width - 14.0 + 0.01, "{x}");
    }
}

#[test]
fn pass_through_lunge_passes_enemies() {
    let mut w = world_with(&lunge(r#", "pass_through": true"#));
    let p = spawn(&mut w, "player", 300.0, 500.0);
    let e = spawn(&mut w, "ally", 340.0, 500.0);
    tap(&mut w, p, 1.0, 0.0);
    steps(&mut w, 9);
    assert!(
        w.entity(p).unwrap().pos.x > 380.0,
        "went through, not around"
    );
    assert!(
        (w.entity(e).unwrap().pos.y - 500.0).abs() < 1.0,
        "the enemy was not shoved aside"
    );
}

#[test]
fn yielding_body_never_moves_others() {
    let ride = r#"{ "id": "held", "windup": 0, "active": 10, "recovery": 6, "aim": "movement",
      "movement": { "speed_mul": 0.0, "lunge_speed": 420, "lunge_from": 0, "lunge_ticks": 10, "yields": true },
      "channel": { "turn_deg": 6 } }"#;
    let mut w = world_with(ride);
    let p = spawn(&mut w, "player", 200.0, 500.0);
    let crowd: Vec<EntityId> = (0..6)
        .map(|i| {
            spawn(
                &mut w,
                "ally",
                300.0 + 30.0 * i as f32,
                500.0 + 8.0 * (i % 2) as f32,
            )
        })
        .collect();
    let before: Vec<Vec2> = crowd.iter().map(|&c| w.entity(c).unwrap().pos).collect();
    submit(&mut w, p, CommandKind::Move { x: 1.0, y: 0.0 });
    hold(&mut w, p, 1.0, 0.0);
    // Grunts have no brain in this world unless told to think; only collisions move them.
    for _ in 0..600 {
        w.step();
    }
    for (c, b) in crowd.iter().zip(before) {
        let now = w.entity(*c).unwrap().pos;
        assert!((now - b).length() < 1e-3, "pushed: {b:?} -> {now:?}");
    }
}

#[test]
fn slot_aim_never_steers_a_lunge() {
    let mut w = world_with(&lunge(""));
    let p = spawn(&mut w, "player", 300.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    w.step();
    drag(&mut w, p, 0.0, 1.0);
    steps(&mut w, 8);
    let e = w.entity(p).unwrap();
    assert!((e.pos.y - 500.0).abs() < 1e-3, "kept its line: {:?}", e.pos);
}

// --- PR #18 hardening: P1.1 channel input ownership ---

fn ride_on_control() -> World {
    world_with(
        r#"{ "id": "held", "windup": 0, "active": 4, "recovery": 4, "aim": "movement",
      "movement": { "speed_mul": 0.0, "lunge_speed": 300, "lunge_from": 0, "lunge_ticks": 4 },
      "channel": { "turn_deg": 6 } }"#,
    )
}

fn held_aim(w: &World, p: EntityId) -> Vec2 {
    w.entity(p).unwrap().actions.as_ref().unwrap().held_aim
}

fn strike_drag(w: &mut World, p: EntityId, x: f32, y: f32) {
    let slot = w.pack().slot("strike").unwrap();
    submit(
        w,
        p,
        CommandKind::SlotAim {
            slot,
            aim_x: x,
            aim_y: y,
        },
    );
}

#[test]
fn a_drag_on_another_slot_never_steers_the_channel() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 3);
    strike_drag(&mut w, p, 0.0, 1.0); // Strike owns the hold upgrade and its held aim
    steps(&mut w, 20);
    let aim = now(&w, p).unwrap().2;
    assert!(
        (aim.x - 1.0).abs() < 1e-4,
        "the control channel kept its aim: {aim:?}"
    );
}

#[test]
fn a_channel_drag_leaves_the_repeat_aim_alone() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    strike_drag(&mut w, p, -1.0, 0.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 3);
    drag(&mut w, p, 0.0, 1.0);
    steps(&mut w, 30);
    assert!(
        (now(&w, p).unwrap().2.y - 1.0).abs() < 1e-3,
        "the channel still steers"
    );
    assert_eq!(
        held_aim(&w, p),
        Vec2::new(-1.0, 0.0),
        "Strike's held aim untouched"
    );
}

#[test]
fn a_movement_channel_never_touches_the_held_aim() {
    let mut w = ride_on_control();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    strike_drag(&mut w, p, -1.0, 0.0);
    submit(&mut w, p, CommandKind::Move { x: 0.0, y: 1.0 });
    hold(&mut w, p, 0.0, 0.0);
    drag(&mut w, p, 1.0, 0.0);
    steps(&mut w, 40);
    let aim = now(&w, p).unwrap().2;
    assert!((aim.y - 1.0).abs() < 1e-3, "steered by movement: {aim:?}");
    assert_eq!(held_aim(&w, p), Vec2::new(-1.0, 0.0));
}

#[test]
fn steering_stops_at_the_release_boundary() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 10);
    drag(&mut w, p, 0.0, 1.0);
    release(&mut w, p);
    steps(&mut w, 4);
    let aim = now(&w, p).unwrap().2;
    // The release tick is the final active tick: at most one turn step, none after.
    assert!(aim.y.atan2(aim.x).to_degrees() <= 5.0 + 1e-3, "{aim:?}");
}

#[test]
fn a_cancelled_channel_leaves_no_aim_for_the_next_one() {
    let beam = BEAM.replace(
        r#""channel""#,
        r#""cancels": [ { "from": 0, "to": 9, "into": ["dodge"] } ], "channel""#,
    );
    let mut w = world_with(&beam);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 4);
    drag(&mut w, p, 0.0, 1.0);
    let dodge = w.pack().slot("dodge").unwrap();
    submit(
        &mut w,
        p,
        CommandKind::SlotPress {
            slot: dodge,
            aim_x: 1.0,
            aim_y: 0.0,
        },
    );
    submit(&mut w, p, CommandKind::SlotRelease { slot: dodge });
    steps(&mut w, 40);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 30);
    let aim = now(&w, p).unwrap().2;
    assert!((aim.x - 1.0).abs() < 1e-4, "no stale steer: {aim:?}");
}

#[test]
fn clear_input_releases_the_channel() {
    let mut w = world_with(BEAM);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 20);
    submit(&mut w, p, CommandKind::ClearInput);
    steps(&mut w, 2);
    assert_eq!(now(&w, p).unwrap().0, Phase::Recovery);
}

// --- P1.2 attached phenomenon compatibility ---

fn attaching(phenomenon: &str) -> String {
    WIND.replace(r#""spawn": "gust""#, &format!(r#""spawn": "{phenomenon}""#))
}

#[test]
fn attach_rejects_phenomena_that_move_or_react_on_their_own() {
    // block: solid (walls never move); bolt: projectile; carried_bolt: Carry;
    // steam: tagged (reactions, Manipulate) and Draw.
    for p in ["block", "bolt", "carried_bolt", "steam"] {
        let e = pack_error(&attaching(p));
        assert!(e.contains("attach"), "{p}: {e}");
    }
    world_with(&attaching("puddle")); // untagged, still, per-owner limited: fine
}

#[test]
fn a_transformed_attached_field_stops_following() {
    // A reaction that names the attached definition directly (not by tag).
    let json = TEST_PACK_JSON
        .replace(r#""phenomena": ["#, EXTRA)
        .replace(r#""actions": ["#, &format!("\"actions\": [\n    {WIND},"))
        .replace(
            r#""control": "control_placeholder""#,
            r#""control": "held""#,
        )
        .replace(
            r#""reactions": ["#,
            r#""reactions": [
    { "id": "gust_settles", "priority": 99, "a": { "def": "gust" }, "b": { "tags_all": ["hot"] },
      "outputs": [ { "transform": { "who": "a", "into": "puddle" } } ] },"#,
        );
    let mut w = World::new(test_config(), Arc::new(Pack::from_json(&json).unwrap()));
    let p = spawn(&mut w, "player", 500.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    steps(&mut w, 4);
    place(&mut w, "steam", 560.0, 500.0, Origin::ENVIRONMENT);
    steps(&mut w, 4);
    assert_eq!(of(&w, "puddle").len(), 1, "the reaction ran");
    release(&mut w, p);
    steps(&mut w, 3);
    assert_eq!(
        of(&w, "puddle").len(),
        1,
        "the product lives its own lifetime"
    );
}

// --- P1.3 attached field lifecycle: the last tick it has an effect ---

const AURA: &str = r#"{ "id": "held", "windup": 1, "active": 2, "recovery": 8,
      "outputs": [ { "spawn": "aura", "at": "actor", "offset": 40, "attach": true } ],
      "cancels": [ { "from": 0, "to": 10, "into": ["dodge"] } ],
      "channel": { "turn_deg": 0 } }"#;

/// Damage the aura deals to a dummy on each of the next `n` steps.
fn aura_ticks(w: &mut World, d: EntityId, n: usize) -> Vec<i32> {
    (0..n)
        .map(|_| {
            let before = health(w, d);
            w.step();
            before - health(w, d)
        })
        .collect()
}

fn aura_world() -> (World, EntityId, EntityId) {
    let mut w = world_with(AURA);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let d = spawn(&mut w, "dummy", 545.0, 500.0);
    hold(&mut w, p, 1.0, 0.0);
    assert!(
        aura_ticks(&mut w, d, 12).ends_with(&[1, 1, 1]),
        "the aura burns while held"
    );
    (w, p, d)
}

#[test]
fn release_ends_the_aura_after_the_final_active_tick() {
    let (mut w, p, d) = aura_world();
    release(&mut w, p);
    assert_eq!(aura_ticks(&mut w, d, 3), [1, 0, 0]);
}

#[test]
fn clear_input_ends_the_aura_after_the_final_active_tick() {
    let (mut w, p, d) = aura_world();
    submit(&mut w, p, CommandKind::ClearInput);
    assert_eq!(aura_ticks(&mut w, d, 3), [1, 0, 0]);
}

#[test]
fn a_dodge_cancel_ends_the_aura_on_the_cancel_tick() {
    let (mut w, p, d) = aura_world();
    let dodge = w.pack().slot("dodge").unwrap();
    submit(
        &mut w,
        p,
        CommandKind::SlotPress {
            slot: dodge,
            aim_x: -1.0,
            aim_y: 0.0,
        },
    );
    submit(&mut w, p, CommandKind::SlotRelease { slot: dodge });
    assert_eq!(aura_ticks(&mut w, d, 3), [1, 0, 0]);
}

#[test]
fn a_dead_casters_aura_never_acts_again() {
    let (mut w, p, d) = aura_world();
    w.despawn(p);
    assert_eq!(aura_ticks(&mut w, d, 3), [0, 0, 0]);
}

// --- P2.4 overflow-safe validation ---

#[test]
fn huge_lunge_ease_is_rejected_not_overflowed() {
    let bad = lunge(r#", "lunge_ease_in": 4294967295, "lunge_ease_out": 4294967295"#);
    assert!(pack_error(&bad).contains("ease"));
}
