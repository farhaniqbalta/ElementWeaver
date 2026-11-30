//! R51-C02 element Ultimates: shared rules, field primitives and shipped content.

use game_core::field::{FieldId, Origin};
use game_core::testing::{archetype, TEST_PACK_JSON};
use game_core::world::{Event, World};
use game_core::{Command, CommandKind, ElementId, EntityId, Pack, Vec2};
use serde_json::{json, Value};
use std::sync::Arc;

/// The test pack after an edit, loaded.
fn pack_with(edit: impl FnOnce(&mut Value)) -> Result<Arc<Pack>, game_core::PackError> {
    let mut v: Value = serde_json::from_str(TEST_PACK_JSON).unwrap();
    edit(&mut v);
    Pack::from_json(&v.to_string()).map(Arc::new)
}

fn push(v: &mut Value, key: &str, item: Value) {
    v[key].as_array_mut().unwrap().push(item);
}

fn action<'a>(v: &'a mut Value, id: &str) -> &'a mut Value {
    v["actions"]
        .as_array_mut()
        .unwrap()
        .iter_mut()
        .find(|a| a["id"] == id)
        .unwrap()
}

#[test]
fn variant_with_a_different_meter_cost_is_rejected() {
    let err = pack_with(|v| {
        push(
            v,
            "actions",
            json!({ "id": "free_ult", "windup": 2, "active": 2, "recovery": 2 }),
        );
        action(v, "ultimate")["variants"] = json!({ "fire": "free_ult" });
    })
    .unwrap_err();
    assert!(
        format!("{err:?}").contains("meter_cost must match"),
        "{err:?}"
    );
}

// --- shared world helpers (test pack, test_arena) ---

fn world(pack: Arc<Pack>) -> World {
    World::from_map(pack, "test_arena", 3).unwrap()
}

fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
    let a = archetype(w, name);
    w.spawn_actor(a, Vec2::new(x, y))
}

fn origin(w: &World, owner: EntityId) -> Origin {
    Origin {
        owner,
        owner_team: w.entity(owner).map(|e| e.team),
        credited: owner,
        lineage: 0,
    }
}

fn put(w: &mut World, name: &str, x: f32, y: f32, o: Origin) -> FieldId {
    let def = w.pack().phenomenon(name).unwrap();
    w.spawn_field(def, Vec2::new(x, y), o).unwrap()
}

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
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

fn steps(w: &mut World, n: u32) {
    for _ in 0..n {
        w.step();
    }
}

fn meter(w: &World, p: EntityId) -> f32 {
    w.entity(p).unwrap().actions.as_ref().unwrap().meter
}

fn health(w: &World, e: EntityId) -> i32 {
    w.entity(e).map_or(0, |e| e.health)
}

/// Player at (300, 300) carrying `element`.
fn caster(w: &mut World, element: u16) -> EntityId {
    let p = spawn(w, "player", 300.0, 300.0);
    w.set_loadout(p, &[ElementId(element)]);
    p
}

/// A hot, movable patch that gives no meter (like an Ultimate's residue).
fn quiet_patch() -> Value {
    json!({ "id": "quiet_patch", "shape": { "circle": { "radius": 50 } }, "lifetime": 300,
            "tags": ["hot", "mobile"], "meter": false, "tick": { "every": 20, "damage": 2 },
            "on_vent": { "damage": 12, "impulse": 300, "radius": 90 }, "on_carry": { "speed": 300 } })
}

fn quiet_world() -> World {
    world(pack_with(|v| push(v, "phenomena", quiet_patch())).unwrap())
}

// --- Task 3: damage that gives no meter ---

#[test]
fn no_meter_phenomenon_damage_gives_no_meter() {
    let mut w = quiet_world();
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let d = spawn(&mut w, "dummy", 600.0, 300.0);
    let o = origin(&w, p);
    put(&mut w, "quiet_patch", 600.0, 300.0, o);
    let full = health(&w, d);
    steps(&mut w, 60);
    assert!(health(&w, d) < full, "the patch still damages");
    assert_eq!(meter(&w, p), 0.0);
}

