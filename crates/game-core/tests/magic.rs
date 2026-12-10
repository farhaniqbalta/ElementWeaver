//! M5 magic: phenomena, statuses, element variants, outputs, reactions and Manipulate.

use game_core::testing::{archetype, test_map_world, test_pack};
use game_core::{Command, CommandKind, ElementId, EntityId, Event, Vec2, World};

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn steps(w: &mut World, n: u32) {
    for _ in 0..n {
        w.step();
    }
}

/// Step until the player's current action has ended (M6.4a: action lengths follow the animation,
/// so tests wait for the action instead of counting ticks).
fn run_out(w: &mut World, p: EntityId) {
    w.step(); // the pressed command starts its action on this step
    for _ in 0..300 {
        if w.entity(p)
            .and_then(|e| e.actions.as_ref())
            .is_none_or(|a| a.current.is_none())
        {
            return;
        }
        w.step();
    }
    panic!("the action never ended");
}

/// Ticks of a pack action (windup + active + recovery).
fn ticks_of(w: &World, action: &str) -> u32 {
    let a = w
        .pack()
        .action_def(w.pack().action(action).unwrap())
        .unwrap();
    a.windup + a.active + a.recovery
}

/// The first tick a cancel opens in a pack action.
/// First tick `action` may cancel into the next strike (the combo chain; dodge may open earlier).
fn cancel_of(w: &World, action: &str) -> u32 {
    let a = w
        .pack()
        .action_def(w.pack().action(action).unwrap())
        .unwrap();
    let strike = w.pack().slot("strike").unwrap();
    (0..a.total())
        .find(|&t| a.can_cancel_into(t, strike))
        .unwrap()
}

fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
    let a = archetype(w, name);
    w.spawn_actor(a, Vec2::new(x, y))
}

/// Player with fire and water granted; `active` selects which is active.
fn caster(w: &mut World, x: f32, y: f32, active: u8) -> EntityId {
    let p = spawn(w, "player", x, y);
    for e in [0u16, 1] {
        cmd(
            w,
            p,
            CommandKind::GrantElement {
                element: ElementId(e),
            },
        );
    }
    cmd(w, p, CommandKind::SelectElement { index: active });
    w.step();
    p
}

fn press(w: &mut World, p: EntityId, slot: &str, aim: Vec2) {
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
    cmd(w, p, CommandKind::SlotRelease { slot });
}

fn fields_named(w: &World, name: &str) -> Vec<Vec2> {
    let id = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == id)
        .map(|(_, f)| f.pos)
        .collect()
}

fn current_action(w: &World, p: EntityId) -> Option<String> {
    let c = w.entity(p)?.actions.as_ref()?.current.as_ref()?;
    Some(w.pack().action_def(c.action).unwrap().name.clone())
}

#[test]
fn element_variant_starts_and_spawns_its_phenomenon_at_active_start() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 800.0, 0); // fire active
    press(&mut w, p, "control", Vec2::new(0.0, -1.0)); // manual point aim: 100% range up
    w.step();
    assert_eq!(current_action(&w, p).as_deref(), Some("fire_patch"));
    assert!(
        fields_named(&w, "heat_patch").is_empty(),
        "nothing during windup"
    );
    steps(&mut w, 6); // windup 6
    let patches = fields_named(&w, "heat_patch");
    assert_eq!(patches.len(), 1, "spawned exactly once at active start");
    assert!(
        (patches[0] - Vec2::new(500.0, 600.0)).length() < 1.0,
        "at aim point: {:?}",
        patches[0]
    );
    steps(&mut w, 5);
    assert_eq!(
        fields_named(&w, "heat_patch").len(),
        1,
        "outputs are not repeated"
    );

    // Water active: the same slot starts the water variant, a lane of three wakes.
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 800.0, 1);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    steps(&mut w, 8);
    assert_eq!(current_action(&w, p).as_deref(), Some("water_surge"));
    let wakes = fields_named(&w, "wake");
    assert_eq!(wakes.len(), 3);
    for (k, pos) in wakes.iter().enumerate() {
        assert!(
            (pos.x - (550.0 + 60.0 * k as f32)).abs() < 1.0 && (pos.y - 800.0).abs() < 1.0,
            "{pos:?}"
        );
    }
}

#[test]
fn no_element_falls_back_to_base_action() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    press(&mut w, p, "control", Vec2::new(0.0, -1.0));
    w.step();
    assert_eq!(
        current_action(&w, p).as_deref(),
        Some("control_placeholder")
    );
}

#[test]
fn fields_expire_with_events_and_tick_damage_is_attributed() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 0);
    let d = spawn(&mut w, "dummy", 500.0, 700.0); // static enemy at the aim point
    press(&mut w, p, "control", Vec2::new(0.0, -1.0));
    let mut ev = Vec::new();
    let mut damage_by_p = 0;
    let mut spawned = None;
    let mut ended = None;
    for t in 0..400u32 {
        w.step();
        w.drain_events(&mut ev);
        for e in &ev {
            match *e {
                Event::Damaged {
                    target,
                    owner,
                    credited,
                    amount,
                } if target == d => {
                    assert_eq!((owner, credited), (p, p), "field damage credits the caster");
                    damage_by_p += amount;
                }
                Event::FieldSpawned { .. } => spawned = Some(t),
                Event::FieldEnded { consumed, .. } => {
                    assert!(!consumed);
                    ended = Some(t);
                }
                _ => {}
            }
        }
    }
    let (s, e) = (spawned.unwrap(), ended.unwrap());
    assert_eq!(e - s, 300, "heat_patch lifetime 300 ticks");
    // Pulses at ages 20, 40 … 280; an expiring field does not pulse on its last tick.
    assert_eq!(
        damage_by_p,
        2 * 14,
        "2 damage every 20 ticks within a 300-tick life"
    );
    assert!(
        w.entity(p).unwrap().actions.as_ref().unwrap().meter > 0.0,
        "meter credit"
    );
    assert!(w.fields().is_empty());
}

#[test]
fn fields_do_not_harm_their_owners_team() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 0);
    let ally = spawn(&mut w, "ally", 500.0, 700.0);
    press(&mut w, p, "control", Vec2::new(0.0, -1.0));
    steps(&mut w, 200);
    assert_eq!(w.entity(ally).unwrap().health, 80);
}

#[test]
fn status_slows_through_modifiers_then_expires() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 1);
    let s = spawn(&mut w, "bouncer", 0.0, 0.0); // placeholder so ids shift; unaffected
    let _ = s;
    let enemy = spawn(&mut w, "swarm", 600.0, 900.0); // in the wake lane
    let base = w
        .entity(enemy)
        .unwrap()
        .stats
        .get(game_core::StatId::MaxSpeed);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    steps(&mut w, 20); // windup 6, then the wake's first effect at age 10
    let e = w.entity(enemy).unwrap();
    assert!(!e.statuses.is_empty(), "soaked applied");
    assert!((e.stats.get(game_core::StatId::MaxSpeed) - base * 0.6).abs() < 1e-3);
    // Lifetime 300 + status 30 ticks later the slow is gone.
    steps(&mut w, 360);
    let e = w.entity(enemy).unwrap();
    assert!(e.statuses.is_empty());
    assert_eq!(e.stats.get(game_core::StatId::MaxSpeed), base);
    assert!(e.stats.modifiers().is_empty(), "status modifier removed");
}

#[test]
fn phenomena_cap_refuses_and_counts() {
    let json = game_core::testing::TEST_PACK_JSON.replace(
        r#""rules": { "friendly_fire": false,"#,
        r#""rules": { "max_phenomena": 2, "friendly_fire": false,"#,
    );
    let pack = std::sync::Arc::new(game_core::Pack::from_json(&json).unwrap());
    let mut w = World::from_map(pack, "test_arena", 3).unwrap();
    let p = caster(&mut w, 500.0, 900.0, 1);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0)); // three wakes, cap 2
    steps(&mut w, 8);
    assert_eq!(w.fields().len(), 2);
    assert_eq!(fields_named(&w, "wake").len(), 2);
}

#[test]
fn magic_replays_identically() {
    let run = || {
        let mut w = test_map_world();
        let p = caster(&mut w, 500.0, 900.0, 0);
        for k in 0..6 {
            spawn(&mut w, "swarm", 400.0 + 40.0 * k as f32, 700.0);
        }
        let mut hashes = Vec::new();
        for t in 0..600u32 {
            if t % 40 == 0 {
                cmd(
                    &mut w,
                    p,
                    CommandKind::SelectElement {
                        index: ((t / 40) % 2) as u8,
                    },
                );
                press(
                    &mut w,
                    p,
                    "control",
                    Vec2::new(((t as f32) * 0.1).cos(), -0.8),
                );
            }
            w.step();
            if t % 100 == 99 {
                hashes.push(w.state_hash());
            }
        }
        hashes
    };
    assert_eq!(run(), run());
    let _ = test_pack();
}

#[test]
fn combo_follows_base_chain_across_element_swap() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 800.0, 1); // water active
    press(&mut w, p, "strike", Vec2::ZERO);
    w.step();
    assert_eq!(
        current_action(&w, p).as_deref(),
        Some("strike_water"),
        "water variant of strike_1"
    );
    steps(&mut w, 7); // into strike_1's cancel window (variant keeps the same windows)
    cmd(&mut w, p, CommandKind::SelectElement { index: 0 }); // swap to fire mid-combo
    press(&mut w, p, "strike", Vec2::ZERO);
    w.step();
    assert_eq!(
        current_action(&w, p).as_deref(),
        Some("strike_2"),
        "base chain continues"
    );
    let c = w
        .entity(p)
        .unwrap()
        .actions
        .as_ref()
        .unwrap()
        .current
        .clone()
        .unwrap();
    assert_eq!(
        c.element,
        Some(ElementId(0)),
        "the new link binds the new element"
    );
}

// --- reactions ---

use game_core::field::Origin;

fn origin(w: &World, owner: EntityId) -> Origin {
    let team = w.entity(owner).map(|e| e.team);
    Origin {
        owner,
        owner_team: team,
        credited: owner,
        lineage: 0,
    }
}

fn put(w: &mut World, name: &str, x: f32, y: f32, o: Origin) -> game_core::field::FieldId {
    let def = w.pack().phenomenon(name).unwrap();
    w.spawn_field(def, Vec2::new(x, y), o).unwrap()
}

fn reactions(w: &mut World) -> Vec<(u16, Vec2)> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev.iter()
        .filter_map(|e| match *e {
            Event::Reaction { rule, pos, .. } => Some((rule, pos)),
            _ => None,
        })
        .collect()
}

#[test]
fn heat_meets_wet_wake_and_it_becomes_steam_once() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let o = origin(&w, p);
    put(&mut w, "heat_patch", 500.0, 500.0, o);
    let wake = put(&mut w, "wake", 560.0, 500.0, o); // overlapping (50 + 45 > 60)
    put(&mut w, "heat_patch", 900.0, 900.0, o); // isolated: no match is valid
    reactions(&mut w);
    w.step();
    let r = reactions(&mut w);
    assert_eq!(r.len(), 1, "exactly one reaction");
    assert!(
        (r[0].1 - Vec2::new(530.0, 500.0)).length() < 1e-3,
        "contact midpoint"
    );
    let steam = w
        .fields()
        .get(wake)
        .expect("wake transformed in place, same id");
    assert_eq!(steam.def, w.pack().phenomenon("steam").unwrap());
    assert_eq!((steam.lineage, steam.remaining), (1, 360));
    assert_eq!(
        fields_named(&w, "heat_patch").len(),
        2,
        "the heat source persists"
    );
    steps(&mut w, 120);
    assert!(
        reactions(&mut w).is_empty(),
        "steam (hot+wet) no longer matches; no re-trigger"
    );
}

