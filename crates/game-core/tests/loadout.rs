//! M6 loadout tests: swapping, element orbs and the repeat hold mode.
//! Uses only the public command/event API, like the bridge.

use game_core::offer::OfferEnd;
use game_core::testing::{test_map_world, test_world};
use game_core::{Command, CommandKind, ElementId, EntityId, Event, Hit, Vec2, World};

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

// --- element orbs ---

fn kill(w: &mut World, by: EntityId, target: EntityId) {
    let team = w.entity(by).map(|e| e.team);
    w.deal_damage(Hit {
        target,
        amount: 1000,
        owner: by,
        owner_team: team,
        credited: by,
        meter: false,
    });
}

/// Kill a carrier at (x, y) and return its orb's serial.
fn drop_orb(w: &mut World, p: EntityId, name: &str, x: f32, y: f32) -> u32 {
    let c = spawn(w, name, x, y);
    kill(w, p, c);
    w.offers().last().unwrap().serial
}

fn carried(w: &World, p: EntityId) -> Vec<ElementId> {
    w.entity(p)
        .unwrap()
        .loadout
        .as_ref()
        .unwrap()
        .elements()
        .to_vec()
}

fn accept(w: &mut World, p: EntityId, serial: u32, replace: u8) {
    submit(w, p, CommandKind::AcceptOffer { serial, replace });
}

fn events(w: &mut World) -> Vec<Event> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev
}

#[test]
fn death_drops_an_orb() {
    let (mut w, p) = setup();
    let serial = drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
    let earth = el(&w, "earth");
    let pos = Vec2::new(540.0, 500.0);
    assert_eq!(w.offers().len(), 1);
    let o = w.offers()[0];
    assert_eq!((o.element, o.pos, o.remaining), (earth, pos, 1800));
    assert!(events(&mut w).contains(&Event::OfferDropped {
        serial,
        element: earth,
        pos
    }));
}

#[test]
fn non_damage_despawn_drops_nothing() {
    let (mut w, _) = setup();
    let c = spawn(&mut w, "carrier_earth", 540.0, 500.0);
    w.despawn(c);
    assert!(w.offers().is_empty());
}

#[test]
fn accept_replaces_in_place_and_keeps_the_active_index() {
    for (index, expected, in_hand) in [
        (0, ["earth", "fire"], "earth"),
        (1, ["water", "earth"], "water"),
    ] {
        let (mut w, p) = setup();
        let old = carried(&w, p)[index as usize];
        let serial = drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
        accept(&mut w, p, serial, index);
        w.step();
        assert_eq!(carried(&w, p), expected.map(|n| el(&w, n)));
        assert_eq!(active(&w, p), el(&w, in_hand));
        assert!(w.offers().is_empty());
        let element = el(&w, "earth");
        assert!(events(&mut w).contains(&Event::OfferEnded {
            serial,
            element,
            reason: OfferEnd::Taken,
            actor: p,
            replaced: Some(old),
        }));
    }
}

#[test]
fn ignored_offer_changes_nothing() {
    let (mut w, p) = setup();
    let before = carried(&w, p);
    drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
    steps(&mut w, 10);
    assert_eq!(carried(&w, p), before);
    assert_eq!(w.offers().len(), 1);
}

#[test]
fn refused_claims_change_nothing() {
    let (mut w, p) = setup();
    let before = carried(&w, p);
    let far = drop_orb(&mut w, p, "carrier_earth", 700.0, 500.0);
    let held = drop_orb(&mut w, p, "carrier_water", 530.0, 500.0);
    let near = drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
    for (serial, index) in [(far, 0), (held, 1), (near, 2), (999, 0)] {
        accept(&mut w, p, serial, index);
        w.step();
        assert_eq!(carried(&w, p), before, "claim ({serial}, {index})");
        assert_eq!(w.offers().len(), 3);
    }
    w.despawn(p);
    assert_eq!(w.eligible_offer(p), None);
    accept(&mut w, p, near, 0);
    w.step();
    assert_eq!(w.offers().len(), 3);
}