#[test]
fn vent_burst_on_a_no_meter_patch_still_charges() {
    let mut w = quiet_world();
    let p = caster(&mut w, 0); // fire: Vent
    let o = origin(&w, p);
    put(&mut w, "quiet_patch", 420.0, 300.0, o);
    spawn(&mut w, "dummy", 480.0, 300.0);
    press(&mut w, p, "manipulate", Vec2::new(0.55, 0.0));
    steps(&mut w, 12);
    assert!(
        meter(&w, p) >= 12.0,
        "the burst is the caster's own hit: {}",
        meter(&w, p)
    );
}

#[test]
fn rupture_across_a_no_meter_patch_still_charges() {
    let mut w = quiet_world();
    let p = caster(&mut w, 2); // earth: Fault
    let o = origin(&w, p);
    put(&mut w, "quiet_patch", 420.0, 300.0, o);
    spawn(&mut w, "dummy", 420.0, 300.0);
    press(&mut w, p, "manipulate", Vec2::new(1.0, 0.0));
    steps(&mut w, 16);
    assert!(meter(&w, p) >= 6.0, "{}", meter(&w, p));
}

#[test]
fn no_meter_phenomenon_may_not_apply_a_damaging_status() {
    let err = pack_with(|v| {
        let mut p = quiet_patch();
        p["tick"] = json!({ "every": 20, "status": "burning", "status_ticks": 30 });
        push(v, "phenomena", p);
    })
    .unwrap_err();
    assert!(
        format!("{err:?}").contains("may not apply a damaging status"),
        "{err:?}"
    );
}

// --- Task 4: sources and reserved capacity ---

fn well_source() -> Value {
    json!({ "id": "well_source", "shape": { "circle": { "radius": 60 } }, "lifetime": 300, "source": true })
}

fn source_world(max: u32, reserved: u32) -> World {
    world(
        pack_with(|v| {
            v["rules"]["max_phenomena"] = json!(max);
            v["rules"]["reserved_phenomena"] = json!(reserved);
            push(v, "phenomena", well_source());
        })
        .unwrap(),
    )
}

fn spawn_named(w: &mut World, name: &str, x: f32, y: f32, o: Origin) -> Option<FieldId> {
    let def = w.pack().phenomenon(name).unwrap();
    w.spawn_field(def, Vec2::new(x, y), o)
}

#[test]
fn only_sources_may_use_reserved_slots() {
    let mut w = source_world(4, 2);
    let a = spawn(&mut w, "player", 100.0, 100.0);
    let b = spawn(&mut w, "player", 100.0, 200.0);
    let (oa, ob) = (origin(&w, a), origin(&w, b));
    assert!(spawn_named(&mut w, "crosswind", 600.0, 100.0, oa).is_some());
    assert!(spawn_named(&mut w, "crosswind", 600.0, 200.0, oa).is_some());
    assert!(
        spawn_named(&mut w, "crosswind", 600.0, 300.0, oa).is_none(),
        "effective cap 2"
    );
    assert!(spawn_named(&mut w, "well_source", 700.0, 100.0, oa).is_some());
    assert!(spawn_named(&mut w, "well_source", 700.0, 200.0, ob).is_some());
}

#[test]
fn recasting_replaces_your_own_source_only() {
    let mut w = source_world(8, 2);
    let a = spawn(&mut w, "player", 100.0, 100.0);
    let b = spawn(&mut w, "player", 100.0, 200.0);
    let (oa, ob) = (origin(&w, a), origin(&w, b));
    let first = spawn_named(&mut w, "well_source", 600.0, 100.0, oa).unwrap();
    let other = spawn_named(&mut w, "well_source", 600.0, 200.0, ob).unwrap();
    let second = spawn_named(&mut w, "well_source", 600.0, 300.0, oa).unwrap();
    assert!(w.fields().get(first).is_none());
    assert!(w.fields().get(second).is_some() && w.fields().get(other).is_some());
    assert_eq!(w.fields().iter().count(), 2);
}

#[test]
fn a_source_spawns_when_ordinary_fields_fill_the_store() {
    let mut w = source_world(6, 2);
    let a = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, a);
    while spawn_named(&mut w, "crosswind", 600.0, 100.0, o).is_some() {}
    assert!(spawn_named(&mut w, "well_source", 700.0, 100.0, o).is_some());
}