#[test]
fn ambiguous_equal_priority_rules_are_rejected() {
    let json = game_core::testing::TEST_PACK_JSON.replace(
        r#""reactions": ["#,
        r#""reactions": [
    { "id": "dup", "a": { "tags_all": ["hot"] }, "b": { "tags_any": ["wet"] },
      "outputs": [ { "consume": { "who": "b" } } ] },"#,
    );
    let e = game_core::Pack::from_json(&json)
        .unwrap_err()
        .errors
        .join("\n");
    assert!(e.contains("ambiguous"), "{e}");
    // A higher-priority signature override on the same participants is fine.
    let json = game_core::testing::TEST_PACK_JSON.replace(
        r#""reactions": ["#,
        r#""reactions": [
    { "id": "sig", "priority": 10, "a": { "tags_all": ["hot"], "def": "heat_patch" }, "b": { "def": "wake" },
      "outputs": [ { "consume": { "who": "b" } } ] },"#,
    );
    let pack = std::sync::Arc::new(game_core::Pack::from_json(&json).unwrap());
    let mut w = World::from_map(pack, "test_arena", 3).unwrap();
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let o = origin(&w, p);
    put(&mut w, "heat_patch", 500.0, 500.0, o);
    put(&mut w, "wake", 560.0, 500.0, o);
    w.step();
    assert!(
        fields_named(&w, "steam").is_empty() && fields_named(&w, "wake").is_empty(),
        "override wins"
    );
}

fn variant_world(edit: impl Fn(String) -> String) -> World {
    let json = edit(game_core::testing::TEST_PACK_JSON.to_string());
    assert_ne!(json, game_core::testing::TEST_PACK_JSON);
    let pack = std::sync::Arc::new(game_core::Pack::from_json(&json).unwrap());
    World::from_map(pack, "test_arena", 3).unwrap()
}

#[test]
fn self_propagating_rule_stops_at_lineage_limit() {
    // Each hot x wet contact spawns another wake on top: a runaway without lineage limits.
    let mut w = variant_world(|j| {
        j.replace(
            r#""outputs": [ { "transform": { "who": "b", "into": "steam" } } ] }"#,
            r#""outputs": [ { "spawn_field": { "phenomenon": "wake", "at": "b" } } ], "cooldown": 1000 }"#,
        )
    });
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let o = origin(&w, p);
    put(&mut w, "heat_patch", 500.0, 500.0, o);
    put(&mut w, "wake", 560.0, 500.0, o);
    steps(&mut w, 60);
    let wakes = fields_named(&w, "wake").len();
    assert_eq!(wakes, 1 + 4, "lineage depth 4 bounds the cascade");
}

#[test]
fn per_tick_budget_defers_in_order_and_revalidates() {
    let mut w = variant_world(|j| {
        j.replace(
            r#""rules": { "friendly_fire": false,"#,
            r#""rules": { "max_reactions_per_tick": 1, "friendly_fire": false,"#,
        )
    });
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let o = origin(&w, p);
    let mut wakes = Vec::new();
    for k in 0..3 {
        let x = 200.0 + 250.0 * k as f32;
        put(&mut w, "heat_patch", x, 500.0, o);
        wakes.push(put(&mut w, "wake", x + 60.0, 500.0, o));
    }
    reactions(&mut w);
    let mut order = Vec::new();
    for _ in 0..3 {
        w.step();
        let r = reactions(&mut w);
        assert_eq!(r.len(), 1, "one per tick");
        order.push(r[0].1.x);
    }
    assert_eq!(
        order,
        vec![230.0, 480.0, 730.0],
        "spawn-serial order, deferred FIFO"
    );
    // A deferred candidate whose participant vanished is dropped on revalidation.
    let mut w2 = variant_world(|j| {
        j.replace(
            r#""rules": { "friendly_fire": false,"#,
            r#""rules": { "max_reactions_per_tick": 1, "friendly_fire": false,"#,
        )
    });
    let p = spawn(&mut w2, "player", 100.0, 900.0);
    let o = origin(&w2, p);
    put(&mut w2, "heat_patch", 200.0, 500.0, o);
    put(&mut w2, "wake", 260.0, 500.0, o);
    put(&mut w2, "heat_patch", 600.0, 500.0, o);
    let doomed = put(&mut w2, "wake", 660.0, 500.0, o);
    w2.step(); // first executes, second deferred
    w2.end_field(doomed, true);
    reactions(&mut w2);
    w2.step();
    assert!(
        reactions(&mut w2).is_empty(),
        "stale deferred candidate not applied"
    );
}

#[test]
fn independent_reactions_are_order_invariant() {
    let run = |swap: bool| {
        let mut w = test_map_world();
        let p = spawn(&mut w, "player", 100.0, 900.0);
        let o = origin(&w, p);
        let mut pairs = vec![(300.0, 360.0), (700.0, 760.0)];
        if swap {
            pairs.reverse();
        }
        for (h, x) in pairs {
            put(&mut w, "heat_patch", h, 400.0, o);
            put(&mut w, "wake", x, 400.0, o);
        }
        steps(&mut w, 5);
        let mut out: Vec<(u16, i32, i32)> = w
            .fields()
            .iter()
            .map(|(_, f)| (f.def.0, f.pos.x as i32, f.pos.y as i32))
            .collect();
        out.sort();
        out
    };
    assert_eq!(run(false), run(true));
}

// --- Manipulate: Vent and Draw ---

fn manip_events(w: &mut World) -> Vec<(u8, Option<game_core::field::FieldId>, Vec2)> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev.iter()
        .filter_map(|e| match *e {
            Event::Manipulate {
                verb, source, pos, ..
            } => Some((verb, source, pos)),
            _ => None,
        })
        .collect()
}

#[test]
fn vent_consumes_hot_field_into_attributed_burst() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 0);
    let patch = {
        let o = origin(&w, p);
        put(&mut w, "heat_patch", 500.0, 700.0, o)
    };
    let d = spawn(&mut w, "swarm", 540.0, 700.0); // inside the vent radius 90
    manip_events(&mut w);
    press(&mut w, p, "manipulate", Vec2::new(0.0, -200.0 / 220.0)); // drag onto the patch
    steps(&mut w, 7);
    let m = manip_events(&mut w);
    assert_eq!(m.len(), 1);
    assert_eq!(
        (m[0].0, m[0].1),
        (0, Some(patch)),
        "vent selected the patch"
    );
    assert!(w.fields().get(patch).is_none(), "consumed");
    assert!(
        w.entity(d).is_none() || w.entity(d).unwrap().health < 4,
        "burst damaged the swarm"
    );
}

#[test]
fn vent_never_selects_non_hot_fields_and_falls_back_to_standalone() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 0);
    let wake = {
        let o = origin(&w, p);
        put(&mut w, "wake", 500.0, 720.0, o)
    }; // wet, not hot
    manip_events(&mut w);
    press(&mut w, p, "manipulate", Vec2::new(0.0, -0.8));
    steps(&mut w, 7);
    let m = manip_events(&mut w);
    assert_eq!(m.len(), 1);
    assert_eq!(m[0].1, None, "no eligible source: standalone effect");
    assert!(w.fields().get(wake).is_some(), "the wake is untouched");
}

#[test]
fn manipulate_missing_consequence_is_rejected_at_load() {
    let json = game_core::testing::TEST_PACK_JSON.replace(
        r#",
      "on_draw": { "speed": 200, "push": 60 } }"#,
        " }",
    );
    assert_ne!(json, game_core::testing::TEST_PACK_JSON);
    let e = game_core::Pack::from_json(&json)
        .unwrap_err()
        .errors
        .join("\n");
    assert!(
        e.contains("can select \"wet_ground\", which defines no consequence"),
        "{e}"
    );
}

#[test]
fn full_l1_l2_l3_route_steam_draw_vent_pressure_burst() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 1); // water
                                             // L1: a wake lane, then fire on it -> Steam.
    press(&mut w, p, "control", Vec2::new(0.0, -1.0)); // wakes at y 850, 790, 730
    steps(&mut w, 25);
    cmd(&mut w, p, CommandKind::SelectElement { index: 0 });
    press(&mut w, p, "control", Vec2::new(0.0, -0.5)); // patch at y 800
    steps(&mut w, 10);
    let steam = fields_named(&w, "steam");
    assert!(!steam.is_empty(), "L1: Steam formed");
    let steam_id = w.pack().phenomenon("steam").unwrap();
    // L2: Water Draw moves the Steam to a chosen spot (a cluster of sturdy enemies).
    for k in 0..3 {
        spawn(&mut w, "bulwark", 700.0 + 34.0 * k as f32, 820.0); // sturdy test enemy (R51-D06)
    }
    w.step();
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    // Within Draw's 260 range and off the steam lane's axis, so the S1 ray picks the
    // drawn Steam rather than a nearer lane Steam (that pick is a device-test question).
    let dest = Vec2::new(720.0, 820.0);
    let d = dest - w.entity(p).unwrap().pos;
    press(&mut w, p, "manipulate", d * (1.0 / 260.0));
    manip_events(&mut w);
    steps(&mut w, 120);
    let moved: Vec<Vec2> = w
        .fields()
        .iter()
        .filter(|(_, f)| f.def == steam_id)
        .map(|(_, f)| f.pos)
        .collect();
    assert!(
        moved.iter().any(|q| (*q - dest).length() < 2.0),
        "L2: Steam settled at the destination: {moved:?}"
    );
    // L3: Fire Vent on the Steam -> pressure burst: displacement and wet ground left behind.
    cmd(&mut w, p, CommandKind::SelectElement { index: 0 });
    let bulwarks = || {
        w.entities()
            .iter()
            .filter(|(_, e)| e.brain.is_some())
            .count()
    };
    assert_eq!(bulwarks(), 3, "the sturdy cluster survived the Steam");
    let d = dest - w.entity(p).unwrap().pos;
    press(
        &mut w,
        p,
        "manipulate",
        (d * (1.0 / 220.0)).clamp_length(1.0),
    );
    let mut max_speed = 0.0f32;
    for _ in 0..8 {
        w.step();
        for (_, e) in w.entities().iter().filter(|(_, e)| e.brain.is_some()) {
            max_speed = max_speed.max(e.vel.length());
        }
    }
    assert!(
        !fields_named(&w, "wet_ground").is_empty(),
        "L3: residue left"
    );
    // Bulwarks steer at 80 at most; only the burst (520 / mass 3) moves them faster.
    assert!(
        max_speed > 120.0,
        "L3: the burst displaced the cluster (max speed {max_speed})"
    );
}

#[test]
fn selection_models_s1_ray_and_s2_point_pick_different_sources() {
    let make = |select: u8| {
        let cfg = game_core::WorldConfig {
            manipulate_select: select,
            ..*World::from_map(test_pack(), "test_arena", 3)
                .unwrap()
                .config()
        };
        let mut w = World::new(cfg, test_pack());
        let p = caster(&mut w, 500.0, 900.0, 0);
        let near = {
            let o = origin(&w, p);
            put(&mut w, "heat_patch", 500.0, 820.0, o)
        }; // first along the ray
        let far = {
            let o = origin(&w, p);
            put(&mut w, "heat_patch", 500.0, 700.0, o)
        }; // at the aim point
        let t = w
            .preview_manipulate(
                p,
                w.pack().slot("manipulate").unwrap(),
                Vec2::new(0.0, -200.0 / 220.0),
            )
            .unwrap();
        (t.source, near, far)
    };
    let (s1, near, _) = make(0);
    assert_eq!(s1, Some(near), "S1: first along the aim ray");
    let (s2, _, far) = make(1);
    assert_eq!(s2, Some(far), "S2: nearest the aim point");
}

#[test]
fn preview_matches_execution() {
    let mut w = test_map_world();
    let p = caster(&mut w, 500.0, 900.0, 0);
    {
        let o = origin(&w, p);
        put(&mut w, "heat_patch", 450.0, 760.0, o)
    };
    let b = {
        let o = origin(&w, p);
        put(&mut w, "heat_patch", 560.0, 740.0, o)
    };
    let aim = Vec2::new(0.35, -0.7);
    let preview = w
        .preview_manipulate(p, w.pack().slot("manipulate").unwrap(), aim)
        .unwrap();
    manip_events(&mut w);
    press(&mut w, p, "manipulate", aim);
    steps(&mut w, 7);
    let m = manip_events(&mut w);
    assert_eq!(m[0].1, preview.source);
    assert_eq!(preview.source, Some(b));
}

