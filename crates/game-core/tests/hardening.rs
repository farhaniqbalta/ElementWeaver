//! M5 engineering hardening (post-merge review): reaction admission under saturation,
//! participant ordering, transform semantics, capacity, revalidation, pierce history.

use game_core::field::{FieldId, Origin};
use game_core::testing::{archetype, TEST_PACK_JSON};
use game_core::world::{Event, World};
use game_core::{EntityId, Pack, Vec2};
use std::sync::Arc;

const LAST_RULE: &str = r#"{ "id": "mud_trench", "priority": 10, "a": { "def": "fault_line" }, "b": { "tags_all": ["wet"], "tags_none": ["hot"] },
      "outputs": [ { "transform": { "who": "a", "into": "mud_trench" } }, { "consume": { "who": "b" } } ] }"#;

/// Test pack with extra bound rules (`"key": v, ...`) and extra reaction rules.
fn pack_with(rules: &str, reactions: &str) -> Arc<Pack> {
    let mut json = TEST_PACK_JSON.replacen(r#""rules": {"#, &format!(r#""rules": {{ {rules}"#), 1);
    if !reactions.is_empty() {
        assert!(json.contains(LAST_RULE));
        json = json.replacen(LAST_RULE, &format!("{LAST_RULE},\n{reactions}"), 1);
    }
    Arc::new(Pack::from_json(&json).unwrap_or_else(|e| panic!("{e:?}")))
}

fn world(pack: Arc<Pack>) -> World {
    World::from_map(pack, "test_arena", 3).unwrap()
}

fn owner(w: &mut World, x: f32, y: f32) -> (EntityId, Origin) {
    let a = archetype(w, "player");
    let p = w.spawn_actor(a, Vec2::new(x, y));
    let o = Origin {
        owner: p,
        owner_team: w.entity(p).map(|e| e.team),
        credited: p,
        lineage: 0,
    };
    (p, o)
}

fn put(w: &mut World, name: &str, x: f32, y: f32, o: Origin) -> FieldId {
    let def = w.pack().phenomenon(name).unwrap();
    w.spawn_field(def, Vec2::new(x, y), o).unwrap()
}

fn count(w: &World, name: &str) -> usize {
    let id = w.pack().phenomenon(name).unwrap();
    w.fields().iter().filter(|(_, f)| f.def == id).count()
}

fn reaction_events(w: &mut World) -> Vec<(u16, FieldId, FieldId)> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev.iter()
        .filter_map(|e| match *e {
            Event::Reaction { rule, a, b, .. } => Some((rule, a, b)),
            _ => None,
        })
        .collect()
}

fn rule_id(w: &World, name: &str) -> u16 {
    w.pack()
        .reactions()
        .iter()
        .position(|r| r.name == name)
        .unwrap() as u16
}

// --- P1.1: priority-aware admission ---