#[test]
fn reaction_preflight_uses_the_effective_cap() {
    let mut w = source_world(5, 2);
    let a = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, a);
    spawn_named(&mut w, "pool", 600.0, 300.0, Origin::ENVIRONMENT).unwrap();
    spawn_named(&mut w, "heat_patch", 680.0, 300.0, o).unwrap();
    spawn_named(&mut w, "crosswind", 100.0, 900.0, o).unwrap();
    w.step();
    assert_eq!(
        w.fields().iter().count(),
        3,
        "no Steam: only reserved slots are free"
    );
    assert!(w.reaction_capacity_blocked() > 0);
}

#[test]
fn rules_cannot_end_a_source() {
    let mut w = world(
        pack_with(|v| {
            push(v, "phenomena", well_source());
            push(
                v,
                "reactions",
                json!({ "id": "eat", "priority": 9, "a": { "def": "well_source" },
                "b": { "def": "wake" }, "outputs": [ { "consume": { "who": "a" } } ] }),
            );
        })
        .unwrap(),
    );
    let a = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, a);
    let src = put(&mut w, "well_source", 600.0, 300.0, o);
    put(&mut w, "wake", 620.0, 300.0, o);
    steps(&mut w, 5);
    assert!(w.fields().get(src).is_some());
}

#[test]
fn source_validation() {
    let expect = |edit: &dyn Fn(&mut Value)| {
        let err = pack_with(|v| {
            push(v, "phenomena", well_source());
            edit(v);
        })
        .expect_err("must be rejected");
        // "source:" is the validator's prefix (a parse error would also say "source").
        assert!(format!("{err:?}").contains("source:"), "{err:?}");
    };
    let src = |v: &mut Value, key: &str, val: Value| {
        v["phenomena"].as_array_mut().unwrap().last_mut().unwrap()[key] = val;
    };
    expect(&|v| src(v, "tags", json!(["hot"])));
    expect(&|v| src(v, "on_carry", json!({ "speed": 100 })));
    expect(&|v| src(v, "permanent", json!(true)));
    expect(&|v| {
        v["rules"]["max_phenomena"] = json!(4);
        v["rules"]["reserved_phenomena"] = json!(4);
    });
    let named = |v: &mut Value, key: &str, id: &str| -> usize {
        v[key]
            .as_array()
            .unwrap()
            .iter()
            .position(|x| x["id"] == id)
            .unwrap()
    };
    expect(&|v| {
        let i = named(v, "reactions", "pool_steam");
        v["reactions"][i]["outputs"] =
            json!([ { "spawn_field": { "phenomenon": "well_source", "at": "a" } } ]);
    });
    expect(&|v| {
        let i = named(v, "reactions", "steam");
        v["reactions"][i]["outputs"] =
            json!([ { "transform": { "who": "b", "into": "well_source" } } ]);
    });
    expect(&|v| {
        let i = named(v, "phenomena", "steam");
        v["phenomena"][i]["on_vent"]["residue"] = json!("well_source");
    });
    expect(&|v| {
        let i = named(v, "phenomena", "pool");
        v["phenomena"][i]["on_draw"]["spawn"] = json!("well_source");
    });
    expect(&|v| action(v, "earth_fault")["manipulate"]["rupture"]["spawn"] = json!("well_source"));
}

// --- Task 5: repeating emitter ---

fn dripper(rule: Value, meter: bool) -> Value {
    json!({ "id": "dripper", "shape": { "circle": { "radius": 20 } }, "lifetime": 100,
            "source": true, "meter": meter, "emit": [rule] })
}

fn drip_rule() -> Value {
    json!({ "every": 20, "count": 2, "at": [[40, 0], [0, 40], [-40, 0]], "spawn": "quiet_patch" })
}

fn emit_pack(
    rule: Value,
    meter: bool,
    edit: impl FnOnce(&mut Value),
) -> Result<Arc<Pack>, game_core::PackError> {
    pack_with(|v| {
        push(v, "phenomena", quiet_patch());
        push(v, "phenomena", dripper(rule, meter));
        edit(v);
    })
}

fn drip_at(w: &mut World, x: f32, y: f32, angle: f32, o: Origin) -> FieldId {
    let def = w.pack().phenomenon("dripper").unwrap();
    w.spawn_field_oriented(def, Vec2::new(x, y), angle, o)
        .unwrap()
}

/// Positions of `name` fields spawned by the events drained now.
fn born(w: &mut World, name: &str) -> Vec<Vec2> {
    let id = w.pack().phenomenon(name).unwrap();
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev.iter()
        .filter_map(|e| match *e {
            Event::FieldSpawned { field, def } if def == id => w.fields().get(field).map(|f| f.pos),
            _ => None,
        })
        .collect()
}