#[test]
fn draw_flow_carries_bodies_and_mass_resists() {
    let mut w = test_map_world();
    let p = caster(&mut w, 300.0, 900.0, 1);
    let light = spawn(&mut w, "bouncer", 0.0, 0.0);
    let _ = light;
    let a = spawn(&mut w, "dummy", 100.0, 100.0); // static: ignores flow
    let _ = a;
    // Two enemies inside a wake; one is 4x heavier.
    {
        let o = origin(&w, p);
        put(&mut w, "wake", 400.0, 700.0, o)
    };
    let e1 = spawn(&mut w, "swarm", 390.0, 700.0);
    let e2 = spawn(&mut w, "swarm", 410.0, 700.0);
    cmd(
        &mut w,
        e2,
        CommandKind::AddModifier {
            modifier: game_core::Modifier {
                stat: game_core::StatId::Mass,
                op: game_core::ModOp::Mul,
                value: 4.0,
                source: 1,
            },
        },
    );
    for e in [e1, e2] {
        cmd(
            &mut w,
            e,
            CommandKind::AddModifier {
                modifier: game_core::Modifier {
                    stat: game_core::StatId::MaxHealth,
                    op: game_core::ModOp::Add,
                    value: 500.0,
                    source: 2,
                },
            },
        );
    }
    w.step();
    let dest = Vec2::new(700.0, 700.0);
    let d = dest - w.entity(p).unwrap().pos;
    press(&mut w, p, "manipulate", d * (1.0 / 260.0));
    let x0 = (w.entity(e1).unwrap().pos.x, w.entity(e2).unwrap().pos.x);
    steps(&mut w, 30);
    let (dx1, dx2) = (
        w.entity(e1).unwrap().pos.x - x0.0,
        w.entity(e2).unwrap().pos.x - x0.1,
    );
    assert!(dx1 > 30.0, "carried along the flow ({dx1})");
    assert!(
        dx2 < 0.5 * dx1,
        "a 4x heavier body is carried far less ({dx2} vs {dx1})"
    );
}

#[test]
fn contact_cooldown_survives_slot_reuse() {
    // A rule that leaves both participants matching, with a long cooldown.
    let mut w = variant_world(|j| {
        j.replace(
            r#""outputs": [ { "transform": { "who": "b", "into": "steam" } } ] }"#,
            r#""outputs": [ { "damage": { "at": "b", "radius": 10, "amount": 1 } } ], "cooldown": 100 }"#,
        )
    });
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let o = origin(&w, p);
    let a = put(&mut w, "heat_patch", 900.0, 100.0, o); // slot 0
    put(&mut w, "heat_patch", 900.0, 300.0, o); // slot 1
    put(&mut w, "heat_patch", 900.0, 500.0, o); // slot 2
    w.end_field(a, false); // free slot 0
    put(&mut w, "heat_patch", 300.0, 500.0, o); // reuses slot 0 with a newer serial
    put(&mut w, "wake", 360.0, 500.0, o); // slot 3, overlapping it
    reactions(&mut w);
    let mut fired = 0;
    for _ in 0..60 {
        w.step();
        fired += reactions(&mut w).len();
    }
    assert_eq!(fired, 1, "the pair stays on cooldown");
}

#[test]
fn repeating_the_route_in_place_is_not_cut_off_by_lineage() {
    // S2 selection so each Vent picks the Steam at the aim point, not the patch.
    let cfg = game_core::WorldConfig {
        manipulate_select: 1,
        ..*World::from_map(test_pack(), "test_arena", 3)
            .unwrap()
            .config()
    };
    let mut w = World::new(cfg, test_pack());
    let p = caster(&mut w, 500.0, 900.0, 0);
    let o = origin(&w, p);
    put(&mut w, "heat_patch", 500.0, 700.0, o);
    let steam_spot = Vec2::new(560.0, 700.0);
    put(&mut w, "wake", steam_spot.x, steam_spot.y, o);
    for cycle in 0..3 {
        steps(&mut w, 2);
        assert_eq!(
            fields_named(&w, "steam").len(),
            1,
            "cycle {cycle}: Steam formed"
        );
        let d = steam_spot - w.entity(p).unwrap().pos;
        press(&mut w, p, "manipulate", d * (1.0 / 220.0));
        steps(&mut w, 30); // vent; the wet residue meets the patch again
    }
}

// --- M5b: Earth Fault ---

/// Player carrying exactly `elements` (first active).
fn caster_with(w: &mut World, x: f32, y: f32, elements: &[u16]) -> EntityId {
    let p = spawn(w, "player", x, y);
    for &e in elements {
        cmd(
            w,
            p,
            CommandKind::GrantElement {
                element: ElementId(e),
            },
        );
    }
    w.step();
    p
}

#[test]
fn fault_ruptures_along_aim_and_shoves_away_from_its_axis() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[2]); // earth
                                                     // Rupture runs right from x 320 to 520 along y 800. Two bulwarks on either side
                                                     // and a light swarm: displacement is perpendicular and scaled by mass.
    let above = spawn(&mut w, "bulwark", 420.0, 785.0);
    let below = spawn(&mut w, "bulwark", 440.0, 815.0);
    let light = spawn(&mut w, "swarm", 480.0, 790.0);
    let ally = spawn(&mut w, "ally", 360.0, 800.0);
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    let mut vy = (0.0f32, 0.0f32, 0.0f32);
    for _ in 0..12 {
        w.step();
        let g = |id| w.entity(id).map_or(0.0, |e| e.vel.y);
        vy = (vy.0.min(g(above)), vy.1.max(g(below)), vy.2.min(g(light)));
    }
    assert!(vy.0 < -100.0, "above the axis pushed up ({})", vy.0);
    assert!(vy.1 > 100.0, "below the axis pushed down ({})", vy.1);
    assert!(
        w.entity(light).is_none() || vy.2 < 2.0 * vy.0,
        "light body (mass 1 vs 3) flies further"
    );
    assert_eq!(w.entity(ally).unwrap().health, 80, "allies are not hit");
    let line = w.pack().phenomenon("fault_line").unwrap();
    let f = w
        .fields()
        .iter()
        .find(|(_, f)| f.def == line)
        .map(|(_, f)| f.clone())
        .expect("rupture marked");
    assert!(
        f.angle.abs() < 1e-4 && (f.pos - Vec2::new(420.0, 800.0)).length() < 1.0,
        "{:?} {}",
        f.pos,
        f.angle
    );
    steps(&mut w, 40);
    assert!(
        fields_named(&w, "fault_line").is_empty(),
        "short-lived rupture expired"
    );
}

#[test]
fn fault_through_heat_becomes_a_damaging_magma_seam_signature() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[2]);
    let o = origin(&w, p);
    let patch = put(&mut w, "heat_patch", 450.0, 800.0, o); // on the rupture's path
    let b = spawn(&mut w, "bulwark", 500.0, 760.0);
    reactions(&mut w);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 12);
    assert!(
        w.fields().get(patch).is_none(),
        "the heat source was consumed"
    );
    let seam = fields_named(&w, "magma_seam");
    assert_eq!(seam.len(), 1, "signature: the rupture became a magma seam");
    assert!(fields_named(&w, "fault_line").is_empty());
    // Area denial, not obstruction: the bulwark walks onto it, burns, and is not blocked.
    let hp0 = w.entity(b).unwrap().health;
    steps(&mut w, 120);
    let e = w.entity(b).unwrap();
    assert!(e.health < hp0, "standing on the seam burns");
    assert!(w.map().unwrap().colliders.len() == 2, "no obstacle added");
}

#[test]
fn fault_through_wet_wake_becomes_a_slowing_mud_trench() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[2]);
    let o = origin(&w, p);
    put(&mut w, "wake", 450.0, 800.0, o);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 12);
    assert_eq!(fields_named(&w, "mud_trench").len(), 1);
    assert!(fields_named(&w, "wake").is_empty() && fields_named(&w, "steam").is_empty());
}

#[test]
fn vent_erupts_a_magma_seam() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[2, 0]); // earth, fire
    let o = origin(&w, p);
    put(&mut w, "heat_patch", 450.0, 800.0, o);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 30); // the Fault (26 ticks) finishes before the next press
    assert_eq!(fields_named(&w, "magma_seam").len(), 1);
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 }); // fire
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 8);
    assert!(fields_named(&w, "magma_seam").is_empty(), "vented");
}

// --- M5b: Air Carry/Turn, projectiles, crosswind ---

#[test]
fn carry_launches_mobile_fields_with_decaying_momentum() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[3]); // air
    let enemy_o = Origin {
        owner: EntityId::NONE,
        owner_team: Some(game_core::TeamId(1)),
        credited: EntityId::NONE,
        lineage: 2,
    };
    let steam = put(&mut w, "steam", 380.0, 800.0, enemy_o);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 6);
    let f = w.fields().get(steam).unwrap().clone();
    assert!(f.vel.x > 300.0, "launched along the aim ({:?})", f.vel);
    assert_eq!(
        (f.owner_team, f.credited, f.lineage),
        (Some(game_core::TeamId(0)), p, 0),
        "caster takes over"
    );
    steps(&mut w, 150);
    let g = w.fields().get(steam).unwrap();
    assert_eq!(g.vel, Vec2::ZERO, "momentum decayed to rest");
    assert!(
        g.pos.x > f.pos.x + 80.0,
        "travelled ({} -> {})",
        f.pos.x,
        g.pos.x
    );
}

#[test]
fn turned_hostile_projectile_hits_its_former_allies() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[3]);
    let foe = spawn(&mut w, "bulwark", 540.0, 800.0);
    // A hostile bolt flying at the player.
    let enemy_o = Origin {
        owner: foe,
        owner_team: Some(game_core::TeamId(1)),
        credited: foe,
        lineage: 0,
    };
    put(&mut w, "spit_bolt", 400.0, 800.0, enemy_o);
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0)); // turn it back
    let mut foe_hit_by_p = false;
    let hp0 = w.entity(p).unwrap().health;
    for _ in 0..90 {
        w.step();
        w.drain_events(&mut ev);
        for e in &ev {
            if let Event::Damaged {
                target, credited, ..
            } = *e
            {
                foe_hit_by_p |= target == foe && credited == p;
            }
        }
    }
    assert!(
        foe_hit_by_p,
        "the turned bolt hit the enemy, credited to the player"
    );
    assert_eq!(w.entity(p).unwrap().health, hp0, "and never hit the player");
}

#[test]
fn spitter_fires_projectiles_that_hit_the_player() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 300.0, 800.0);
    spawn(&mut w, "spitter", 500.0, 800.0);
    let hp0 = w.entity(p).unwrap().health;
    steps(&mut w, 120);
    assert!(w.entity(p).unwrap().health < hp0, "spit bolts landed");
}

#[test]
fn crosswind_pushes_bodies_along_its_lane() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[3]);
    let e = spawn(&mut w, "bulwark", 430.0, 820.0);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0)); // lane from x 320 to 540 along y 800
    let x0 = w.entity(e).unwrap().pos.x;
    steps(&mut w, 40);
    assert!(
        w.entity(e).unwrap().pos.x > x0 + 15.0,
        "carried along the lane"
    );
}

// --- M5b: environment source and Gravity data fixture ---