#[test]
fn one_element_loadout_only_replaces_index_zero() {
    let mut w = test_world();
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let water = el(&w, "water");
    w.set_loadout(p, &[water]);
    let serial = drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
    accept(&mut w, p, serial, 1);
    w.step();
    assert_eq!(carried(&w, p), [water]);
    accept(&mut w, p, serial, 0);
    w.step();
    assert_eq!(carried(&w, p), [el(&w, "earth")]);
}

#[test]
fn first_claim_wins() {
    let (mut w, a) = setup();
    let b = spawn(&mut w, "player", 580.0, 500.0);
    let els = [el(&w, "water"), el(&w, "fire")];
    w.set_loadout(b, &els);
    let serial = drop_orb(&mut w, a, "carrier_earth", 540.0, 500.0);
    accept(&mut w, b, serial, 0);
    accept(&mut w, a, serial, 0);
    w.step();
    assert_eq!(carried(&w, b), [el(&w, "earth"), el(&w, "fire")]);
    assert_eq!(carried(&w, a), els);
}

#[test]
fn expires_on_the_exact_tick() {
    let (mut w, p) = setup();
    let serial = drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
    steps(&mut w, 1799);
    assert_eq!(w.offers()[0].remaining, 1);
    events(&mut w);
    w.step();
    assert!(w.offers().is_empty());
    let element = el(&w, "earth");
    assert!(events(&mut w).contains(&Event::OfferEnded {
        serial,
        element,
        reason: OfferEnd::Expired,
        actor: EntityId::NONE,
        replaced: None,
    }));
}

#[test]
fn claim_on_the_last_tick_succeeds() {
    let (mut w, p) = setup();
    let serial = drop_orb(&mut w, p, "carrier_earth", 540.0, 500.0);
    steps(&mut w, 1799);
    accept(&mut w, p, serial, 0);
    w.step();
    assert_eq!(carried(&w, p)[0], el(&w, "earth"));
}

#[test]
fn cap_evicts_the_oldest() {
    let (mut w, p) = setup();
    let first = drop_orb(&mut w, p, "carrier_earth", 100.0, 100.0);
    for i in 1..9 {
        drop_orb(&mut w, p, "carrier_earth", 100.0 + 40.0 * i as f32, 100.0);
    }
    assert_eq!(w.offers().len(), 8);
    assert!(w.offers().iter().all(|o| o.serial != first));
    assert!(events(&mut w).iter().any(|e| matches!(
        *e,
        Event::OfferEnded { serial, reason: OfferEnd::Evicted, .. } if serial == first
    )));
}

#[test]
fn nearest_eligible_orb_wins_then_lowest_serial() {
    let (mut w, p) = setup();
    drop_orb(&mut w, p, "carrier_water", 505.0, 500.0); // carried: not eligible
    drop_orb(&mut w, p, "carrier_earth", 550.0, 500.0);
    let left = drop_orb(&mut w, p, "carrier_earth", 470.0, 500.0);
    drop_orb(&mut w, p, "carrier_earth", 530.0, 500.0); // same distance, newer
    assert_eq!(w.eligible_offer(p).map(|o| o.serial), Some(left));
}

#[test]
fn starting_an_encounter_clears_orbs() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    drop_orb(&mut w, p, "carrier_earth", 540.0, 800.0);
    let enc = w.pack().encounter("test_single").unwrap();
    assert!(w.start_encounter(enc, None));
    assert!(w.offers().is_empty());
}

#[test]
fn effects_survive_replacement() {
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
    let at = w.entity(p).unwrap().pos;
    let serial = drop_orb(&mut w, p, "carrier_earth", at.x + 40.0, at.y);
    accept(&mut w, p, serial, 1);
    w.step();
    assert_eq!(carried(&w, p), [el(&w, "water"), el(&w, "earth")]);
    assert_eq!(placed(&w), before);
}

#[test]
fn orbs_are_hashed_and_replay() {
    let run = |x: f32, claim: bool| {
        let (mut w, p) = setup();
        let serial = drop_orb(&mut w, p, "carrier_earth", x, 500.0);
        cycle(&mut w, p);
        if claim {
            accept(&mut w, p, serial, 0);
        }
        steps(&mut w, 5);
        w.state_hash()
    };
    assert_eq!(run(540.0, true), run(540.0, true));
    assert_ne!(run(540.0, true), run(540.0, false));
    assert_ne!(
        run(540.0, false),
        run(541.0, false),
        "orb position is state"
    );
}

