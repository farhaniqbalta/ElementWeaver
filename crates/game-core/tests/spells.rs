//! M6.5a: spell slots, charge actions and the first spells, on the shipped pack.
//! Spec: docs/superpowers/specs/2026-12-19-spell-slots-design.md.

use game_core::{Command, CommandKind, EntityId, Event, Pack, Vec2, World, WorldConfig};
use std::sync::Arc;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const AT: Vec2 = Vec2::new(600.0, 700.0);

/// An open field (no map), the player at `AT` carrying `elements`.
fn world_with(elements: &[&str]) -> (World, EntityId) {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let cfg = WorldConfig {
        width: 2000.0,
        height: 1400.0,
        ..WorldConfig::default()
    };
    let mut w = World::new(cfg, pack.clone());
    let p = w.spawn_actor(pack.archetype("player").unwrap(), AT);
    let els: Vec<_> = elements.iter().map(|e| pack.element(e).unwrap()).collect();
    w.set_loadout(p, &els);
    (w, p)
}

fn world() -> (World, EntityId) {
    world_with(&["fire", "water"])
}

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn equip(w: &mut World, p: EntityId, slot: &str, action: &str) {
    let slot = w.pack().slot(slot).unwrap();
    let action = w.pack().action(action).unwrap();
    cmd(w, p, CommandKind::EquipSpell { slot, action });
}

fn bound(w: &World, p: EntityId, slot: &str) -> String {
    let slot = w.pack().slot(slot).unwrap();
    let a = w.slot_variant(p, slot).unwrap();
    w.pack().action_def(a).unwrap().name.clone()
}