#[test]
fn pool_is_a_renewable_environment_source() {
    let mut w = test_map_world();
    assert_eq!(
        w.spawn_sources(),
        1,
        "the map's water source becomes a pool"
    );
    assert_eq!(w.spawn_sources(), 0, "once per world");
    let p = caster_with(&mut w, 700.0, 850.0, &[0, 1]); // fire, water
    let o = origin(&w, p);
    let patch = put(&mut w, "heat_patch", 780.0, 850.0, o); // at the pool's edge
    let mut made = 0;
    for _ in 0..200 {
        w.step();
        made += reactions(&mut w).len();
    }
    assert!(made >= 2, "the pool keeps making Steam ({made})");
    assert_eq!(fields_named(&w, "pool").len(), 1, "the pool persists");
    assert!(
        w.fields().get(patch).is_some(),
        "and so does the heat source"
    );
    // Water Draw pulls a fresh wake out of the pool instead of moving it.
    w.end_field(patch, true);
    for (id, f) in w
        .fields()
        .iter()
        .map(|(i, f)| (i, f.def))
        .collect::<Vec<_>>()
    {
        if f == w.pack().phenomenon("steam").unwrap() {
            w.end_field(id, true);
        }
    }
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    // Drag past the pool: S1 picks the pool on the ray, the destination is beyond it.
    let dest = Vec2::new(950.0, 850.0);
    let d = dest - w.entity(p).unwrap().pos;
    press(
        &mut w,
        p,
        "manipulate",
        (d * (1.0 / 260.0)).clamp_length(1.0),
    );
    steps(&mut w, 10);
    assert_eq!(fields_named(&w, "pool").len(), 1, "pool stays");
    assert!(
        w.fields()
            .iter()
            .any(|(_, f)| f.def == w.pack().phenomenon("wake").unwrap() && f.draw.is_some()),
        "a drawn wake left the pool"
    );
    let pool = w
        .fields()
        .iter()
        .find(|(_, f)| f.def == w.pack().phenomenon("pool").unwrap())
        .unwrap()
        .1
        .clone();
    steps(&mut w, 1000);
    assert!(
        w.fields().iter().any(|(_, f)| f.def == pool.def),
        "permanent: never expires"
    );
}

#[test]
fn gravity_fixture_interacts_through_existing_properties_with_no_new_rules() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[4]); // gravity (data-only element)
    let o = origin(&w, p);
    let steam = put(&mut w, "steam", 600.0, 760.0, o); // movable (on_carry)
    let b = spawn(&mut w, "bulwark", 580.0, 860.0);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0)); // well at x 520 (aim point), r 140
    steps(&mut w, 60);
    let well = Vec2::new(520.0, 800.0);
    let s = w.fields().get(steam).unwrap().pos;
    assert!(
        (s - well).length() < 20.0,
        "steam drifted into the well ({s:?})"
    );
    let d0 = (Vec2::new(580.0, 860.0) - well).length();
    let d1 = (w.entity(b).unwrap().pos - well).length();
    assert!(d1 < d0, "the bulwark was pulled in ({d0} -> {d1})");
    // No rule mentions gravity: the pack's rules are the same three/four as before.
    assert!(w
        .pack()
        .reactions()
        .iter()
        .all(|r| !r.name.contains("gravity")));
}

// --- M5b: six-pair opportunities (source-free, two equipped) ---
// Fire/Water: full_l1_l2_l3_route_steam_draw_vent_pressure_burst
// Fire/Earth: fault_through_heat_becomes_a_damaging_magma_seam_signature
// Water/Earth: fault_through_wet_wake_becomes_a_slowing_mud_trench
// Fire/Air, Water/Air, Earth/Air: below.

#[test]
fn pair_fire_air_carries_a_heat_patch_as_a_moving_fire_front() {
    let json = game_core::testing::TEST_PACK_JSON.replace(
        r#""lifetime": 300, "tags": ["hot"],"#,
        r#""lifetime": 300, "tags": ["hot", "mobile"], "on_carry": { "speed": 300, "drag": 1.6 },"#,
    );
    assert_ne!(json, game_core::testing::TEST_PACK_JSON);
    let pack = std::sync::Arc::new(game_core::Pack::from_json(&json).unwrap());
    let mut w = World::from_map(pack, "test_arena", 3).unwrap();
    let p = caster_with(&mut w, 300.0, 800.0, &[0, 3]); // fire, air
    press(&mut w, p, "control", Vec2::new(0.4, 0.0)); // patch ahead (x ~380)
    steps(&mut w, 12);
    let before = fields_named(&w, "heat_patch")[0];
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 60);
    let after = fields_named(&w, "heat_patch")[0];
    assert!(
        after.x > before.x + 100.0,
        "the fire front travelled ({} -> {})",
        before.x,
        after.x
    );
}

#[test]
fn pair_water_air_carries_a_wake_as_a_shoving_wave() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[1, 3]); // water, air
    let o = origin(&w, p);
    put(&mut w, "wake", 380.0, 800.0, o);
    let b = spawn(&mut w, "bulwark", 400.0, 800.0);
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    let x0 = w.entity(b).unwrap().pos.x;
    steps(&mut w, 30);
    assert!(
        w.entity(b).unwrap().pos.x > x0 + 30.0,
        "the travelling wave shoved the bulwark"
    );
}

#[test]
fn pair_earth_air_scatters_then_herds_with_a_crosswind() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[2, 3]); // earth, air
    let a = spawn(&mut w, "bulwark", 420.0, 785.0);
    let b = spawn(&mut w, "bulwark", 440.0, 815.0);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0)); // fault splits them apart
    steps(&mut w, 30);
    let gap_split = (w.entity(a).unwrap().pos - w.entity(b).unwrap().pos).length();
    assert!(gap_split > 50.0, "the fault split the pair ({gap_split})");
    // Then a crosswind lane herds whichever bodies it touches along one direction.
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    let xs0 = (w.entity(a).unwrap().pos.x, w.entity(b).unwrap().pos.x);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    steps(&mut w, 40);
    let moved = (w.entity(a).unwrap().pos.x - xs0.0).max(w.entity(b).unwrap().pos.x - xs0.1);
    assert!(
        moved > 10.0,
        "the crosswind herded a body along the lane ({moved})"
    );
}

// --- R51-C01: progressive (bending) Strike geometry ---

fn hp(w: &World, e: EntityId) -> f32 {
    w.entity(e).map_or(0.0, |e| e.health as f32)
}

#[test]
fn earth_strike_rolls_a_rupture_front_out_to_range_hitting_each_once() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[2]); // earth
    let near = spawn(&mut w, "bulwark", 360.0, 800.0);
    let far = spawn(&mut w, "bulwark", 500.0, 800.0); // 200 out: beyond any old strike
    let (h_near, h_far) = (hp(&w, near), hp(&w, far));
    press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
    steps(&mut w, 30);
    assert_eq!(
        h_near - hp(&w, near),
        15.0,
        "near target hit once as the front passed"
    );
    assert_eq!(
        h_far - hp(&w, far),
        15.0,
        "far target hit once when the front arrived"
    );
}

#[test]
fn air_strike_sweeps_across_targets_on_both_sides() {
    let mut w = test_map_world();
    let p = caster_with(&mut w, 300.0, 800.0, &[3]); // air
    let right = spawn(
        &mut w,
        "bulwark",
        300.0 + 100.0 * 0.5,
        800.0 - 100.0 * 0.866,
    ); // -60 deg
    let left = spawn(
        &mut w,
        "bulwark",
        300.0 + 100.0 * 0.5,
        800.0 + 100.0 * 0.866,
    ); // +60 deg
    let (hr, hl) = (hp(&w, right), hp(&w, left));
    press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
    steps(&mut w, 20);
    assert!(
        hr - hp(&w, right) > 0.0 && hl - hp(&w, left) > 0.0,
        "the sweep covered 110 + 50 deg"
    );
}

// Shipped Earth/Air strikes (not test-pack copies): both combo stages, chained.
const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

