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