// --- repeat hold mode ---

/// Player carrying Water in a world with the given hold mode (0 Heavy, 1 Repeat).
fn hold_setup(mode: u8) -> (World, EntityId) {
    let mut w = test_world().with_strike_hold(mode);
    let p = spawn(&mut w, "player", 500.0, 500.0);
    let els = [el(&w, "water"), el(&w, "fire")];
    w.set_loadout(p, &els);
    (w, p)
}

/// (tick, action) starts over 120 ticks, calling `input` before every step.
fn starts_over(w: &mut World, p: EntityId, input: impl Fn(&mut World)) -> Vec<(u32, String)> {
    let mut out = Vec::new();
    for tick in 0..120 {
        input(w);
        w.step();
        out.extend(started(w, p).into_iter().map(|a| (tick, a)));
    }
    out
}

#[test]
fn repeat_matches_fastest_tapping() {
    let (mut held, p) = hold_setup(1);
    hold_press(&mut held, p, "strike");
    let repeated = starts_over(&mut held, p, |_| {});

    let (mut tapped, q) = hold_setup(0);
    let tapping = starts_over(&mut tapped, q, |w| press(w, q, "strike"));

    assert_eq!(repeated, tapping);
    assert!(repeated.len() > 5, "{repeated:?}");
    assert!(repeated.iter().all(|(_, a)| !a.contains("heavy")));
}

#[test]
fn repeat_stops_on_release_and_clear_input() {
    for clear in [false, true] {
        let (mut w, p) = hold_setup(1);
        hold_press(&mut w, p, "strike");
        steps(&mut w, 3);
        assert_eq!(started(&mut w, p), ["strike_water"]);
        if clear {
            submit(&mut w, p, CommandKind::ClearInput);
        } else {
            release(&mut w, p, "strike");
        }
        steps(&mut w, 60);
        assert!(started(&mut w, p).is_empty(), "clear = {clear}");
    }
}

#[test]
fn repeat_keeps_a_buffered_dodge() {
    let (mut w, p) = hold_setup(1);
    hold_press(&mut w, p, "strike");
    steps(&mut w, 3);
    started(&mut w, p);
    press(&mut w, p, "dodge");
    steps(&mut w, 60);
    let after = started(&mut w, p);
    assert_eq!(after[0], "dodge");
    assert!(after[1].starts_with("strike"), "{after:?}");
}

#[test]
fn repeat_uses_the_latest_drag_aim() {
    let (mut w, p) = hold_setup(1);
    hold_press(&mut w, p, "strike");
    steps(&mut w, 18); // into strike_2's recovery, which only dodge may cancel
    assert_eq!(started(&mut w, p), ["strike_water", "strike_2"]);
    let slot = w.pack().slot("strike").unwrap();
    submit(
        &mut w,
        p,
        CommandKind::SlotAim {
            slot,
            aim_x: 0.0,
            aim_y: 1.0,
        },
    );
    steps(&mut w, 12);
    assert_eq!(started(&mut w, p), ["strike_water"]);
    let cur = w.entity(p).unwrap().actions.as_ref().unwrap();
    let aim = cur.current.as_ref().unwrap().aim;
    assert!((aim - Vec2::new(0.0, 1.0)).length() < 1e-5, "{aim:?}");
}

#[test]
fn heavy_mode_is_unchanged() {
    let (mut w, p) = hold_setup(0);
    hold_press(&mut w, p, "strike");
    steps(&mut w, 13);
    assert_eq!(started(&mut w, p), ["strike_water", "heavy_water"]);
}

#[test]
fn hold_mode_is_hashed() {
    assert_ne!(
        test_world().state_hash(),
        test_world().with_strike_hold(1).state_hash()
    );
    let run = || {
        let (mut w, p) = hold_setup(1);
        hold_press(&mut w, p, "strike");
        steps(&mut w, 40);
        w.state_hash()
    };
    assert_eq!(run(), run());
}

// --- held aim ownership (evidence: overlapping input and release orders) ---