/// Shipped world with a player holding `element`, plus static dummies at the given
/// distances along +x from the player start. Returns (world, player, start, dummies).
fn shipped_strike_world(
    element: &str,
    dummies: &[(f32, f32)],
) -> (World, EntityId, Vec2, Vec<EntityId>) {
    let pack = std::sync::Arc::new(game_core::Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    w.set_loadout(p, &[pack.element(element).unwrap()]);
    let dummy = pack.archetype("dummy").unwrap();
    let ds = dummies
        .iter()
        .map(|&(dx, dy)| w.spawn_actor(dummy, start + Vec2::new(dx, dy)))
        .collect();
    (w, p, start, ds)
}

fn current_action_name(w: &World, p: EntityId) -> Option<String> {
    let id = w.entity(p)?.actions.as_ref()?.current.as_ref()?.action;
    Some(w.pack().action_def(id)?.name.clone())
}

/// Stage 1 now; stage 2 pressed when stage 1's cancel window opens. Returns the stage-2 name.
fn two_stage(w: &mut World, p: EntityId, first: &str) -> Option<String> {
    let aim = Vec2::new(1.0, 0.0);
    press(w, p, "strike", aim);
    let at = cancel_of(w, first);
    steps(w, at + 1);
    press(w, p, "strike", aim); // buffered if early; starts at the cancel window
    steps(w, 8);
    let name = current_action_name(w, p);
    run_out(w, p);
    name
}

#[test]
fn shipped_earth_strikes_roll_out_then_erupt_remote() {
    // On the axis: 40 px (front only) and 170 px (front 15 + eruption 20).
    let (mut w, p, _, d) = shipped_strike_world("earth", &[(40.0, 0.0), (170.0, 0.0)]);
    let full = hp(&w, d[0]);
    let stage2 = two_stage(&mut w, p, "earth_strike_1");
    assert_eq!(
        stage2.as_deref(),
        Some("earth_strike_2"),
        "stage 2 chains from the cancel window"
    );
    assert_eq!(
        full - hp(&w, d[0]),
        15.0,
        "near: rolled over by the front, spared by the remote eruption"
    );
    assert_eq!(
        full - hp(&w, d[1]),
        35.0,
        "far: the front reached it and the eruption landed on it"
    );
}

#[test]
fn shipped_air_strikes_sweep_wide_then_raise_a_dome() {
    // +-60 deg at 100 px: the sweep, then the dome. 220 px on the axis: beyond the dome.
    let (mut w, p, _, d) =
        shipped_strike_world("air", &[(50.0, -86.6), (50.0, 86.6), (220.0, 0.0)]);
    let full = hp(&w, d[0]);
    let stage2 = two_stage(&mut w, p, "air_strike_1");
    assert_eq!(
        stage2.as_deref(),
        Some("air_strike_2"),
        "stage 2 chains from the cancel window"
    );
    assert_eq!(
        full - hp(&w, d[0]),
        9.0 + 10.0,
        "sweep and dome on one side"
    );
    assert_eq!(full - hp(&w, d[1]), 9.0 + 10.0, "and the other");
    assert_eq!(full - hp(&w, d[2]), 0.0, "the dome stops at 180 px");
}

#[test]
fn element_variant_combo_continues_inside_the_base_window_after_recovery() {
    // Variants carry no combo_window of their own; the base's window (10) applies.
    let (mut w, p, _, _) = shipped_strike_world("earth", &[]);
    press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
    let first = ticks_of(&w, "earth_strike_1");
    steps(&mut w, first + 4); // no target, so no hitstop
    assert_eq!(current_action_name(&w, p), None, "stage 1 finished");
    press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
    steps(&mut w, 1);
    assert_eq!(
        current_action_name(&w, p).as_deref(),
        Some("earth_strike_2")
    );
}

// --- R51-C01 owner answers 2, 4, 5: Fire/Water stages, piercing waves, finishers ---

fn shipped_loadout_world(
    elements: &[&str],
    dummies: &[(f32, f32)],
) -> (World, EntityId, Vec<EntityId>) {
    let (mut w, p, _, d) = shipped_strike_world(elements[0], dummies);
    let els: Vec<_> = elements
        .iter()
        .map(|n| w.pack().element(n).unwrap())
        .collect();
    w.set_loadout(p, &els);
    (w, p, d)
}

/// Presses Strike every 2 ticks until the third stage starts, then lets it play out.
/// Returns the action names seen, in order.
fn chain_to_finisher(w: &mut World, p: EntityId) -> Vec<String> {
    let mut seen: Vec<String> = Vec::new();
    let mut after = 0; // ticks since the finisher ended: its wave and residue play out
    for i in 0..900 {
        let at_finisher = seen.last().is_some_and(|n| n.ends_with("_3"));
        if !at_finisher && i % 2 == 0 {
            press(w, p, "strike", Vec2::new(1.0, 0.0));
        }
        w.step();
        match current_action_name(w, p) {
            Some(n) => {
                if seen.last() != Some(&n) {
                    seen.push(n);
                }
            }
            None if at_finisher => {
                after += 1;
                if after >= 60 {
                    break;
                }
            }
            None => {}
        }
    }
    seen
}

#[test]
fn shipped_fire_stage_one_extends_as_a_narrow_stream() {
    // Water stage 1 became a sweep (M61-D12): `water_strikes_sweep_left_to_right_then_back`.
    {
        let (el, reach) = ("fire", 150.0);
        // On the axis at `reach` (hit); 60 px out at 40 deg (outside the narrow stream).
        let side = Vec2::from_angle(40f32.to_radians()) * 60.0;
        let (mut w, p, d) = shipped_loadout_world(&[el], &[(reach, 0.0), (side.x, side.y)]);
        let full = hp(&w, d[0]);
        press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
        steps(&mut w, 30);
        assert_eq!(
            full - hp(&w, d[0]),
            12.0,
            "{el}: the stream extended to {reach}"
        );
        assert_eq!(
            hp(&w, d[1]),
            full,
            "{el}: narrow, misses 40 deg off the aim"
        );
    }
}

#[test]
fn shipped_fire_stage_two_sweeps_both_sides() {
    // Water's return sweep is covered by `water_strikes_sweep_left_to_right_then_back`.
    {
        let el = "fire";
        // +-70 deg at 100 px: outside stage 1's narrow stream, inside stage 2's sweep.
        let a = Vec2::from_angle(70f32.to_radians()) * 100.0;
        let (mut w, p, d) = shipped_loadout_world(&[el], &[(a.x, a.y), (a.x, -a.y)]);
        let full = hp(&w, d[0]);
        let stage2 = two_stage(&mut w, p, "fire_strike_1");
        assert_eq!(stage2, Some(format!("{el}_strike_2")));
        assert_eq!(full - hp(&w, d[0]), 14.0, "{el}: swept one side");
        assert_eq!(full - hp(&w, d[1]), 14.0, "{el}: and the other");
    }
}

#[test]
fn shipped_finishers_send_waves_out() {
    // A target 330 px out on the axis is beyond every stage-1/2 shape and the finisher's
    // close hitbox: only the travelling wave reaches it, once.
    for (el, wave_dmg) in [("fire", 18.0), ("water", 14.0), ("air", 12.0)] {
        let (mut w, p, d) = shipped_loadout_world(&[el], &[(330.0, 0.0)]);
        let full = hp(&w, d[0]);
        let seen = chain_to_finisher(&mut w, p);
        assert!(
            seen.contains(&format!("{el}_strike_3")),
            "{el}: reached the finisher ({seen:?})"
        );
        assert_eq!(
            full - hp(&w, d[0]),
            wave_dmg,
            "{el}: the wave travelled out and hit once"
        );
    }
    // Earth now upheaves along the aim (M61-D12): `earth_finisher_upheaves_along_the_aim_only`.
}

#[test]
fn finisher_residue_leaves_heat_and_wake_to_manipulate() {
    for (el, residue) in [("fire", "heat_patch"), ("water", "wake")] {
        let (mut w, p, _) = shipped_loadout_world(&[el], &[]);
        chain_to_finisher(&mut w, p);
        assert_eq!(
            fields_named(&w, residue).len(),
            1,
            "{el} finisher left a {residue}"
        );
    }
}

#[test]
fn piercing_wave_hits_each_body_once_and_spends_itself_after_the_cap() {
    // Three in a line: each takes exactly one wave hit.
    let (mut w, p, d) =
        shipped_loadout_world(&["fire"], &[(210.0, 0.0), (250.0, 0.0), (290.0, 0.0)]); // short of the patch the wave leaves
    let full = hp(&w, d[0]);
    chain_to_finisher(&mut w, p);
    for (i, &t) in d.iter().enumerate() {
        assert_eq!(full - hp(&w, t), 18.0, "body {i} hit exactly once");
    }
    // Seventeen packed in its path: sixteen are hit, then the wave ends.
    let pack: Vec<(f32, f32)> = (0..17)
        .map(|k| {
            (
                280.0 + 6.0 * k as f32,
                if k % 2 == 0 { 12.0 } else { -12.0 },
            )
        })
        .collect();
    let (mut w, p, d) = shipped_loadout_world(&["fire"], &pack);
    chain_to_finisher(&mut w, p);
    // by wave damage: the patch left where the wave spent itself only ticks for 3
    let hit = d.iter().filter(|&&t| full - hp(&w, t) >= 18.0).count();
    assert_eq!(
        hit,
        game_core::field::MAX_PIERCE_HITS,
        "the wave spends itself after the cap"
    );
}

#[test]
fn finisher_still_lands_its_close_hit_when_the_field_store_is_full() {
    let (mut w, p, d) = shipped_loadout_world(&["fire"], &[(40.0, 0.0), (330.0, 0.0)]);
    let cap = w.field_cap(false);
    let full = hp(&w, d[0]);
    let start = w.entity(p).unwrap().pos;
    let far = start + Vec2::new(-600.0, -600.0);
    while w.fields().iter().count() < cap {
        put(&mut w, "crosswind", far.x, far.y, Origin::ENVIRONMENT);
    }
    chain_to_finisher(&mut w, p);
    assert!(
        fields_named(&w, "fire_wave").is_empty(),
        "no room for the wave"
    );
    // Stream 12 + sweep 14 + finisher close hit 10.
    assert_eq!(
        full - hp(&w, d[0]),
        36.0,
        "the finisher's close hit still landed"
    );
    assert_eq!(hp(&w, d[1]), full, "and no wave reached far");
}

// The four element heavies (M6.1b, EH01) are covered in tests/heavy_dodge.rs.

#[test]
fn shipped_fixtures_have_one_earth_and_one_air_carrier() {
    let pack = game_core::Pack::from_json(SHIPPED).unwrap();
    let bulwark = pack
        .archetype_def(pack.archetype("bulwark").unwrap())
        .unwrap();
    for element in ["fire", "water", "earth", "air"] {
        let id = pack
            .archetype(&format!("carrier_{element}"))
            .expect("carrier archetype");
        let carrier = pack.archetype_def(id).unwrap();
        assert_eq!(carrier.offers_element, pack.element(element));
        assert_eq!(carrier.base_stats, bulwark.base_stats);
    }
    for encounter in pack.encounters() {
        let with_carriers =
            ["small_swarm", "swarm_rusher", "lanes"].contains(&encounter.name.as_str());
        let count = |name: &str| -> u32 {
            let id = pack.archetype(name);
            encounter
                .groups
                .iter()
                .filter(|g| Some(g.archetype) == id)
                .map(|g| g.count)
                .sum()
        };
        for element in ["earth", "air"] {
            assert_eq!(
                count(&format!("carrier_{element}")),
                u32::from(with_carriers),
                "{} {element}",
                encounter.name
            );
        }
        if !with_carriers {
            assert!(encounter.groups.iter().all(|g| pack
                .archetype_def(g.archetype)
                .unwrap()
                .offers_element
                .is_none()));
        }
    }
}

#[test]
fn m61_control_casts_spawn_the_selected_fields() {
    for (element, field, offset) in [
        ("fire", "flame_rampart", 240.0),
        ("earth", "stone_bastion", 150.0),
        ("water", "spring_pool", 240.0),
    ] {
        let (mut w, p, start, _) = shipped_strike_world(element, &[]);
        press(&mut w, p, "control", Vec2::new(1.0, 0.0));
        run_out(&mut w, p);
        assert!(
            w.pack().phenomenon(field).is_some(),
            "{element} needs {field}"
        );
        assert_eq!(fields_named(&w, field), [start + Vec2::new(offset, 0.0)]);
        if element == "water" {
            assert!(fields_named(&w, "wake").is_empty());
        }
        if element == "fire" {
            assert!(fields_named(&w, "heat_patch").is_empty());
        }
    }
}

#[test]
fn m61_rising_spring_draw_moves_the_cast_pool_without_carry() {
    let (mut w, p, _) = shipped_loadout_world(&["water", "air"], &[]);
    press(&mut w, p, "control", Vec2::new(0.5, 0.0));
    run_out(&mut w, p);
    let def = w.pack().phenomenon("spring_pool").unwrap();
    let (id, field) = w.fields().iter().find(|(_, f)| f.def == def).unwrap();
    let original = field.pos;

    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    run_out(&mut w, p);
    assert_eq!(w.fields().get(id).unwrap().pos, original);

    cmd(&mut w, p, CommandKind::SelectElement { index: 0 });
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    run_out(&mut w, p);
    let drawn = w.fields().get(id).unwrap();
    assert_eq!(drawn.def, def);
    assert_eq!(drawn.credited, p);
    assert!(drawn.pos.x > original.x);
    assert!(fields_named(&w, "wake").is_empty());

    let pos = drawn.pos;
    let fault = put(&mut w, "fault_line", pos.x, pos.y, Origin::ENVIRONMENT);
    w.step();
    assert!(w.fields().get(id).is_none());
    assert_eq!(
        w.fields().get(fault).unwrap().def,
        w.pack().phenomenon("mud_trench").unwrap()
    );
}

#[test]
fn m61_flame_rampart_vents_and_uses_existing_reactions() {
    let (mut w, p, start, _) = shipped_strike_world("fire", &[]);
    press(&mut w, p, "control", Vec2::new(0.5, 0.0));
    run_out(&mut w, p);
    let pos = start + Vec2::new(120.0, 0.0);
    let rampart = w.pack().phenomenon("flame_rampart").unwrap();
    let (id, field) = w.fields().iter().find(|(_, f)| f.def == rampart).unwrap();
    assert_eq!(field.credited, p);
    assert!(w.pack().phenomenon_def(rampart).unwrap().on_carry.is_none());

    let wet = put(&mut w, "flood_water", pos.x, pos.y, Origin::ENVIRONMENT);
    w.step();
    assert_eq!(
        w.fields().get(wet).unwrap().def,
        w.pack().phenomenon("steam").unwrap()
    );
    assert!(w.fields().get(id).is_some());
    w.end_field(wet, true);

    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    run_out(&mut w, p);
    assert!(w.fields().get(id).is_none(), "Vent consumed the curtain");

    let fault = put(&mut w, "fault_line", pos.x, pos.y, Origin::ENVIRONMENT);
    steps(&mut w, 23);
    press(&mut w, p, "control", Vec2::new(0.5, 0.0));
    run_out(&mut w, p);
    assert_eq!(
        w.fields().get(fault).unwrap().def,
        w.pack().phenomenon("magma_seam").unwrap()
    );
    assert!(fields_named(&w, "flame_rampart").is_empty());
}

#[test]
fn m61_control_fields_expire_and_respect_the_field_cap() {
    for (element, name, lifetime) in [
        ("fire", "flame_rampart", 420),
        ("earth", "stone_bastion", 150),
        ("water", "spring_pool", 420),
    ] {
        let (mut w, p, _, _) = shipped_strike_world(element, &[]);
        let aim = Vec2::new(1.0, 0.0);
        press(&mut w, p, "control", aim);
        run_out(&mut w, p);
        let def = w.pack().phenomenon(name).unwrap();
        let (id, field) = w.fields().iter().find(|(_, f)| f.def == def).unwrap();
        assert_eq!(field.remaining + field.age, lifetime);
        let remaining = field.remaining;
        steps(&mut w, remaining);
        assert!(w.fields().get(id).is_none());

        while w.fields().len() < w.field_cap(false) {
            put(&mut w, "crosswind", 200.0, 200.0, Origin::ENVIRONMENT);
        }
        press(&mut w, p, "control", aim);
        run_out(&mut w, p);
        assert!(fields_named(&w, name).is_empty());
    }
}

/// Earth caster at the graybox start with a Stone Bastion raised along +x (centre
/// `start + (150, 0)`, running along y). Returns the world, caster and start.
fn stone_bastion_world() -> (World, EntityId, Vec2) {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    run_out(&mut w, p);
    assert_eq!(
        fields_named(&w, "stone_bastion"),
        [start + Vec2::new(150.0, 0.0)]
    );
    (w, p, start)
}

/// Distance from `e` to the wall's surface (negative inside), for a wall at `c` along y.
fn wall_gap(w: &World, e: EntityId, c: Vec2) -> f32 {
    let b = w.entity(e).unwrap();
    let (a, z) = (c - Vec2::new(0.0, 130.0), c + Vec2::new(0.0, 130.0));
    game_core::phenomena::dist_point_segment(b.pos, a, z) - 40.0 - b.radius()
}

fn enemy_nav(w: &World, enemy: EntityId) -> &game_core::nav::FlowField {
    let team = w.entity(enemy).unwrap().team;
    (0..4)
        .find_map(|c| w.flow_field(team, c))
        .expect("enemy flow field")
}

#[test]
fn stone_bastion_is_solid_without_flow() {
    let w = shipped_strike_world("earth", &[]).0;
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let def = w.pack().phenomenon_def(def).unwrap();
    assert!(def.solid);
    assert_eq!(def.flow, 0.0);
}

#[test]
fn stone_bastion_blocks_enemies() {
    let (mut w, p, start) = stone_bastion_world();
    let wall = start + Vec2::new(150.0, 0.0);
    let swarm = spawn(&mut w, "swarm", start.x + 260.0, start.y);
    for t in 0..120 {
        if t == 40 {
            press(&mut w, p, "control", Vec2::new(1.0, 0.0)); // a second, overlapping wall
        }
        w.step();
        if w.entity(swarm).is_some() {
            assert!(
                wall_gap(&w, swarm, wall) >= -0.5,
                "tick {t}: enemy inside the wall"
            );
        }
    }
}

#[test]
fn stone_bastion_blocks_the_player() {
    let (mut w, p, start) = stone_bastion_world();
    for _ in 0..60 {
        cmd(&mut w, p, CommandKind::Move { x: 1.0, y: 0.0 });
        w.step();
    }
    let x = w.entity(p).unwrap().pos.x;
    assert!(
        x <= start.x + 150.0 - 40.0 - 14.0 + 0.5,
        "player crossed: {x}"
    );
}

#[test]
fn stone_bastion_expiry_clears_navigation() {
    let (mut w, _, start) = stone_bastion_world();
    let wall = start + Vec2::new(150.0, 0.0);
    let swarm = spawn(&mut w, "swarm", start.x + 600.0, start.y);
    w.step();
    let nav = enemy_nav(&w, swarm);
    assert!(
        !nav.walkable(nav.cell_of(wall)),
        "standing wall blocks navigation"
    );
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let left = w
        .fields()
        .iter()
        .map(|(_, f)| f)
        .find(|f| f.def == def)
        .unwrap()
        .remaining;
    steps(&mut w, left + 2);
    assert!(fields_named(&w, "stone_bastion").is_empty());
    let nav = enemy_nav(&w, swarm);
    assert!(
        nav.walkable(nav.cell_of(wall)),
        "expired wall no longer blocks"
    );
}

#[test]
fn full_field_store_makes_no_wall() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    let swarm = spawn(&mut w, "swarm", start.x + 600.0, start.y);
    while w.fields().len() < w.field_cap(false) {
        put(&mut w, "crosswind", 200.0, 200.0, Origin::ENVIRONMENT);
    }
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    steps(&mut w, 13);
    assert!(fields_named(&w, "stone_bastion").is_empty());
    let nav = enemy_nav(&w, swarm);
    assert!(nav.walkable(nav.cell_of(start + Vec2::new(150.0, 0.0))));
}

