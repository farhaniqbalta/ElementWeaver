//! M6 loadout tests: swapping, element orbs and the repeat hold mode.
//! Uses only the public command/event API, like the bridge.

use game_core::testing::test_world;
use game_core::{Command, CommandKind, ElementId, EntityId, Event, Vec2, World};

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

fn el(w: &World, name: &str) -> ElementId {
    w.pack().element(name).unwrap()
}

/// Player carrying Water (active) and Fire.
fn setup() -> (World, EntityId) {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let els = [el(&w, "water"), el(&w, "fire")];
    w.set_loadout(p, &els);
    (w, p)
}

fn active(w: &World, p: EntityId) -> ElementId {
    w.entity(p)
        .unwrap()
        .loadout
        .as_ref()
        .unwrap()
        .active()
        .unwrap()
}

/// Element bound to `p`'s running action.
fn bound(w: &World, p: EntityId) -> Option<ElementId> {
    w.entity(p)?.actions.as_ref()?.current.as_ref()?.element
}

fn cycle(w: &mut World, p: EntityId) {
    submit(w, p, CommandKind::CycleElement);
}

// --- swapping ---

#[test]
fn cycle_flips_and_two_in_one_tick_return() {
    let (mut w, p) = setup();
    cycle(&mut w, p);
    w.step();
    assert_eq!(active(&w, p), el(&w, "fire"));
    cycle(&mut w, p);
    cycle(&mut w, p);
    w.step();
    assert_eq!(active(&w, p), el(&w, "fire"));
}

#[test]
fn cycle_mid_attack_keeps_the_committed_element() {
    let (mut w, p) = setup();
    press(&mut w, p, "strike");
    w.step();
    cycle(&mut w, p);
    w.step();
    assert_eq!(bound(&w, p), Some(el(&w, "water")));
    assert_eq!(active(&w, p), el(&w, "fire"));
}

#[test]
fn buffered_press_after_swap_uses_the_new_element() {
    let (mut w, p) = setup();
    press(&mut w, p, "strike");
    steps(&mut w, 4);
    assert_eq!(started(&mut w, p), ["strike_water"]);
    press(&mut w, p, "strike");
    cycle(&mut w, p);
    steps(&mut w, 8);
    // The combo chain follows the base action across the swap.
    assert_eq!(started(&mut w, p), ["strike_2"]);
    assert_eq!(bound(&w, p), Some(el(&w, "fire")));
}

#[test]
fn swap_during_a_hold_gives_the_new_elements_heavy() {
    let (mut w, p) = setup();
    hold_press(&mut w, p, "strike");
    steps(&mut w, 5);
    cycle(&mut w, p);
    steps(&mut w, 9);
    // The test pack has no Fire heavy, so Fire gets the plain one.
    assert_eq!(started(&mut w, p), ["strike_water", "strike_heavy"]);
}

#[test]
fn cycle_is_allowed_during_dodge() {
    let (mut w, p) = setup();
    press(&mut w, p, "dodge");
    w.step();
    cycle(&mut w, p);
    w.step();
    assert_eq!(started(&mut w, p), ["dodge"]);
    assert_eq!(active(&w, p), el(&w, "fire"));
}

#[test]
fn cycle_on_dead_or_unarmed_actor_is_a_no_op() {
    let (mut w, p) = setup();
    let dummy = spawn(&mut w, "dummy", 800.0, 500.0);
    w.despawn(p);
    cycle(&mut w, p);
    cycle(&mut w, dummy);
    w.step();
    assert!(w.entity(dummy).unwrap().loadout.is_none());
}

#[test]
fn placed_effects_survive_swap_and_owner_death() {
    let (mut w, p) = setup();
    cycle(&mut w, p);
    press(&mut w, p, "control");
    steps(&mut w, 10);
    let placed = |w: &World| -> Vec<_> {
        w.fields()
            .iter()
            .map(|(_, f)| (f.def, f.owner, f.owner_team, f.credited))
            .collect()
    };
    let before = placed(&w);
    assert_eq!(before.len(), 1);
    assert_eq!(before[0].0, w.pack().phenomenon("heat_patch").unwrap());
    cycle(&mut w, p);
    w.step();
    w.despawn(p);
    w.step();
    assert_eq!(placed(&w), before);
}

#[test]
fn cycle_needs_two_elements() {
    let mut l = game_core::loadout::Loadout::new(2);
    assert!(!l.cycle());
    assert!(l.grant(ElementId(0)));
    assert!(!l.cycle());
    assert!(l.grant(ElementId(1)));
    assert!(l.cycle());
    assert_eq!(l.active(), Some(ElementId(1)));
}