fn aim(w: &mut World, p: EntityId, slot: &str, x: f32, y: f32) {
    let slot = w.pack().slot(slot).unwrap();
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

fn held_aim(w: &World, p: EntityId) -> Vec2 {
    w.entity(p).unwrap().actions.as_ref().unwrap().held_aim
}

#[test]
fn a_late_aim_after_release_does_not_reach_the_next_hold() {
    let (mut w, p) = hold_setup(1);
    hold_press(&mut w, p, "strike");
    w.step();
    release(&mut w, p, "strike");
    aim(&mut w, p, "strike", 0.0, 1.0);
    w.step();
    hold_press(&mut w, p, "strike");
    w.step();
    assert_eq!(held_aim(&w, p), Vec2::ZERO);
}

#[test]
fn clear_input_mid_drag_stops_repeats_and_the_next_press_resets_the_aim() {
    let (mut w, p) = hold_setup(1);
    hold_press(&mut w, p, "strike");
    aim(&mut w, p, "strike", 0.0, 1.0);
    w.step();
    submit(&mut w, p, CommandKind::ClearInput);
    w.step();
    started(&mut w, p);
    steps(&mut w, 60);
    assert!(started(&mut w, p).is_empty());
    hold_press(&mut w, p, "strike");
    w.step();
    assert_eq!(held_aim(&w, p), Vec2::ZERO);
}

#[test]
fn another_slots_aim_leaves_the_held_aim_alone() {
    let (mut w, p) = hold_setup(1);
    hold_press(&mut w, p, "strike");
    aim(&mut w, p, "strike", 1.0, 0.0);
    w.step();
    for slot in ["dodge", "control", "manipulate", "ultimate"] {
        aim(&mut w, p, slot, 0.0, 1.0);
    }
    w.step();
    assert_eq!(held_aim(&w, p), Vec2::new(1.0, 0.0));
}

#[test]
fn releasing_strike_while_dodge_stays_held_stops_strike_repeats() {
    let (mut w, p) = hold_setup(1);
    hold_press(&mut w, p, "strike");
    hold_press(&mut w, p, "dodge");
    steps(&mut w, 3);
    release(&mut w, p, "strike");
    w.step();
    started(&mut w, p);
    steps(&mut w, 90);
    assert!(started(&mut w, p).iter().all(|a| !a.starts_with("strike")));
}

// --- swap counting and the orb reset boundary ---

#[test]
fn only_swaps_that_change_the_element_are_counted() {
    let (mut w, p) = setup();
    let single = spawn(&mut w, "player", 200.0, 200.0);
    let water = el(&w, "water");
    w.set_loadout(single, &[water]);
    cycle(&mut w, p);
    cycle(&mut w, p);
    w.step();
    assert_eq!(w.diagnostics.swaps, 2, "both flips of one tick");
    submit(&mut w, p, CommandKind::SelectElement { index: 0 }); // already active
    submit(&mut w, p, CommandKind::SelectElement { index: 9 }); // no such element
    cycle(&mut w, single); // nothing to switch to
    cycle(&mut w, EntityId::NONE);
    w.step();
    assert_eq!(w.diagnostics.swaps, 2);
    submit(&mut w, p, CommandKind::SelectElement { index: 1 });
    w.step();
    assert_eq!(w.diagnostics.swaps, 3);
}

#[test]
fn an_encounter_start_clears_orbs_silently_and_keeps_serials_unique() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    let water = el(&w, "water");
    w.set_loadout(p, &[water]);
    let old = drop_orb(&mut w, p, "carrier_earth", 540.0, 800.0);
    events(&mut w);
    let enc = w.pack().encounter("test_single").unwrap();
    assert!(w.start_encounter(enc, None));
    assert!(w.offers().is_empty());
    assert!(!events(&mut w)
        .iter()
        .any(|e| matches!(e, Event::OfferEnded { .. })));
    let new = drop_orb(&mut w, p, "carrier_earth", 540.0, 800.0);
    assert!(new > old);
    accept(&mut w, p, old, 0);
    w.step();
    assert_eq!(
        carried(&w, p),
        [water],
        "a claim on a cleared orb is refused"
    );
}
