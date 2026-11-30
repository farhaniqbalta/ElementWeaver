//! R51-C02 element Ultimates: shared rules, field primitives and shipped content.

use game_core::field::{FieldId, Origin};
use game_core::testing::{archetype, TEST_PACK_JSON};
use game_core::world::World;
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