#[test]
fn solid_phenomena_reject_movement() {
    for (from, to) in [
        (
            r#""id": "stone_bastion","#,
            r#""id": "stone_bastion", "on_carry": { "speed": 300, "drag": 1.6 },"#,
        ),
        (
            r#""spawn": "stone_bastion", "at": "actor","#,
            r#""spawn": "stone_bastion", "at": "actor", "speed": 100,"#,
        ),
    ] {
        let json = SHIPPED.replace(from, to);
        assert_ne!(json, SHIPPED);
        let e = game_core::Pack::from_json(&json)
            .unwrap_err()
            .errors
            .join("\n");
        assert!(e.contains("solid"), "{e}");
    }
}

#[test]
fn stone_bastion_rises_and_moves_enemies_to_the_far_side() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    steps(&mut w, 20); // before the cast lands (contact 28)
    assert!(fields_named(&w, "stone_bastion").is_empty());
    // On the axis, on the caster's side, and on the far side of where the wall will rise.
    let swarms = [(150.0, 0.0), (130.0, 30.0), (170.0, -50.0)]
        .map(|(dx, dy)| spawn(&mut w, "swarm", start.x + dx, start.y + dy));
    for _ in 0..20 {
        w.step();
        if !fields_named(&w, "stone_bastion").is_empty() {
            break;
        }
    }
    assert!(!fields_named(&w, "stone_bastion").is_empty(), "wall rose");
    for s in swarms {
        let e = w.entity(s).unwrap();
        assert!(
            e.pos.x >= start.x + 150.0 + 40.0 + e.radius() - 0.5,
            "{s:?} left on the caster's side: {:?}",
            e.pos
        );
    }
}

#[test]
fn spit_bolt_stops_at_stone_bastion() {
    let (mut w, p, start) = stone_bastion_world();
    let before = hp(&w, p);
    let s = spawn(&mut w, "spitter", start.x + 330.0, start.y);
    press(&mut w, s, "strike", Vec2::new(-1.0, 0.0));
    let mut fired = false;
    for t in 0..90 {
        w.step();
        let bolts = fields_named(&w, "spit_bolt");
        fired |= !bolts.is_empty();
        assert!(
            bolts.iter().all(|b| b.x > start.x + 150.0 - 40.0),
            "tick {t}: a bolt passed the wall: {bolts:?}"
        );
    }
    assert!(fired, "the spitter fired");
    assert_eq!(hp(&w, p), before);
}

#[test]
fn own_fire_wave_stops_at_stone_bastion() {
    let (mut w, p, dummies) = shipped_loadout_world(&["earth", "fire"], &[(360.0, 0.0)]);
    let target_hp = hp(&w, dummies[0]);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    run_out(&mut w, p);
    assert_eq!(fields_named(&w, "stone_bastion").len(), 1);
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    let seen = chain_to_finisher(&mut w, p);
    assert!(seen.iter().any(|n| n == "fire_strike_3"), "{seen:?}");
    assert_eq!(
        hp(&w, dummies[0]),
        target_hp,
        "the wave went through the wall"
    );
}

#[test]
fn enemies_route_around_a_standing_stone_bastion() {
    let (mut w, _, start) = stone_bastion_world();
    let swarm = spawn(&mut w, "swarm", start.x + 250.0, start.y);
    // Pressing against the wall would keep it near the axis; routing takes it past a tip.
    let rounded = (0..120).any(|_| {
        w.step();
        w.entity(swarm)
            .is_some_and(|e| (e.pos.y - start.y).abs() > 130.0)
    });
    assert!(
        rounded,
        "enemy stalled at the wall: {:?}",
        w.entity(swarm).map(|e| e.pos)
    );
    assert_eq!(
        fields_named(&w, "stone_bastion").len(),
        1,
        "wall still standing"
    );
}

