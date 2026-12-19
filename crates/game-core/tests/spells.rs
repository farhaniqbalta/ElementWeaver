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
    cmd(&mut w, p, CommandKind::EquipSpell { slot: game_core::action::SlotId(99), action: surge });
    cmd(&mut w, p, CommandKind::EquipSpell { slot: ranged_slot, action: surge });
    cmd(&mut w, p, CommandKind::EquipSpell { slot, action: game_core::ActionId(9999) });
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