fn cooldown(w: &World, p: EntityId, slot: &str) -> u64 {
    w.slot_cooldown(p, w.pack().slot(slot).unwrap())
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

fn steps(w: &mut World, n: u32) {
    for _ in 0..n {
        w.step();
    }
}

/// Step `n` ticks; the names of the actions `p` started.
fn starts(w: &mut World, p: EntityId, n: u32) -> Vec<String> {
    let mut events = Vec::new();
    w.drain_events(&mut events);
    events.clear();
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

// --- Task 1: slot table and EquipSpell ---

#[test]
fn equip_binds_a_slot() {
    let (mut w, p) = world();
    equip(&mut w, p, "control", "water_surge");
    steps(&mut w, 1);
    assert_eq!(bound(&w, p, "control"), "water_surge");
}

#[test]
fn invalid_equip_is_ignored() {
    let (mut w, p) = world();
    let before = bound(&w, p, "control");
    let ranged = bound(&w, p, "ranged");
    let surge = w.pack().action("water_surge").unwrap();
    let slot = w.pack().slot("control").unwrap();
    let ranged_slot = w.pack().slot("ranged").unwrap();
    cmd(
        &mut w,
        p,
        CommandKind::EquipSpell {
            slot: game_core::action::SlotId(99),
            action: surge,
        },
    );
    cmd(
        &mut w,
        p,
        CommandKind::EquipSpell {
            slot: ranged_slot,
            action: surge,
        },
    );
    cmd(
        &mut w,
        p,
        CommandKind::EquipSpell {
            slot,
            action: game_core::ActionId(9999),
        },
    );
    steps(&mut w, 1);
    assert_eq!(bound(&w, p, "control"), before);
    assert_eq!(bound(&w, p, "ranged"), ranged);
}

#[test]
fn element_swap_keeps_spells() {
    let (mut w, p) = world();
    equip(&mut w, p, "ultimate", "earth_fault");
    steps(&mut w, 1);
    cmd(&mut w, p, CommandKind::CycleElement);
    steps(&mut w, 2);
    assert_eq!(bound(&w, p, "ultimate"), "earth_fault");
}

#[test]
fn same_action_in_two_slots_shares_cooldown() {
    let (mut w, p) = world();
    equip(&mut w, p, "control", "earth_fault");
    equip(&mut w, p, "ultimate", "earth_fault");
    steps(&mut w, 1);
    press(&mut w, p, "control");
    release(&mut w, p, "control");
    let started = starts(&mut w, p, 3);
    assert_eq!(started, ["earth_fault"]);
    assert!(cooldown(&w, p, "ultimate") > 0);
}

#[test]
fn equip_changes_the_state_hash() {
    let run = |equip_it: bool| {
        let (mut w, p) = world();
        if equip_it {
            equip(&mut w, p, "control", "earth_fault");
        }
        steps(&mut w, 2);
        w.state_hash()
    };
    assert_ne!(run(true), run(false));
    assert_eq!(run(true), run(true));
}

// --- Task 2: charge actions and Water Sphere ---

fn dummy(w: &mut World, x: f32, y: f32) -> EntityId {
    let a = w.pack().archetype("dummy").unwrap();
    w.spawn_actor(a, AT + Vec2::new(x, y))
}

fn hp(w: &World, e: EntityId) -> i32 {
    w.entity(e).map_or(0, |e| e.health)
}

fn current(w: &World, p: EntityId) -> Option<String> {
    let id = w.entity(p)?.actions.as_ref()?.current.as_ref()?.action;
    Some(w.pack().action_def(id)?.name.clone())
}

fn fields_named(w: &World, name: &str) -> usize {
    let def = w.pack().phenomenon(name).unwrap();
    w.fields().iter().filter(|(_, f)| f.def == def).count()
}

/// Water Sphere on Control, ready to charge.
fn sphere_world() -> (World, EntityId) {
    let (mut w, p) = world();
    equip(&mut w, p, "control", "water_sphere");
    steps(&mut w, 1);
    (w, p)
}

/// Hold Control for `ticks`, release; the actions started over the next 10 ticks.
fn charge_for(w: &mut World, p: EntityId, ticks: u32) -> Vec<String> {
    press(w, p, "control");
    let mut s = starts(w, p, ticks);
    release(w, p, "control");
    s.extend(starts(w, p, 10));
    s
}

#[test]
fn tap_casts_level_1() {
    let (mut w, p) = sphere_world();
    press(&mut w, p, "control");
    release(&mut w, p, "control");
    let s = starts(&mut w, p, 3);
    assert!(s.contains(&"water_sphere_1".to_string()), "{s:?}");
}

#[test]
fn holding_longer_casts_higher_levels() {
    for (ticks, level) in [(90, "water_sphere_2"), (180, "water_sphere_3")] {
        let (mut w, p) = sphere_world();
        let s = charge_for(&mut w, p, ticks);
        assert_eq!(s.last().map(String::as_str), Some(level), "{ticks}: {s:?}");
    }
}

#[test]
fn charge_never_ends_while_held() {
    let (mut w, p) = sphere_world();
    press(&mut w, p, "control");
    steps(&mut w, 1000);
    assert_eq!(current(&w, p).as_deref(), Some("water_sphere"));
}

#[test]
fn cooldown_starts_at_cast() {
    let (mut w, p) = sphere_world();
    press(&mut w, p, "control");
    steps(&mut w, 30);
    assert_eq!(cooldown(&w, p, "control"), 0, "charging costs nothing yet");
    release(&mut w, p, "control");
    steps(&mut w, 2);
    assert!(cooldown(&w, p, "control") > 400);
}

#[test]
fn dodge_cancels_charge_without_cooldown() {
    let (mut w, p) = sphere_world();
    press(&mut w, p, "control");
    steps(&mut w, 30);
    press(&mut w, p, "dodge");
    release(&mut w, p, "dodge");
    let s = starts(&mut w, p, 2);
    release(&mut w, p, "control");
    let after = starts(&mut w, p, 10);
    assert_eq!(s, ["dodge"]);
    assert!(after.is_empty(), "{after:?}");
    assert_eq!(cooldown(&w, p, "control"), 0);
}

#[test]
fn clear_input_cancels_charge() {
    let (mut w, p) = sphere_world();
    press(&mut w, p, "control");
    steps(&mut w, 30);
    cmd(&mut w, p, CommandKind::ClearInput);
    let s = starts(&mut w, p, 10);
    assert!(s.is_empty(), "{s:?}");
    assert_eq!(current(&w, p), None);
    assert_eq!(cooldown(&w, p, "control"), 0);
}

#[test]
fn charging_moves_at_40_percent() {
    let (mut w, p) = sphere_world();
    cmd(&mut w, p, CommandKind::Move { x: 1.0, y: 0.0 });
    press(&mut w, p, "control");
    steps(&mut w, 60);
    let x0 = w.entity(p).unwrap().pos.x;
    steps(&mut w, 60);
    let moved = w.entity(p).unwrap().pos.x - x0;
    assert!((moved - 120.0).abs() < 6.0, "moved {moved} in 1 s");
}

#[test]
fn sphere_ring_hits_and_leaves_wet_ground() {
    let (mut w, p) = sphere_world();
    let d = dummy(&mut w, 150.0, 0.0);
    let full = hp(&w, d);
    press_at(&mut w, p, "control", Vec2::new(150.0 / 360.0, 0.0));
    release(&mut w, p, "control");
    steps(&mut w, 60);
    assert_eq!(full - hp(&w, d), 20);
    assert_eq!(fields_named(&w, "wet_ground"), 1);
}

#[test]
fn equip_mid_charge_keeps_running_charge() {
    let (mut w, p) = sphere_world();
    press(&mut w, p, "control");
    steps(&mut w, 10);
    equip(&mut w, p, "control", "earth_fault");
    steps(&mut w, 1);
    release(&mut w, p, "control");
    let s = starts(&mut w, p, 60);
    assert_eq!(s, ["water_sphere_1"]);
    press(&mut w, p, "control");
    release(&mut w, p, "control");
    let s = starts(&mut w, p, 3);
    assert_eq!(s, ["earth_fault"]);
}

// --- Task 3: Void and Lightning ---

/// Void, Water Sphere and Lightning on Control, Manipulate and Ultimate.
fn spell_world(elements: &[&str]) -> (World, EntityId) {
    let (mut w, p) = world_with(elements);
    equip(&mut w, p, "control", "void");
    equip(&mut w, p, "manipulate", "water_sphere");
    equip(&mut w, p, "ultimate", "lightning");
    steps(&mut w, 1);
    (w, p)
}

fn swarm(w: &mut World, x: f32, y: f32) -> EntityId {
    let a = w.pack().archetype("swarm").unwrap();
    w.spawn_actor(a, AT + Vec2::new(x, y))
}

fn dist(w: &World, e: EntityId, to: Vec2) -> f32 {
    (w.entity(e).unwrap().pos - to).length()
}

/// The first live field named `name`.
fn field_pos(w: &World, name: &str) -> Option<Vec2> {
    let def = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .find(|(_, f)| f.def == def)
        .map(|(_, f)| f.pos)
}

/// Cast the spell on `slot` at `AT` + (x, 0) with a manual aim (point range `range`).
fn cast_at(w: &mut World, p: EntityId, slot: &str, x: f32, range: f32) {
    press_at(w, p, slot, Vec2::new(x / range, 0.0));
    release(w, p, slot);
}

#[test]
fn void_pulls_then_collapses() {
    let (mut w, p) = spell_world(&["fire", "water"]);
    // Beyond the swarm: walking to the player takes it away from the void.
    let at = AT + Vec2::new(340.0, 0.0);
    let s = swarm(&mut w, 200.0, 0.0);
    let start = dist(&w, s, at);
    cast_at(&mut w, p, "control", 340.0, 360.0);
    steps(&mut w, 100);
    assert!(field_pos(&w, "void").is_some(), "the void opened");
    assert!(
        dist(&w, s, at) < start,
        "pulled in: {} -> {}",
        start,
        dist(&w, s, at)
    );
    steps(&mut w, 130); // cast 26 + void 186: the clap lands about tick 213
    assert_eq!(hp(&w, s), 48 - 40);
}

#[test]
fn void_drags_a_heat_patch() {
    let (mut w, p) = spell_world(&["fire", "water"]);
    let at = AT + Vec2::new(300.0, 0.0);
    let def = w.pack().phenomenon("heat_patch").unwrap();
    let o = game_core::field::Origin::ENVIRONMENT;
    w.spawn_field(def, at + Vec2::new(0.0, 120.0), o).unwrap();
    cast_at(&mut w, p, "control", 300.0, 360.0);
    steps(&mut w, 80);
    let d = (field_pos(&w, "heat_patch").unwrap() - at).length();
    assert!(d < 100.0, "heat patch at {d} px from the void");
}

#[test]
fn lightning_tap_hits_the_target() {
    let (mut w, p) = spell_world(&["fire", "water"]);
    let d = dummy(&mut w, 200.0, 0.0);
    press(&mut w, p, "ultimate");
    release(&mut w, p, "ultimate");
    steps(&mut w, 30);
    assert_eq!(200 - hp(&w, d), 25);
    assert_eq!(fields_named(&w, "scorch_1"), 1);
}

#[test]
fn lightning_on_wet_ground_makes_steam() {
    let (mut w, p) = spell_world(&["fire", "water"]);
    cast_at(&mut w, p, "manipulate", 200.0, 360.0);
    steps(&mut w, 60);
    assert_eq!(fields_named(&w, "wet_ground"), 1);
    cast_at(&mut w, p, "ultimate", 200.0, 420.0);
    steps(&mut w, 40);
    assert!(
        fields_named(&w, "steam") > 0,
        "steam from scorch on wet ground"
    );
}

#[test]
fn lightning_on_a_fault_line_makes_magma() {
    let (mut w, p) = spell_world(&["earth", "fire"]);
    equip(&mut w, p, "manipulate", "manipulate_placeholder");
    steps(&mut w, 1);
    cast_at(&mut w, p, "manipulate", 200.0, 280.0);
    steps(&mut w, 20); // a fault line lives 45 ticks
    assert_eq!(fields_named(&w, "fault_line"), 1);
    let at = field_pos(&w, "fault_line").unwrap() - AT;
    while current(&w, p).is_some() {
        steps(&mut w, 1); // Fault's recovery takes no other press
    }
    cast_at(&mut w, p, "ultimate", at.x, 420.0);
    steps(&mut w, 25);
    assert_eq!(fields_named(&w, "magma_seam"), 1);
}

// --- Task 4: default loadout, old moves ---

#[test]
fn default_loadout_is_void_sphere_lightning() {
    let (w, p) = world();
    let got = ["control", "manipulate", "ultimate"].map(|s| bound(&w, p, s));
    assert_eq!(got, ["void", "water_sphere", "lightning"]);
}

#[test]
fn old_move_follows_element() {
    let (mut w, p) = world_with(&["earth", "fire"]);
    game_core::testing::equip_old_moves(&mut w, p);
    assert_eq!(bound(&w, p, "manipulate"), "earth_fault");
    assert_eq!(bound(&w, p, "control"), "earth_shock");
    assert_eq!(bound(&w, p, "ultimate"), "ult_earth");
}

#[test]
fn manipulate_preview_follows_the_equipped_move() {
    let (mut w, p) = world();
    let slot = w.pack().slot("manipulate").unwrap();
    assert!(
        w.preview_manipulate(p, slot, Vec2::ZERO).is_none(),
        "Water Sphere is no Manipulate"
    );
    game_core::testing::equip_old_moves(&mut w, p);
    assert!(
        w.preview_manipulate(p, slot, Vec2::ZERO).is_some(),
        "Fire Vent previews"
    );
}

// --- M6.5b: the lab's timings ---

#[test]
fn lab_timings() {
    let (w, _) = world();
    let pack = w.pack();
    let act = |n: &str| pack.action_def(pack.action(n).unwrap()).unwrap();
    let life = |n: &str| {
        pack.phenomenon_def(pack.phenomenon(n).unwrap())
            .unwrap()
            .lifetime
    };
    assert_eq!(act("void").windup, 26);
    assert_eq!(life("void"), 186);
    let levels = &act("lightning").charge.as_ref().unwrap().levels;
    let ids: Vec<_> = ["lightning_1", "lightning_2", "lightning_3"]
        .map(|n| pack.action(n).unwrap())
        .into();
    assert_eq!(levels, &vec![(0, ids[0]), (120, ids[1]), (190, ids[2])]);
    assert_eq!(act("lightning_1").windup, 10);
    assert_eq!(
        [
            "water_sphere_fly_1",
            "water_sphere_fly_2",
            "water_sphere_fly_3"
        ]
        .map(life),
        [38, 46, 56]
    );
    assert_eq!(life("lightning_fly_3"), 9);
}

#[test]
fn lightning_hold_190_casts_level_3() {
    for (ticks, level) in [(189, "lightning_2"), (190, "lightning_3")] {
        let (mut w, p) = world();
        equip(&mut w, p, "control", "lightning");
        steps(&mut w, 1);
        let s = charge_for(&mut w, p, ticks);
        assert_eq!(s.last().map(String::as_str), Some(level), "{ticks}: {s:?}");
    }
}

// ---------------------------------------------------------------- M6.5d: a field's hold

/// The shipped pack plus a field `test_hold` that holds for `until` ticks over 600 px, spreading in 50,
/// with a 5-damage burst at 40; and a world with the player at `AT`, the field spawned on it by the player.
fn hold_world(until: u32, lifetime: u32) -> (World, EntityId, EntityId) {
    hold_world_power(until, lifetime, 1.0)
}

fn hold_world_power(until: u32, lifetime: u32, power: f32) -> (World, EntityId, EntityId) {
    let mut json: serde_json::Value = serde_json::from_str(SHIPPED).unwrap();
    json["phenomena"].as_array_mut().unwrap().push(serde_json::json!({
        "id": "test_hold", "shape": { "circle": { "radius": 20 } }, "lifetime": lifetime,
        "hold": { "until": until, "spread": 50, "radius": 600, "power": power },
        "emit": [ { "every": 1000, "start": 40, "at": [[0, 0]], "burst": { "radius": 600, "damage": 5, "impulse": 0 } } ] }));
    let pack = Arc::new(Pack::from_json(&json.to_string()).unwrap());
    let cfg = WorldConfig {
        width: 2000.0,
        height: 1400.0,
        ..WorldConfig::default()
    };
    let mut w = World::new(cfg, pack.clone());
    let p = w.spawn_actor(pack.archetype("player").unwrap(), AT);
    let def = pack.phenomenon("test_hold").unwrap();
    let team = w.entity(p).unwrap().team;
    let origin = game_core::field::Origin {
        owner: p,
        owner_team: Some(team),
        credited: p,
        lineage: 0,
    };
    let f = w.spawn_field(def, AT, origin).unwrap();
    let _ = f;
    (w, p, p)
}

fn pos(w: &World, e: EntityId) -> Vec2 {
    w.entity(e).unwrap().pos
}

#[test]
fn hold_spreads_and_holds_until() {
    let (mut w, _, _) = hold_world(100, 100);
    let near = swarm(&mut w, 100.0, 0.0);
    let far = swarm(&mut w, 500.0, 0.0);
    steps(&mut w, 10); // radius 120: the near one is held, the far one walks in
    let (n0, f0) = (pos(&w, near), pos(&w, far));
    steps(&mut w, 1);
    assert_eq!(pos(&w, near), n0, "the near enemy is held at age 10");
    assert_ne!(
        pos(&w, far),
        f0,
        "the far enemy walks until the ice reaches it"
    );
    steps(&mut w, 50); // age 61: radius 600
    let (n1, f1) = (pos(&w, near), pos(&w, far));
    steps(&mut w, 10);
    assert_eq!((pos(&w, near), pos(&w, far)), (n1, f1), "both held");
    steps(&mut w, 35); // past 100
    let (n2, f2) = (pos(&w, near), pos(&w, far));
    steps(&mut w, 5);
    assert!(
        pos(&w, near) != n2 || pos(&w, far) != f2,
        "they move again after the hold"
    );
}

#[test]
fn hold_follows_the_front_curve() {
    // power 1.3: at age 25 the radius is 600 x 0.5^1.3 = 244 px, behind a linear front (300 px).
    let (mut w, _, _) = hold_world_power(100, 100, 1.3);
    steps(&mut w, 24); // spawned just before the check, so they don't walk across the gap
    let ahead = swarm(&mut w, 0.0, 275.0);
    let behind = swarm(&mut w, 0.0, -200.0);
    steps(&mut w, 1);
    assert!(
        w.entity(behind).unwrap().hitstop > 0,
        "inside the curved front"
    );
    assert_eq!(
        w.entity(ahead).unwrap().hitstop,
        0,
        "ahead of the curved front, though a linear one has passed it"
    );
}

#[test]
fn hold_ignores_own_team() {
    let (mut w, p, _) = hold_world(100, 100);
    steps(&mut w, 20);
    assert_eq!(w.entity(p).unwrap().hitstop, 0, "the caster is never held");
}

#[test]
fn hold_takes_late_arrivals() {
    let (mut w, _, _) = hold_world(100, 100);
    steps(&mut w, 70);
    let late = swarm(&mut w, 200.0, 0.0);
    steps(&mut w, 2);
    let at = pos(&w, late);
    steps(&mut w, 20);
    assert_eq!(pos(&w, late), at, "an enemy arriving at age 70 is held too");
}

#[test]
fn held_enemy_takes_burst_damage() {
    let (mut w, _, _) = hold_world(100, 100);
    let s = swarm(&mut w, 100.0, 0.0);
    let full = hp(&w, s);
    steps(&mut w, 45);
    assert_eq!(
        hp(&w, s),
        full - 5,
        "the burst at 40 lands on the held enemy"
    );
}

#[test]
fn hold_validated() {
    for hold in [
        serde_json::json!({ "until": 200, "spread": 50, "radius": 600 }),
        serde_json::json!({ "until": 50, "spread": 0, "radius": 600 }),
    ] {
        let mut json: serde_json::Value = serde_json::from_str(SHIPPED).unwrap();
        json["phenomena"].as_array_mut().unwrap().push(serde_json::json!({
            "id": "bad_hold", "shape": { "circle": { "radius": 20 } }, "lifetime": 100, "hold": hold }));
        assert!(
            Pack::from_json(&json.to_string()).is_err(),
            "{hold} must be refused"
        );
    }
}

// ---------------------------------------------------------------- M6.5d: the five new spells

/// The player with `action` on control, swarms where asked.
fn new_spell_world(action: &str) -> (World, EntityId) {
    let (mut w, p) = world_with(&["fire", "water"]);
    equip(&mut w, p, "control", action);
    steps(&mut w, 1);
    (w, p)
}

fn emit_starts(w: &World, field: &str) -> Vec<u32> {
    let d = w
        .pack()
        .phenomenon_def(w.pack().phenomenon(field).unwrap())
        .unwrap();
    d.emit.iter().map(|e| e.start).collect()
}

#[test]
fn new_spells_lab_timings() {
    let (w, _) = new_spell_world("void");
    let pack = w.pack();
    let windup = |a: &str| pack.action_def(pack.action(a).unwrap()).unwrap().windup;
    let cooldown = |a: &str| pack.action_def(pack.action(a).unwrap()).unwrap().cooldown;
    let life = |f: &str| {
        pack.phenomenon_def(pack.phenomenon(f).unwrap())
            .unwrap()
            .lifetime
    };
    // Absolute Zero (lab ticks from the cast): the slam at 44, the shatter at 144, the snow to 444; the field
    // spawns at the slam, so the shatter is at field age 100 and the hold ends at 400. The front runs as the lab's.
    assert_eq!(
        (windup("absolute_zero"), cooldown("absolute_zero")),
        (44, 900)
    );
    assert_eq!(life("absolute_zero"), 400);
    assert!(emit_starts(&w, "absolute_zero").contains(&100));
    let hold = pack
        .phenomenon_def(pack.phenomenon("absolute_zero").unwrap())
        .unwrap()
        .hold
        .unwrap();
    assert_eq!(
        (hold.until, hold.spread, hold.radius, hold.power),
        (400, 50, 1280.0, 1.3)
    );
    // Pressure Beam: ignition at 92, the eruption 96 later (188).
    assert_eq!(
        (windup("pressure_beam"), cooldown("pressure_beam")),
        (92, 600)
    );
    assert!(emit_starts(&w, "pressure_beam_line").contains(&96));
    // Fire Meteor: 34 + 166 = the lab's BOOM at 200.
    assert_eq!((windup("fire_meteor"), cooldown("fire_meteor")), (34, 720));
    assert!(emit_starts(&w, "fire_meteor_fall").contains(&166));
    // Star Pillar: 58 + 134 = the lab's ERUPT at 192.
    assert_eq!((windup("star_pillar"), cooldown("star_pillar")), (58, 600));
    assert!(emit_starts(&w, "star_pillar_star").contains(&134));
    // Gathering Boulder: hitch 12 then a fall of 12.
    assert_eq!(cooldown("boulder"), 480);
    for n in 1..=3 {
        assert_eq!(windup(&format!("boulder_{n}")), 12);
        assert!(emit_starts(&w, &format!("boulder_drop_{n}")).contains(&12));
    }
}

#[test]
fn meteor_lands_at_200() {
    let (mut w, p) = new_spell_world("fire_meteor");
    let s = swarm(&mut w, 200.0, 0.0);
    let full = hp(&w, s);
    cast_at(&mut w, p, "control", 200.0, 420.0);
    steps(&mut w, 198);
    assert_eq!(hp(&w, s), full, "nothing before the strike");
    steps(&mut w, 4);
    assert!(
        hp(&w, s) <= full - 70 || hp(&w, s) <= 0,
        "the meteor lands about tick 200"
    );
}

#[test]
fn boulder_hold_190_casts_level_3() {
    let (mut w, p) = new_spell_world("boulder");
    press_at(&mut w, p, "control", Vec2::new(0.5, 0.0));
    steps(&mut w, 195);
    release(&mut w, p, "control");
    assert!(starts(&mut w, p, 3).contains(&"boulder_3".to_string()));
}

#[test]
fn absolute_zero_holds_and_shatters() {
    let (mut w, p) = new_spell_world("absolute_zero");
    let s = swarm(&mut w, 300.0, 0.0);
    let full = hp(&w, s);
    press(&mut w, p, "control");
    release(&mut w, p, "control");
    steps(&mut w, 44 + 20); // the ice reaches 300 px about 16 ticks after the slam
    let at = pos(&w, s);
    steps(&mut w, 60);
    assert_eq!(pos(&w, s), at, "held in the ice");
    assert_eq!(hp(&w, s), full, "no damage before the shatter");
    steps(&mut w, 30); // past the lab's shatter at 144
    assert_eq!(hp(&w, s), full - 30, "the shatter");
}

#[test]
fn beam_hits_each_enemy_once() {
    // The eruption's points overlap (76 px apart, radius 109) and the cut's may too: each
    // field hurts a target once, so an enemy on the line takes 45, plus 10 if the cut found it.
    let (mut w, p) = new_spell_world("pressure_beam");
    let ds: Vec<EntityId> = [150.0, 300.0, 450.0]
        .iter()
        .map(|&x| dummy(&mut w, x, 0.0))
        .collect();
    let full: Vec<i32> = ds.iter().map(|&d| hp(&w, d)).collect();
    press_at(&mut w, p, "control", Vec2::new(1.0, 0.0));
    release(&mut w, p, "control");
    steps(&mut w, 400);
    for (i, &d) in ds.iter().enumerate() {
        let lost = full[i] - hp(&w, d);
        assert!(lost == 45 || lost == 55, "dummy {i} lost {lost}");
    }
}

#[test]
fn held_attacker_hits_nothing() {
    // Frozen mid-swing by an enemy-team hold, the player's active strike must not hit an
    // enemy that steps into it while the hold lasts (held enemies don't attack either).
    let (mut w, p) = new_spell_world("void");
    let far = dummy(&mut w, 1200.0, 500.0);
    let enemy_team = w.entity(far).unwrap().team;
    press_at(&mut w, p, "strike", Vec2::new(1.0, 0.0));
    release(&mut w, p, "strike");
    let windup = |w: &World| {
        let id = w
            .entity(p)
            .unwrap()
            .actions
            .as_ref()
            .unwrap()
            .current
            .as_ref()
            .map(|c| (c.action, c.t));
        id.map(|(a, t)| (w.pack().action_def(a).unwrap().windup, t))
    };
    for _ in 0..10 {
        if windup(&w).is_some_and(|(wu, t)| t >= wu) {
            break;
        }
        steps(&mut w, 1);
    }
    assert!(
        windup(&w).is_some_and(|(wu, t)| t >= wu),
        "the strike is active"
    );
    let def = w.pack().phenomenon("absolute_zero").unwrap();
    let origin = game_core::field::Origin {
        owner: far,
        owner_team: Some(enemy_team),
        credited: far,
        lineage: 0,
    };
    w.spawn_field(def, pos(&w, p), origin).unwrap();
    steps(&mut w, 2);
    assert!(w.entity(p).unwrap().hitstop > 0, "the player is held");
    let target = dummy(&mut w, 20.0, 0.0);
    let full = hp(&w, target);
    steps(&mut w, 30);
    assert_eq!(hp(&w, target), full, "a held strike hits nothing");
}