#[test]
fn a_rising_wall_never_moves_enemies_through_a_map_wall() {
    // Graybox map wall AABB (300, 500)–(900, 560); the stone wall rises across it.
    let pack = std::sync::Arc::new(game_core::Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let p = w.spawn_actor(pack.archetype("player").unwrap(), Vec2::new(600.0, 380.0));
    w.set_loadout(p, &[pack.element("earth").unwrap()]);
    press(&mut w, p, "control", Vec2::new(0.0, 1.0));
    run_out(&mut w, p);
    let swarm = spawn(&mut w, "swarm", 640.0, 492.0);
    for _ in 0..6 {
        w.step();
        if !fields_named(&w, "stone_bastion").is_empty() {
            break;
        }
    }
    assert_eq!(fields_named(&w, "stone_bastion"), [Vec2::new(600.0, 530.0)]);
    steps(&mut w, 3);
    let y = w.entity(swarm).unwrap().pos.y;
    assert!(y < 500.0, "enemy pushed through the map wall to y {y}");
}

// --- M61-D12: reconciled strike chains ---

/// Strikes pressed every 2 ticks until `ticks` pass (the chain advances in its cancel
/// windows). Returns, per dummy, the ticks on which it lost health.
fn strike_hit_ticks(w: &mut World, p: EntityId, d: &[EntityId], ticks: u32) -> Vec<Vec<u32>> {
    let mut out = vec![Vec::new(); d.len()];
    let mut last: Vec<f32> = d.iter().map(|&e| hp(w, e)).collect();
    for t in 0..ticks {
        if t % 2 == 0 {
            press(w, p, "strike", Vec2::new(1.0, 0.0));
        }
        w.step();
        for (i, &e) in d.iter().enumerate() {
            let now = hp(w, e);
            if now < last[i] {
                out[i].push(t);
            }
            last[i] = now;
        }
    }
    out
}

/// Polar offset in the caster's frame: +deg is toward the caster's right (y down).
fn at(deg: f32, dist: f32) -> (f32, f32) {
    let v = Vec2::from_angle(deg.to_radians()) * dist;
    (v.x, v.y)
}

#[test]
fn water_strikes_sweep_left_to_right_then_back() {
    // ±60° at 100 px: inside W01's sweep and W02's return; left is -60.
    let (mut w, p, d) = shipped_loadout_world(&["water"], &[at(-60.0, 100.0), at(60.0, 100.0)]);
    let hits = strike_hit_ticks(&mut w, p, &d, 100);
    let (left, right) = (&hits[0], &hits[1]);
    assert!(
        left.len() >= 2 && right.len() >= 2,
        "W01 and W02 both hit each side: {hits:?}"
    );
    assert!(left[0] < right[0], "W01 sweeps left to right: {hits:?}");
    assert!(right[1] < left[1], "W02 returns right to left: {hits:?}");
}

#[test]
fn water_finisher_breaks_as_a_broad_crest() {
    // 80 px off the axis at 330: outside the old r52 wave, inside the 200-long crest.
    let (mut w, p, d) = shipped_loadout_world(&["water"], &[(330.0, -80.0), (330.0, 80.0)]);
    let full = hp(&w, d[0]);
    let seen = chain_to_finisher(&mut w, p);
    assert!(seen.contains(&"water_strike_3".to_string()), "{seen:?}");
    assert_eq!(full - hp(&w, d[0]), 14.0, "crest reached the left, once");
    assert_eq!(full - hp(&w, d[1]), 14.0, "and the right");
}

#[test]
fn earth_second_strike_slides_a_slab_left_to_right() {
    // (120, ±90): beside the old remote circle at 170, inside the sliding slab.
    let (mut w, p, d) = shipped_loadout_world(&["earth"], &[(120.0, -90.0), (120.0, 90.0)]);
    let hits = strike_hit_ticks(&mut w, p, &d, 80);
    assert_eq!(
        (hits[0].len(), hits[1].len()),
        (1, 1),
        "one slab hit each: {hits:?}"
    );
    assert!(
        hits[0][0] < hits[1][0],
        "slides from the caster's left: {hits:?}"
    );
}

#[test]
fn earth_finisher_upheaves_along_the_aim_only() {
    // 25° off the aim at 225 px: only the directional upheaval reaches it. 180 px to the
    // side: the old all-round ring reached it; the upheaval does not.
    let (mut w, p, d) = shipped_loadout_world(&["earth"], &[at(25.0, 225.0), (0.0, 180.0)]);
    let full = [hp(&w, d[0]), hp(&w, d[1])];
    let seen = chain_to_finisher(&mut w, p);
    assert!(seen.contains(&"earth_strike_3".to_string()), "{seen:?}");
    assert_eq!(full[0] - hp(&w, d[0]), 22.0, "upheaval along the aim");
    assert_eq!(full[1] - hp(&w, d[1]), 0.0, "nothing to the side");
}

#[test]
fn air_second_strike_is_a_radial_dome() {
    // Behind the caster: no A01 sweep reaches it; the dome does, once.
    let (mut w, p, d) = shipped_loadout_world(&["air"], &[(-150.0, 0.0)]);
    let full = hp(&w, d[0]);
    let hits = strike_hit_ticks(&mut w, p, &d, 80);
    assert_eq!(hits[0].len(), 1, "{hits:?}");
    assert_eq!(full - hp(&w, d[0]), 10.0);
}

#[test]
fn air_finisher_sends_a_full_column_along_the_aim() {
    let (mut w, p, _) = shipped_loadout_world(&["air"], &[]);
    let def = w.pack().phenomenon("gale_column").unwrap();
    for _ in 0..120 {
        press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
        w.step();
        if let Some((_, f)) = w.fields().iter().find(|(_, f)| f.def == def) {
            assert!(f.angle.abs() < 1e-4, "column runs along the aim");
            assert!(f.vel.x > 0.0 && f.vel.y.abs() < 1e-3);
            return;
        }
    }
    panic!("no gale_column");
}

// --- M61-D13: A04 travelling vortex, W04 Draw feel ---

#[test]
fn spring_pool_draws_with_the_old_wake_force() {
    let w = shipped_strike_world("water", &[]).0;
    let def = w.pack().phenomenon("spring_pool").unwrap();
    let d = w.pack().phenomenon_def(def).unwrap().on_draw.unwrap();
    assert_eq!((d.speed, d.push), (260.0, 240.0));
    let flood = w.pack().phenomenon("flood_water").unwrap();
    let f = w.pack().phenomenon_def(flood).unwrap().on_draw.unwrap();
    assert_eq!(
        (f.speed, f.push),
        (200.0, 60.0),
        "the Ultimate's flood water is unchanged"
    );
}

#[test]
fn air_cyclone_travels_along_the_aim_and_carries_enemies() {
    let (mut w, p, start, _) = shipped_strike_world("air", &[]);
    let swarm = spawn(&mut w, "swarm", start.x + 260.0, start.y);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    run_out(&mut w, p);
    let first = fields_named(&w, "cyclone");
    assert_eq!(first.len(), 1, "one cyclone");
    assert!((first[0].y - start.y).abs() < 1e-3 && first[0].x >= start.x + 80.0);
    steps(&mut w, 60);
    let later = fields_named(&w, "cyclone");
    assert!(
        (later[0].x - first[0].x - 180.0).abs() < 4.0,
        "travels about 180 px per second: {first:?} -> {later:?}"
    );
    let pushed = (0..60).any(|_| {
        w.step();
        w.entity(swarm).is_some_and(|e| e.vel.x > 100.0)
    });
    assert!(
        pushed,
        "the travelling flow carries the enemy along the aim"
    );
    steps(&mut w, 150);
    assert!(fields_named(&w, "cyclone").is_empty(), "expires");
}

// --- PR #17 technical review: wall hardening ---

/// A wall at `c` facing `facing` (0 = runs along y, like a cast aimed along +x), spawned
/// by `owner` (or the environment).
fn raise_wall(w: &mut World, c: Vec2, facing: f32, owner: Option<EntityId>) {
    let angle = facing + std::f32::consts::FRAC_PI_2;
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let o = owner.map_or(Origin::ENVIRONMENT, |p| Origin {
        owner: p,
        owner_team: Some(w.entity(p).unwrap().team),
        credited: p,
        lineage: 0,
    });
    w.spawn_field_oriented(def, c, angle, o).unwrap();
}

/// True if any live projectile's shape reaches the point `p`.
fn projectile_reaches(w: &World, p: Vec2) -> Option<String> {
    w.fields().iter().find_map(|(_, f)| {
        let d = w.pack().phenomenon_def(f.def).unwrap();
        (d.projectile.is_some() && d.shape.touches(f.pos, f.angle, p, 0.0))
            .then(|| format!("{} at {:?}", d.name, f.pos))
    })
}

#[test]
fn a_rising_wall_refreshes_the_spatial_grid() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    let c = start + Vec2::new(150.0, 0.0);
    let swarm = spawn(&mut w, "swarm", c.x - 10.0, c.y);
    let mut found = Vec::new();
    w.query_radius(c, 300.0, &mut found); // the grid is now built
    raise_wall(&mut w, c, 0.0, Some(p));
    let moved = w.entity(swarm).unwrap().pos;
    assert!(moved.x > c.x + 50.0, "moved across grid cells: {moved:?}");
    w.query_radius(moved, 1.0, &mut found);
    assert_eq!(found, [swarm], "same-tick query at the new position");
}

#[test]
fn point_blank_finishers_never_reach_past_a_wall() {
    let mut past = Vec::new();
    for element in ["fire", "water", "air"] {
        let (mut w, p, start, _) = shipped_strike_world(element, &[]);
        // The caster (r14) hugs the near surface; nothing else is near.
        let c = start + Vec2::new(55.0, 0.0);
        raise_wall(&mut w, c, 0.0, None);
        let far_surface = Vec2::new(c.x + 40.0 + 0.5, c.y);
        let mut launched = false;
        for i in 0..140 {
            if i % 2 == 0 && i < 110 {
                press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
            }
            w.step();
            launched |= w
                .fields()
                .iter()
                .any(|(_, f)| w.pack().phenomenon_def(f.def).unwrap().projectile.is_some());
            // Neither reaching the far surface nor flying on beyond it.
            let beyond = w.fields().iter().find(|(_, f)| {
                w.pack().phenomenon_def(f.def).unwrap().projectile.is_some() && f.pos.x > c.x
            });
            if let Some(hit) = projectile_reaches(&w, far_surface)
                .or_else(|| beyond.map(|(_, f)| format!("centre at {:?}", f.pos)))
            {
                past.push(format!("{element} tick {i}: {hit}"));
                break;
            }
        }
        assert!(launched, "{element}: the finisher launched");
    }
    assert!(past.is_empty(), "reached past the wall: {past:?}");
}

/// Launches `element`'s finisher along `aim` at a wall `dist` ahead (rotated `tilt` from
/// square-on) with a dummy hugging its far side; returns the dummy's health lost.
fn finisher_through_wall(element: &str, aim: Vec2, dist: f32, tilt: f32) -> f32 {
    let (mut w, p, start, _) = shipped_strike_world(element, &[]);
    let aim = aim.normalize_or(Vec2::new(1.0, 0.0));
    let c = start + aim * dist;
    let angle = aim.y.atan2(aim.x) + tilt;
    raise_wall(&mut w, c, angle, None);
    // Behind the wall along the aim, its surface 1 px from the wall's far surface.
    let behind = (40.0 + 18.0 + 1.0) / tilt.cos();
    let dummy = w.spawn_actor(w.pack().archetype("dummy").unwrap(), c + aim * behind);
    let before = hp(&w, dummy);
    for i in 0..140 {
        if i % 2 == 0 && i < 110 {
            press(&mut w, p, "strike", aim);
        }
        w.step();
    }
    before - hp(&w, dummy)
}

#[test]
fn launched_waves_never_hit_behind_a_wall() {
    // 250 ahead: beyond every melee reach (≤ 230), so only the launched wave could hit.
    for element in ["fire", "water", "air"] {
        assert_eq!(
            finisher_through_wall(element, Vec2::new(1.0, 0.0), 250.0, 0.0),
            0.0,
            "{element} square-on"
        );
        assert_eq!(
            finisher_through_wall(element, Vec2::new(1.0, 0.0), 250.0, 45f32.to_radians()),
            0.0,
            "{element} oblique"
        );
    }
}

#[test]
fn attraction_never_drags_a_projectile_through_a_wall() {
    let (mut w, _, start, _) = shipped_strike_world("earth", &[]);
    let c = start + Vec2::new(200.0, 0.0);
    raise_wall(&mut w, c, 0.0, None);
    put(&mut w, "tempest", c.x + 150.0, c.y, Origin::ENVIRONMENT);
    for name in ["fire_wave", "tide_crest", "gale_column"] {
        put(&mut w, name, c.x - 120.0, c.y, Origin::ENVIRONMENT);
    }
    let far_surface = Vec2::new(c.x + 40.0 + 0.5, c.y);
    for i in 0..240 {
        w.step();
        if let Some(hit) = projectile_reaches(&w, far_surface) {
            panic!("tick {i}: {hit} pulled past the wall");
        }
    }
}

#[test]
fn a_wall_rising_on_a_projectile_breaks_it() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    let c = start + Vec2::new(150.0, 0.0);
    let swarm = spawn(&mut w, "swarm", c.x - 5.0, c.y);
    put(&mut w, "fire_wave", c.x + 5.0, c.y, Origin::ENVIRONMENT);
    raise_wall(&mut w, c, 0.0, Some(p));
    let before = hp(&w, swarm);
    steps(&mut w, 3);
    assert_eq!(hp(&w, swarm), before, "hit on the protected side");
}

#[test]
fn coincident_and_crossing_walls_leave_bodies_outside_both() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    let c = start + Vec2::new(200.0, 0.0);
    let walls = [(c, 0.0), (c, std::f32::consts::FRAC_PI_2)];
    raise_wall(&mut w, c, 0.0, Some(p));
    let a = spawn(&mut w, "swarm", c.x - 10.0, c.y + 80.0); // inside the second (crossing)
    let b = spawn(&mut w, "swarm", c.x + 60.0, c.y + 5.0); // inside the second, near the first
    raise_wall(&mut w, c, std::f32::consts::FRAC_PI_2, Some(p));
    raise_wall(&mut w, c, 0.0, Some(p)); // coincident with the first
    for e in [a, b] {
        let pos = w.entity(e).unwrap().pos;
        for (wc, angle) in walls {
            let along = Vec2::from_angle(angle + std::f32::consts::FRAC_PI_2) * 130.0;
            let d = game_core::phenomena::dist_point_segment(pos, wc - along, wc + along);
            assert!(d >= 40.0 + 10.0 - 0.01, "{e:?} at {pos:?} inside a wall");
        }
    }
}

#[test]
fn a_wall_against_the_arena_edge_moves_bodies_out_in_bounds() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    // Wall axis 50 from the left edge; caster on the open side, so far = the edge side.
    let c = Vec2::new(50.0, start.y);
    let swarm = spawn(&mut w, "swarm", 45.0, start.y);
    raise_wall(&mut w, c, 0.0, Some(p));
    for i in 0..30 {
        w.step();
        let e = w.entity(swarm).unwrap();
        let (cw, ch) = (w.config().width, w.config().height);
        assert!(
            e.pos.x.is_finite()
                && (10.0..=cw - 10.0).contains(&e.pos.x)
                && (10.0..=ch - 10.0).contains(&e.pos.y),
            "tick {i}: out of bounds at {:?}",
            e.pos
        );
    }
    // No room on the edge side: it rises out on the caster's side rather than staying inside.
    let e = w.entity(swarm).unwrap();
    assert!(
        e.pos.x >= c.x + 40.0 + 10.0 - 0.5,
        "left inside the wall at {:?}",
        e.pos
    );
}

