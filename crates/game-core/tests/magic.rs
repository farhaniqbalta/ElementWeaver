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