fn near(a: &[Vec2], b: &[(f32, f32)]) -> bool {
    a.len() == b.len()
        && a.iter()
            .zip(b)
            .all(|(p, &(x, y))| (*p - Vec2::new(x, y)).length() < 0.01)
}

#[test]
fn emitter_schedule_and_positions() {
    let mut w = world(emit_pack(drip_rule(), true, |_| {}).unwrap());
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    drip_at(&mut w, 500.0, 500.0, std::f32::consts::FRAC_PI_2, o);
    born(&mut w, "quiet_patch");
    // Entries (rotated a quarter turn): 0 = (500,540), 1 = (460,500), 2 = (500,460).
    let expected = [
        [(500.0, 540.0), (460.0, 500.0)],
        [(500.0, 460.0), (500.0, 540.0)],
        [(460.0, 500.0), (500.0, 460.0)],
    ];
    let mut total = 0;
    for tick in 1..=100u32 {
        w.step();
        let new = born(&mut w, "quiet_patch");
        total += new.len();
        if let Some(k) = [1u32, 21, 41].iter().position(|&t| t == tick) {
            assert!(near(&new, &expected[k]), "tick {tick}: {new:?}");
        }
    }
    assert_eq!(total, 10, "ages 1, 21, 41, 61, 81");
}

#[test]
fn final_tick_can_emit() {
    let rule = json!({ "every": 20, "start": 100, "at": [[40, 0]], "spawn": "quiet_patch" });
    let mut w = world(emit_pack(rule, true, |_| {}).unwrap());
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    let src = drip_at(&mut w, 500.0, 500.0, 0.0, o);
    steps(&mut w, 101);
    assert!(w.fields().get(src).is_none(), "expired");
    assert_eq!(w.fields().iter().count(), 1, "its final tick emitted");
}

#[test]
fn burst_hits_non_team_with_mass_and_no_meter() {
    let rule = json!({ "every": 100, "at": [[0, 0]], "burst": { "radius": 80, "damage": 7, "impulse": 300 } });
    let mut w = world(emit_pack(rule, false, |_| {}).unwrap());
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    let d = spawn(&mut w, "dummy", 600.0, 300.0);
    let b = spawn(&mut w, "bulwark", 660.0, 300.0);
    let ally = spawn(&mut w, "ally", 540.0, 300.0);
    let (hd, ha) = (health(&w, d), health(&w, ally));
    drip_at(&mut w, 600.0, 300.0, 0.0, o);
    w.step();
    assert_eq!(hd - health(&w, d), 7);
    assert_eq!(health(&w, ally), ha, "own team untouched");
    let v = w.entity(b).unwrap().vel.length();
    assert!((80.0..=105.0).contains(&v), "300 / mass 3: {v}");
    assert_eq!(meter(&w, p), 0.0);
}

#[test]
fn emissions_outside_the_arena_are_skipped() {
    let mut w = world(emit_pack(drip_rule(), true, |_| {}).unwrap());
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    drip_at(&mut w, 990.0, 500.0, 0.0, o); // entry 0 would land at x 1030
    steps(&mut w, 100);
    let id = w.pack().phenomenon("quiet_patch").unwrap();
    let xs: Vec<f32> = w
        .fields()
        .iter()
        .filter(|(_, f)| f.def == id)
        .map(|(_, f)| f.pos.x)
        .collect();
    assert!(!xs.is_empty());
    assert!(
        xs.iter().all(|&x| x < 999.0),
        "nothing piles on the wall: {xs:?}"
    );
}

#[test]
fn full_store_skips_children_and_counts_them() {
    let mut w = world(
        emit_pack(drip_rule(), true, |v| {
            v["rules"]["max_phenomena"] = json!(3)
        })
        .unwrap(),
    );
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    drip_at(&mut w, 500.0, 500.0, 0.0, o);
    put(&mut w, "crosswind", 100.0, 900.0, o);
    put(&mut w, "crosswind", 100.0, 800.0, o);
    w.step();
    assert_eq!(w.fields().iter().count(), 3);
    assert_eq!(w.refused_fields(), 2);
}