#[test]
fn signature_found_after_candidate_capacity_still_wins() {
    // Capacity 2: three low-priority Steam pairs occupy the low slots; the magma seam pair
    // (priority 10) is discovered last in slot order.
    let mut w = world(pack_with(r#""max_reaction_candidates": 2,"#, ""));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    for k in 0..3 {
        let y = 100.0 + 150.0 * k as f32;
        put(&mut w, "heat_patch", 100.0, y, o);
        put(&mut w, "wake", 160.0, y, o);
    }
    put(&mut w, "fault_line", 700.0, 500.0, o);
    put(&mut w, "heat_patch", 700.0, 520.0, o);
    w.step();
    assert_eq!(
        count(&w, "magma_seam"),
        1,
        "the higher-priority signature was admitted"
    );
    assert!(
        w.reaction_counters().1 > 0,
        "lower-priority overflow is counted as truncated"
    );
}

#[test]
fn fresh_high_priority_runs_before_older_deferred_low_priority() {
    // Budget 1 per tick: tick 1 runs one Steam and defers the other; tick 2 sees a fresh
    // magma seam pair, which must run before the deferred Steam.
    let mut w = world(pack_with(r#""max_reactions_per_tick": 1,"#, ""));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    put(&mut w, "heat_patch", 100.0, 100.0, o);
    put(&mut w, "wake", 160.0, 100.0, o);
    put(&mut w, "heat_patch", 100.0, 400.0, o);
    put(&mut w, "wake", 160.0, 400.0, o);
    w.step();
    assert_eq!(count(&w, "steam"), 1);
    put(&mut w, "fault_line", 700.0, 500.0, o);
    put(&mut w, "heat_patch", 700.0, 520.0, o);
    w.step();
    assert_eq!(count(&w, "magma_seam"), 1, "priority beats queue age");
    assert_eq!(count(&w, "steam"), 1, "the deferred Steam waits (budget 1)");
    w.step();
    assert_eq!(count(&w, "steam"), 2, "and runs next tick");
}

// --- P1.2: lower spawn serial plays `a` on a symmetric match ---

#[test]
fn symmetric_rule_gives_role_a_to_the_lower_serial_after_slot_reuse() {
    let clash = r#"{ "id": "bolt_clash", "priority": 3, "a": { "def": "spit_bolt" }, "b": { "def": "spit_bolt" },
      "outputs": [ { "transform": { "who": "a", "into": "heat_patch" } } ] }"#;
    let mut w = world(pack_with("", clash));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    let filler = put(&mut w, "crosswind", 800.0, 100.0, o); // slot 0, serial 0
    let older = put(&mut w, "spit_bolt", 500.0, 500.0, o); // slot 1, serial 1
    w.end_field(filler, false);
    let newer = put(&mut w, "spit_bolt", 505.0, 500.0, o); // reuses slot 0, serial 2
    assert!(
        newer.index < older.index,
        "setup: the newer field sits in the lower slot"
    );
    reaction_events(&mut w);
    w.step();
    let ev = reaction_events(&mut w);
    assert_eq!(
        ev,
        vec![(rule_id(&w, "bolt_clash"), older, newer)],
        "lower serial is `a`"
    );
}

// --- P1.3: transform policy ---

#[test]
fn transformed_product_answers_to_the_initiator_and_keeps_compatible_motion() {
    let mut w = world(pack_with("", ""));
    let (p, heat_o) = owner(&mut w, 50.0, 950.0);
    let (q, wake_o) = owner(&mut w, 950.0, 950.0);
    put(&mut w, "heat_patch", 500.0, 500.0, heat_o);
    let wake = put(&mut w, "wake", 560.0, 500.0, wake_o);
    w.step();
    let f = w
        .fields()
        .get(wake)
        .expect("the wake became Steam in place");
    assert_eq!(f.def, w.pack().phenomenon("steam").unwrap());
    assert_eq!(
        (f.owner, f.credited),
        (p, p),
        "the product answers to the initiator `a` (heat)"
    );
    assert!(
        f.contributors.contains(&q),
        "the wake's owner stays a contributor"
    );
    assert_eq!(f.lineage, 1);
}

#[test]
fn transform_resets_motion_the_product_cannot_have_and_keeps_orientation() {
    // A carried (moving) wake transformed into a heat patch, which has no on_carry: it
    // stops. A fault line transformed into a seam keeps its angle.
    let boil = r#"{ "id": "boil", "priority": 4, "a": { "def": "wake" }, "b": { "def": "gravity_well" },
      "outputs": [ { "transform": { "who": "a", "into": "heat_patch" } } ] }"#;
    let mut w = world(pack_with("", boil));
    let (p, o) = owner(&mut w, 300.0, 500.0);
    let wake = put(&mut w, "wake", 380.0, 500.0, o);
    // Air Carry launches the wake toward a gravity well.
    let tick = w.tick();
    w.submit(game_core::Command {
        tick,
        actor: p,
        kind: game_core::CommandKind::GrantElement {
            element: game_core::ElementId(3), // air
        },
    });
    w.step();
    let slot = w.pack().slot("manipulate").unwrap();
    let tick = w.tick();
    w.submit(game_core::Command {
        tick,
        actor: p,
        kind: game_core::CommandKind::SlotPress {
            slot,
            aim_x: 1.0,
            aim_y: 0.0,
        },
    });
    let mut moving = false;
    for _ in 0..10 {
        w.step();
        moving |= w.fields().get(wake).is_some_and(|f| f.vel.length() > 50.0);
    }
    assert!(moving, "setup: the wake is being carried");
    let x = w.fields().get(wake).unwrap().pos.x + 30.0;
    put(&mut w, "gravity_well", x, 500.0, Origin::ENVIRONMENT);
    w.step();
    let f = w.fields().get(wake).unwrap().clone();
    assert_eq!(f.def, w.pack().phenomenon("heat_patch").unwrap());
    assert_eq!(
        (f.vel, f.drag, f.push),
        (Vec2::ZERO, 0.0, 0.0),
        "momentum reset"
    );
    assert!(f.draw.is_none());

    let mut w = world(pack_with("", ""));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    let def = w.pack().phenomenon("fault_line").unwrap();
    let fault = w
        .spawn_field_oriented(def, Vec2::new(500.0, 500.0), 0.7, o)
        .unwrap();
    put(&mut w, "heat_patch", 500.0, 520.0, o);
    w.step();
    let f = w.fields().get(fault).unwrap();
    assert_eq!(f.def, w.pack().phenomenon("magma_seam").unwrap());
    assert_eq!(f.angle, 0.7, "the seam keeps the fault's orientation");
}

// --- P1.4: capacity ---

#[test]
fn full_store_defers_a_spawning_reaction_without_firing_it() {
    // Store of 4: pool + heat patch + 2 fillers. pool_steam needs one free slot.
    let mut w = world(pack_with(r#""max_phenomena": 4,"#, ""));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    put(&mut w, "pool", 500.0, 500.0, Origin::ENVIRONMENT);
    let heat = put(&mut w, "heat_patch", 580.0, 500.0, o);
    let filler = put(&mut w, "crosswind", 100.0, 100.0, o);
    put(&mut w, "crosswind", 100.0, 300.0, o);
    reaction_events(&mut w);
    w.step();
    assert!(
        reaction_events(&mut w).is_empty(),
        "no reaction fires without room for its product"
    );
    assert_eq!(w.reaction_counters().0, 0);
    assert!(w.fields().get(heat).is_some(), "inputs preserved");
    w.end_field(filler, false);
    w.step();
    assert_eq!(
        count(&w, "steam"),
        1,
        "it fires once there is room (no cooldown was spent)"
    );
}

#[test]
fn a_reaction_that_frees_its_own_capacity_succeeds_and_one_that_cannot_keeps_its_inputs() {
    // spawn listed before the consumes: consumption still runs first.
    let quench = r#"{ "id": "quench", "priority": 5, "a": { "def": "heat_patch" }, "b": { "def": "wake" },
      "outputs": [ { "spawn_field": { "phenomenon": "steam", "at": "a" } }, { "consume": { "who": "a" } }, { "consume": { "who": "b" } } ] }"#;
    let mut w = world(pack_with(r#""max_phenomena": 2,"#, quench));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    put(&mut w, "heat_patch", 500.0, 500.0, o);
    put(&mut w, "wake", 560.0, 500.0, o);
    w.step();
    assert_eq!(
        count(&w, "steam"),
        1,
        "consuming both inputs made room for the product"
    );
    assert_eq!(w.fields().iter().count(), 1);

    // Needs two products, frees one slot: blocked, nothing consumed.
    let burst = r#"{ "id": "burst", "priority": 5, "a": { "def": "heat_patch" }, "b": { "def": "wake" },
      "outputs": [ { "consume": { "who": "b" } }, { "spawn_field": { "phenomenon": "steam", "at": "a" } }, { "spawn_field": { "phenomenon": "steam", "at": "b" } } ] }"#;
    let mut w = world(pack_with(r#""max_phenomena": 2,"#, burst));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    let h = put(&mut w, "heat_patch", 500.0, 500.0, o);
    let k = put(&mut w, "wake", 560.0, 500.0, o);
    w.step();
    assert!(
        w.fields().get(h).is_some() && w.fields().get(k).is_some(),
        "inputs preserved"
    );
    assert_eq!(count(&w, "steam"), 0);
}

#[test]
fn conflicting_outputs_are_rejected_at_load() {
    let bad = r#"{ "id": "bad", "priority": 5, "a": { "def": "heat_patch" }, "b": { "def": "wake" },
      "outputs": [ { "transform": { "who": "a", "into": "steam" } }, { "consume": { "who": "a" } } ] }"#;
    let json = TEST_PACK_JSON.replacen(LAST_RULE, &format!("{LAST_RULE},\n{bad}"), 1);
    let err = format!("{:?}", Pack::from_json(&json).unwrap_err());
    assert!(err.contains("participant a"), "{err}");
}

#[test]
fn capacity_policy_replays_identically() {
    let run = || {
        let mut w = world(pack_with(r#""max_phenomena": 4,"#, ""));
        let (_, o) = owner(&mut w, 50.0, 950.0);
        put(&mut w, "pool", 500.0, 500.0, Origin::ENVIRONMENT);
        put(&mut w, "heat_patch", 580.0, 500.0, o);
        put(&mut w, "crosswind", 100.0, 100.0, o);
        put(&mut w, "crosswind", 100.0, 300.0, o);
        for _ in 0..300 {
            w.step();
        }
        w.state_hash()
    };
    assert_eq!(run(), run());
}

// --- P2.6: deferred revalidation ---

#[test]
fn deferred_candidates_revalidate_after_transform_expiry_and_slot_reuse() {
    let mut w = world(pack_with(r#""max_reactions_per_tick": 1,"#, ""));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    put(&mut w, "heat_patch", 100.0, 100.0, o);
    put(&mut w, "wake", 160.0, 100.0, o);
    let heat2 = put(&mut w, "heat_patch", 100.0, 400.0, o);
    let wake2 = put(&mut w, "wake", 160.0, 400.0, o);
    w.step(); // one Steam runs, the other pair is deferred
    assert_eq!(count(&w, "steam"), 1);
    // Expire the deferred wake and reuse its slot with an unrelated field elsewhere.
    w.end_field(wake2, false);
    let reuse = put(&mut w, "crosswind", 800.0, 800.0, o);
    assert_eq!(reuse.index, wake2.index, "setup: slot reused");
    reaction_events(&mut w);
    w.step();
    assert!(
        reaction_events(&mut w).is_empty(),
        "the stale candidate did not fire on the new field"
    );
    assert!(w.fields().get(heat2).is_some());
}

// --- P2.5: projectile tunnelling is rejected at load ---

#[test]
fn projectile_speeds_that_could_tunnel_are_rejected() {
    let fast = TEST_PACK_JSON.replacen(
        r#""projectile": { "damage": 9, "impulse": 120 }, "on_carry": { "speed": 460 }"#,
        r#""projectile": { "damage": 9, "impulse": 120 }, "on_carry": { "speed": 2000 }"#,
        1,
    );
    assert_ne!(fast, TEST_PACK_JSON);
    let err = format!("{:?}", Pack::from_json(&fast).unwrap_err());
    assert!(err.contains("could tunnel"), "{err}");
}

// --- P2.4: a carried piercing wave keeps its hit history ---

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

#[test]
fn carried_piercing_wave_does_not_rehit_what_it_already_hit() {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    w.set_loadout(p, &[pack.element("air").unwrap()]);
    let dummy = w.spawn_actor(
        pack.archetype("dummy").unwrap(),
        start + Vec2::new(120.0, 0.0),
    );
    let o = Origin {
        owner: p,
        owner_team: w.entity(p).map(|e| e.team),
        credited: p,
        lineage: 0,
    };
    // Carry it along +x while it still overlaps the dummy.
    let slot = pack.slot("manipulate").unwrap();
    let tick = w.tick();
    w.submit(game_core::Command {
        tick,
        actor: p,
        kind: game_core::CommandKind::SlotPress {
            slot,
            aim_x: 1.0,
            aim_y: 0.0,
        },
    });
    for _ in 0..16 {
        w.step(); // the carry lands at tick 28 of its animation (was 4); spawn the wave just before
    }
    let def = pack.phenomenon("fire_wave").unwrap();
    let wave = w
        .spawn_field(def, start + Vec2::new(120.0, 0.0), o)
        .unwrap(); // stationary, on the dummy
    let full = w.entity(dummy).unwrap().health;
    for _ in 0..10 {
        w.step();
    }
    let once = full - w.entity(dummy).unwrap().health;
    assert_eq!(once, 18, "a lingering wave hits once");
    let mut carried = false;
    for _ in 0..20 {
        w.step();
        carried |= w.fields().get(wave).is_some_and(|f| f.vel.length() > 100.0);
    }
    assert!(carried, "setup: the wave was carried");
    assert_eq!(
        full - w.entity(dummy).unwrap().health,
        once,
        "no second hit after the carry"
    );
}

// --- P2.3: permanent environment sources are never consumed or transformed ---

#[test]
fn a_fault_through_the_pool_does_not_destroy_the_permanent_source() {
    let mut w = world(pack_with("", ""));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    let pool = put(&mut w, "pool", 500.0, 300.0, Origin::ENVIRONMENT);
    put(&mut w, "fault_line", 500.0, 300.0, o); // mud_trench matches fault x wet
    for _ in 0..5 {
        w.step();
    }
    assert!(
        w.fields().get(pool).is_some(),
        "the renewable pool survives"
    );
    assert_eq!(
        w.fields().get(pool).unwrap().def,
        w.pack().phenomenon("pool").unwrap()
    );
}

// --- PR #12 review 1: a stale deferred candidate must not suppress a new rule ---

#[test]
fn deferred_candidate_does_not_suppress_a_rule_that_applies_after_a_transform() {
    // freeze turns a wake (kept id) into wet ground; sizzle (heat x wet ground) then applies
    // to a pair whose Steam candidate is still deferred.
    let extra = r#"{ "id": "freeze", "priority": 7, "a": { "def": "wake" }, "b": { "def": "crosswind" },
      "outputs": [ { "transform": { "who": "a", "into": "wet_ground" } } ] },
    { "id": "sizzle", "priority": 6, "a": { "def": "heat_patch" }, "b": { "def": "wet_ground" },
      "outputs": [ { "transform": { "who": "b", "into": "steam" } } ] }"#;
    let mut w = world(pack_with(r#""max_reactions_per_tick": 1,"#, extra));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    put(&mut w, "heat_patch", 100.0, 100.0, o);
    put(&mut w, "wake", 160.0, 100.0, o);
    put(&mut w, "heat_patch", 100.0, 400.0, o);
    let wake2 = put(&mut w, "wake", 160.0, 400.0, o);
    w.step(); // tick 1: one Steam runs; (heat2, wake2) Steam is deferred
    let def = w.pack().phenomenon("crosswind").unwrap();
    w.spawn_field_oriented(def, Vec2::new(230.0, 400.0), std::f32::consts::FRAC_PI_2, o)
        .unwrap();
    reaction_events(&mut w);
    w.step(); // tick 2: freeze (priority 7) transforms wake2 in place
    assert_eq!(
        w.fields().get(wake2).unwrap().def,
        w.pack().phenomenon("wet_ground").unwrap()
    );
    reaction_events(&mut w);
    w.step(); // tick 3: sizzle must be found now, not a tick later
    let sizzle = rule_id(&w, "sizzle");
    assert!(
        reaction_events(&mut w).iter().any(|e| e.0 == sizzle),
        "the stale deferred Steam candidate suppressed sizzle"
    );
}

// --- PR #12 review 2: projectile motion never exceeds the product's safe speed ---

const PELLET: &str = r#"{ "id": "pellet", "shape": { "circle": { "radius": 2 } }, "lifetime": 120, "tags": ["mobile"],
      "projectile": { "damage": 1 }, "on_carry": { "speed": 200 } },"#;

fn pellet_pack(rules: &str) -> Arc<Pack> {
    let mut json = TEST_PACK_JSON.replacen(
        r#"    { "id": "crosswind","#,
        &format!("    {PELLET}\n    {{ \"id\": \"crosswind\","),
        1,
    );
    assert!(json.contains("pellet"));
    if !rules.is_empty() {
        json = json.replacen(LAST_RULE, &format!("{LAST_RULE},\n{rules}"), 1);
    }
    Arc::new(Pack::from_json(&json).unwrap_or_else(|e| panic!("{e:?}")))
}

#[test]
fn transform_into_a_small_projectile_caps_inherited_velocity() {
    let shrink = r#"{ "id": "shrink", "priority": 7, "a": { "def": "wake" }, "b": { "def": "gravity_well" },
      "outputs": [ { "transform": { "who": "a", "into": "pellet" } } ] }"#;
    let mut w = world(pellet_pack(shrink));
    let (p, o) = owner(&mut w, 300.0, 300.0);
    let wake = put(&mut w, "wake", 380.0, 300.0, o);
    let tick = w.tick();
    w.submit(game_core::Command {
        tick,
        actor: p,
        kind: game_core::CommandKind::GrantElement {
            element: game_core::ElementId(3),
        },
    });
    w.step();
    let slot = w.pack().slot("manipulate").unwrap();
    let tick = w.tick();
    w.submit(game_core::Command {
        tick,
        actor: p,
        kind: game_core::CommandKind::SlotPress {
            slot,
            aim_x: 1.0,
            aim_y: 0.0,
        },
    });
    for _ in 0..8 {
        w.step();
    }
    let v0 = w.fields().get(wake).unwrap().vel.length();
    assert!(
        v0 > 240.0,
        "setup: the wake moves faster than a pellet may ({v0})"
    );
    let x = w.fields().get(wake).unwrap().pos.x + 150.0;
    put(&mut w, "gravity_well", x, 300.0, Origin::ENVIRONMENT);
    w.step();
    let f = w.fields().get(wake).unwrap();
    assert_eq!(f.def, w.pack().phenomenon("pellet").unwrap());
    let limit = w
        .pack()
        .phenomenon_def(f.def)
        .unwrap()
        .shape
        .max_untunnelled_speed();
    assert!(
        f.vel.length() <= limit + 1e-3,
        "inherited {} > safe {limit}",
        f.vel.length()
    );
}

#[test]
fn attraction_moves_a_projectile_no_faster_than_its_safe_speed() {
    // A strong well (pull 1000 px/s) and a pellet whose safe speed is 240 px/s.
    let json = TEST_PACK_JSON
        .replacen(
            r#"    { "id": "crosswind","#,
            &format!("    {PELLET}\n    {{ \"id\": \"crosswind\","),
            1,
        )
        .replacen(r#""pull": 200 }"#, r#""pull": 1000 }"#, 1);
    let mut w = world(Arc::new(Pack::from_json(&json).unwrap()));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    let pellet = put(&mut w, "pellet", 400.0, 300.0, o);
    put(&mut w, "gravity_well", 520.0, 300.0, Origin::ENVIRONMENT);
    let limit = w
        .pack()
        .phenomenon_def(w.pack().phenomenon("pellet").unwrap())
        .unwrap()
        .shape
        .max_untunnelled_speed();
    let mut last = w.fields().get(pellet).unwrap().pos;
    for _ in 0..10 {
        w.step();
        let now = w.fields().get(pellet).unwrap().pos;
        assert!(
            (now - last).length() <= limit * game_core::DT + 1e-3,
            "moved {} in one tick",
            (now - last).length()
        );
        last = now;
    }
    assert!(last.x > 400.0, "it was still pulled");
}

#[test]
fn capacity_deferred_candidate_does_not_suppress_a_rule_after_a_same_tick_transform() {
    // Store of 3 (heat, wake, crosswind): boil (needs a slot) is capacity-deferred, then
    // freeze transforms the wake in the same tick. Next tick, sizzle must be discovered
    // even though the stale boil deferral names the same pair.
    let extra = r#"{ "id": "boil", "priority": 8, "a": { "def": "heat_patch" }, "b": { "def": "wake" },
      "outputs": [ { "spawn_field": { "phenomenon": "steam", "at": "a" } } ] },
    { "id": "freeze", "priority": 7, "a": { "def": "wake" }, "b": { "def": "crosswind" },
      "outputs": [ { "transform": { "who": "a", "into": "wet_ground" } } ] },
    { "id": "sizzle", "priority": 6, "a": { "def": "heat_patch" }, "b": { "def": "wet_ground" },
      "outputs": [ { "transform": { "who": "b", "into": "steam" } } ] }"#;
    let mut w = world(pack_with(r#""max_phenomena": 3,"#, extra));
    let (_, o) = owner(&mut w, 50.0, 950.0);
    put(&mut w, "heat_patch", 100.0, 400.0, o);
    let wake = put(&mut w, "wake", 160.0, 400.0, o);
    let def = w.pack().phenomenon("crosswind").unwrap();
    w.spawn_field_oriented(def, Vec2::new(230.0, 400.0), std::f32::consts::FRAC_PI_2, o)
        .unwrap();
    w.step();
    assert_eq!(
        w.reaction_capacity_blocked(),
        1,
        "setup: boil was capacity-deferred"
    );
    assert_eq!(
        w.fields().get(wake).unwrap().def,
        w.pack().phenomenon("wet_ground").unwrap()
    );
    reaction_events(&mut w);
    w.step();
    let sizzle = rule_id(&w, "sizzle");
    assert!(
        reaction_events(&mut w).iter().any(|e| e.0 == sizzle),
        "stale boil deferral suppressed sizzle"
    );
}