#[test]
fn shipped_speeds_cannot_carry_a_body_through_a_wall_in_one_tick() {
    // A body is pushed out each tick to the side its centre is on; it tunnels only if one
    // tick carries its centre past the axis: speed * DT >= half-width + radius.
    let pack: serde_json::Value = serde_json::from_str(SHIPPED).unwrap();
    let mut speeds = Vec::new();
    fn collect(v: &serde_json::Value, out: &mut Vec<f64>) {
        match v {
            serde_json::Value::Object(m) => {
                for (k, x) in m {
                    let body = [
                        "max_speed",
                        "lunge_speed",
                        "knockback",
                        "impulse",
                        "push",
                        "pull",
                        "swirl",
                        "flow",
                    ];
                    if body.contains(&k.as_str()) {
                        out.extend(x.as_f64());
                    }
                    collect(x, out);
                }
            }
            serde_json::Value::Array(a) => a.iter().for_each(|x| collect(x, out)),
            _ => {}
        }
    }
    collect(&pack, &mut speeds);
    let fastest = speeds.into_iter().fold(0.0, f64::max);
    let w = shipped_strike_world("earth", &[]).0;
    let def = w.pack().phenomenon("stone_bastion").unwrap();
    let half = match w.pack().phenomenon_def(def).unwrap().shape {
        game_core::phenomena::Shape::Line { width, .. } => width as f64 / 2.0,
        s => panic!("{s:?}"),
    };
    let smallest_body = 4.0; // bouncer
    let limit = (half + smallest_body) * 60.0;
    assert!(
        fastest * 3.0 < limit,
        "fastest single velocity {fastest} vs limit {limit}"
    );
}

#[test]
fn a_dodge_into_a_wall_stops_at_it() {
    // Earth's Seismic Leap crosses walls (OD-14): tests/heavy_dodge.rs.
    for element in ["fire", "water", "air"] {
        let (mut w, p, start, _) = shipped_strike_world(element, &[]);
        let c = start + Vec2::new(70.0, 0.0);
        raise_wall(&mut w, c, 0.0, None);
        for _ in 0..4 {
            press(&mut w, p, "dodge", Vec2::new(1.0, 0.0));
            steps(&mut w, 20);
            assert!(
                w.entity(p).unwrap().pos.x <= c.x - 40.0 - 14.0 + 0.5,
                "{element}"
            );
        }
    }
}

#[test]
fn projectiles_still_stop_on_the_walls_last_tick() {
    let (mut w, _, start, _) = shipped_strike_world("earth", &[]);
    let c = start + Vec2::new(200.0, 0.0);
    raise_wall(&mut w, c, 0.0, None);
    let wall = w.pack().phenomenon("stone_bastion").unwrap();
    while w
        .fields()
        .iter()
        .any(|(_, f)| f.def == wall && f.remaining > 1)
    {
        w.step();
    }
    // One tick left: a wave overlapping it is stopped on the tick the wall expires.
    let wave = put(&mut w, "fire_wave", c.x - 60.0, c.y, Origin::ENVIRONMENT);
    w.step();
    assert!(
        fields_named(&w, "stone_bastion").is_empty(),
        "wall expired this tick"
    );
    assert!(
        w.fields().get(wave).unwrap().remaining <= 2,
        "stopped by the expiring wall"
    );
}

#[test]
fn point_blank_finishers_still_hit_between_caster_and_wall() {
    for element in ["fire", "water", "air"] {
        let (mut w, p, start, _) = shipped_strike_world(element, &[]);
        // Wall surface 110 ahead; a dummy (r18) between, beyond the finisher's 50 melee.
        raise_wall(&mut w, start + Vec2::new(150.0, 0.0), 0.0, None);
        let dummy = w.spawn_actor(
            w.pack().archetype("dummy").unwrap(),
            start + Vec2::new(85.0, 0.0),
        );
        let mut at_launch = None;
        for i in 0..140 {
            if i % 2 == 0 && i < 110 {
                press(&mut w, p, "strike", Vec2::new(1.0, 0.0));
            }
            w.step();
            let launched = w
                .fields()
                .iter()
                .any(|(_, f)| w.pack().phenomenon_def(f.def).unwrap().projectile.is_some());
            if launched && at_launch.is_none() {
                at_launch = Some(hp(&w, dummy));
            }
        }
        let at_launch = at_launch.unwrap_or_else(|| panic!("{element}: no launch"));
        assert!(
            hp(&w, dummy) < at_launch,
            "{element}: the wave missed the near side"
        );
    }
}

#[test]
fn a_wall_with_no_room_on_any_side_leaves_the_body_to_push_out_in_bounds() {
    let (mut w, p, start, _) = shipped_strike_world("earth", &[]);
    // Arena edge on the left; another wall (axis x 140) leaves no room on the right.
    raise_wall(&mut w, Vec2::new(140.0, start.y), 0.0, None);
    let swarm = spawn(&mut w, "swarm", 45.0, start.y);
    raise_wall(&mut w, Vec2::new(50.0, start.y), 0.0, Some(p));
    assert_eq!(
        w.entity(swarm).unwrap().pos,
        Vec2::new(45.0, start.y),
        "not moved"
    );
    let (cw, ch) = (w.config().width, w.config().height);
    for i in 0..60 {
        w.step();
        let e = w.entity(swarm).unwrap().pos;
        assert!(
            e.x.is_finite()
                && (10.0..=cw - 10.0).contains(&e.x)
                && (10.0..=ch - 10.0).contains(&e.y),
            "tick {i}: out of bounds at {e:?}"
        );
    }
}

// --- PR #17 final follow-up: projectile launch placement ---

/// Steps `ticks`, pressing `slot` along +x every 2 ticks for the first 60 (once if `once`).
/// Returns whether any projectile launched, and each one that appeared overlapping a wall
/// or with its centre outside the arena (a launch must be placed clear, or not at all).
fn launch_placements(w: &mut World, p: EntityId, slot: &str, once: bool) -> (bool, Vec<String>) {
    let mut seen = std::collections::HashSet::new();
    let (mut launched, mut bad) = (false, Vec::new());
    let wall = w.pack().phenomenon("stone_bastion").unwrap();
    for i in 0..120 {
        if if once { i == 0 } else { i % 2 == 0 && i < 60 } {
            press(w, p, slot, Vec2::new(1.0, 0.0));
        }
        w.step();
        let walls: Vec<_> = w
            .fields()
            .iter()
            .filter(|(_, f)| f.def == wall)
            .map(|(_, f)| (f.pos, f.angle))
            .collect();
        let wall_shape = w.pack().phenomenon_def(wall).unwrap().shape;
        let (cw, ch) = (w.config().width, w.config().height);
        for (id, f) in w.fields().iter() {
            let d = w.pack().phenomenon_def(f.def).unwrap();
            if d.projectile.is_none() || !seen.insert(id) {
                continue;
            }
            launched = true;
            let across = walls
                .iter()
                .any(|&(c, a)| d.shape.overlaps(f.pos, f.angle, &wall_shape, c, a));
            let outside = !(0.0..=cw).contains(&f.pos.x) || !(0.0..=ch).contains(&f.pos.y);
            if across || outside {
                bad.push(format!("tick {i}: {} placed at {:?}", d.name, f.pos));
            }
        }
    }
    (launched, bad)
}

#[test]
fn a_long_shot_between_two_walls_is_never_placed_across_one() {
    let (mut w, p, start, _) = shipped_strike_world("air", &[]);
    // Hugging the wall ahead; the back-off would put the column across the one behind.
    raise_wall(&mut w, start + Vec2::new(55.0, 0.0), 0.0, None);
    raise_wall(&mut w, start + Vec2::new(-150.0, 0.0), 0.0, None);
    let (_, bad) = launch_placements(&mut w, p, "strike", false);
    assert!(bad.is_empty(), "{bad:?}");
}

#[test]
fn a_backed_off_shot_is_never_clamped_into_a_wall_at_the_arena_edge() {
    let pack = std::sync::Arc::new(game_core::Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let y = w.map().unwrap().player_start.y;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), Vec2::new(20.0, y));
    w.set_loadout(p, &[pack.element("air").unwrap()]);
    raise_wall(&mut w, Vec2::new(75.0, y), 0.0, None);
    let (_, bad) = launch_placements(&mut w, p, "strike", false);
    assert!(bad.is_empty(), "{bad:?}");
}

#[test]
fn a_shot_with_no_clear_launch_position_is_not_placed() {
    for element in ["fire", "water", "air"] {
        let (mut w, p, start, _) = shipped_strike_world(element, &[]);
        // Walls hugging the caster on both sides: no clear spot anywhere along the line.
        raise_wall(&mut w, start + Vec2::new(55.0, 0.0), 0.0, None);
        raise_wall(&mut w, start + Vec2::new(-55.0, 0.0), 0.0, None);
        let (_, bad) = launch_placements(&mut w, p, "strike", false);
        assert!(bad.is_empty(), "{element}: {bad:?}");
    }
}

#[test]
fn a_charged_fire_ultimate_against_a_wall_stays_on_the_near_side() {
    let (mut w, p, start, _) = shipped_strike_world("fire", &[]);
    raise_wall(&mut w, start + Vec2::new(55.0, 0.0), 0.0, None);
    let behind = w.spawn_actor(
        w.pack().archetype("dummy").unwrap(),
        start + Vec2::new(55.0 + 40.0 + 18.0 + 1.0, 0.0),
    );
    // Charge the meter by dealing 100 damage to a temporary dummy.
    let d = w.spawn_actor(
        w.pack().archetype("dummy").unwrap(),
        Vec2::new(100.0, 100.0),
    );
    let team = w.entity(p).unwrap().team;
    w.deal_damage(game_core::Hit {
        target: d,
        amount: 100,
        owner: p,
        owner_team: Some(team),
        credited: p,
        meter: true,
    });
    w.despawn(d);
    let before = hp(&w, behind);
    let (launched, bad) = launch_placements(&mut w, p, "ultimate", true);
    assert!(launched, "the Ultimate cast");
    assert!(bad.is_empty(), "{bad:?}");
    assert_eq!(hp(&w, behind), before, "hit behind the wall");
}

// --- PR #17 owner clarification: ranged enemies keep firing at a wall ---

#[test]
fn a_spitter_keeps_firing_into_a_stone_bastion_on_its_own() {
    let (mut w, p, start) = stone_bastion_world(); // wall at +150, standing ~138 more ticks
    let before = hp(&w, p);
    // In range (260 edge to edge), the wall squarely between; no commands are sent to it.
    let s = spawn(&mut w, "spitter", start.x + 280.0, start.y);
    let (mut fired, mut bolts_stopped) = (false, true);
    for _ in 0..90 {
        w.step();
        let bolts = fields_named(&w, "spit_bolt");
        fired |= !bolts.is_empty();
        bolts_stopped &= bolts.iter().all(|b| b.x > start.x + 150.0 - 40.0);
    }
    assert!(fired, "the spitter held its fire behind the wall");
    assert!(bolts_stopped, "a bolt passed the wall");
    assert_eq!(hp(&w, p), before, "the player behind the wall was hit");
    assert!(
        w.entity(s).unwrap().pos.x > start.x + 150.0,
        "the spitter stayed on its side"
    );
}

/// A static map wall still holds a spitter back: it walks around instead of firing
/// through it (map walls do not stop projectiles, so firing would pass through).
#[test]
fn a_spitter_does_not_fire_across_a_map_wall() {
    // Graybox map wall AABB (300, 500)–(900, 560); the player above it, the spitter below.
    let pack = std::sync::Arc::new(game_core::Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let p = w.spawn_actor(pack.archetype("player").unwrap(), Vec2::new(600.0, 440.0));
    let before = hp(&w, p);
    spawn(&mut w, "spitter", 600.0, 640.0);
    for i in 0..90 {
        w.step();
        let bolts = fields_named(&w, "spit_bolt");
        assert!(
            bolts.iter().all(|b| b.y > 560.0),
            "tick {i}: a bolt crossed: {bolts:?}"
        );
    }
    assert_eq!(hp(&w, p), before);
}