#[test]
fn emit_validation() {
    let reject = |rule: Value, edit: &dyn Fn(&mut Value)| {
        let err = emit_pack(rule, true, |v| edit(v)).expect_err("must be rejected");
        assert!(format!("{err:?}").contains("emit:"), "{err:?}");
    };
    let none = |_: &mut Value| {};
    reject(json!({ "every": 20, "at": [[0, 0]] }), &none);
    reject(
        json!({ "every": 20, "at": [], "spawn": "quiet_patch" }),
        &none,
    );
    let many: Vec<[i32; 2]> = (0..33).map(|i| [i, 0]).collect();
    reject(
        json!({ "every": 20, "at": many, "spawn": "quiet_patch" }),
        &none,
    );
    reject(
        json!({ "every": 0, "at": [[0, 0]], "spawn": "quiet_patch" }),
        &none,
    );
    // quiet_patch lives 300 ticks: every 4 would keep 75 alive.
    reject(
        json!({ "every": 4, "at": [[0, 0]], "spawn": "quiet_patch" }),
        &none,
    );
    // A child may not be a source or an emitter.
    reject(
        json!({ "every": 20, "at": [[0, 0]], "spawn": "well_source" }),
        &|v| push(v, "phenomena", well_source()),
    );
    reject(drip_rule(), &|v| {
        let i = v["phenomena"]
            .as_array()
            .unwrap()
            .iter()
            .position(|p| p["id"] == "quiet_patch")
            .unwrap();
        v["phenomena"][i]["emit"] = json!([ { "every": 50, "at": [[0, 0]], "spawn": "wake" } ]);
    });
}

#[test]
fn emitter_replays_identically() {
    let run = || {
        let mut w = world(emit_pack(drip_rule(), true, |_| {}).unwrap());
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let o = origin(&w, p);
        drip_at(&mut w, 500.0, 500.0, 0.3, o);
        steps(&mut w, 200);
        w.state_hash()
    };
    assert_eq!(run(), run());
}

// --- Task 6: wide travelling front ---

#[test]
fn output_turn_orients_the_field_but_not_its_velocity() {
    let pack = pack_with(|v| {
        push(v, "phenomena", json!({ "id": "bar", "shape": { "line": { "length": 100, "width": 20 } }, "lifetime": 100 }));
        push(v, "actions", json!({ "id": "cast_bar", "windup": 2, "active": 2, "recovery": 2,
            "outputs": [ { "spawn": "bar", "at": "actor", "offset": 50, "speed": 100, "turn_deg": 90 } ] }));
        action(v, "control_placeholder")["variants"]["fire"] = json!("cast_bar");
    })
    .unwrap();
    let mut w = world(pack);
    let p = caster(&mut w, 0);
    press(&mut w, p, "control", Vec2::new(1.0, 0.0));
    steps(&mut w, 4);
    let (_, f) = w.fields().iter().next().expect("spawned");
    assert!(
        (f.angle - std::f32::consts::FRAC_PI_2).abs() < 1e-4,
        "{}",
        f.angle
    );
    assert!(
        (f.vel - Vec2::new(100.0, 0.0)).length() < 0.01,
        "{:?}",
        f.vel
    );
}

fn wave(max_hits: u32) -> Value {
    json!({ "id": "wide_wave", "shape": { "circle": { "radius": 200 } }, "lifetime": 60,
            "projectile": { "damage": 5, "pierce": true, "max_hits": max_hits } })
}

#[test]
fn max_hits_limits_a_piercing_wave() {
    let mut w = world(pack_with(|v| push(v, "phenomena", wave(20))).unwrap());
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    let dummies: Vec<EntityId> = (0..25)
        .map(|i| {
            spawn(
                &mut w,
                "dummy",
                640.0 + 40.0 * (i % 5) as f32,
                220.0 + 40.0 * (i / 5) as f32,
            )
        })
        .collect();
    let full = health(&w, dummies[0]);
    let id = put(&mut w, "wide_wave", 720.0, 300.0, o);
    w.step();
    let hit = dummies.iter().filter(|&&d| health(&w, d) < full).count();
    assert_eq!(hit, 20);
    assert!(w.fields().get(id).is_none(), "spent");
}

#[test]
fn max_hits_out_of_range_is_rejected() {
    for bad in [0, 2000] {
        let err = pack_with(|v| push(v, "phenomena", wave(bad))).expect_err("rejected");
        assert!(
            format!("{err:?}").contains("max_hits in [1, 1024]"),
            "{err:?}"
        );
    }
}
