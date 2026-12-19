//! R51-C02 element Ultimates: shared rules, field primitives and shipped content.

use game_core::field::{FieldId, Origin};
use game_core::testing::{archetype, TEST_PACK_JSON};
use game_core::world::{Event, Hit, World};
use game_core::{Command, CommandKind, ElementId, EntityId, Pack, TeamId, Vec2};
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
            Event::FieldSpawned { field, def, .. } if def == id => {
                w.fields().get(field).map(|f| f.pos)
            }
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

// --- Task 7: shipped Infernal Tide and Torrential Dominion ---

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

/// Shipped graybox world: the player at the start carrying `elements`, plus actors at
/// offsets from the start. Returns (world, player, start, targets).
fn shipped(
    elements: &[&str],
    targets: &[(&str, f32, f32)],
) -> (World, EntityId, Vec2, Vec<EntityId>) {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    game_core::testing::equip_old_moves(&mut w, p); // pre-M6.5a moves
    let els: Vec<ElementId> = elements.iter().map(|e| pack.element(e).unwrap()).collect();
    w.set_loadout(p, &els);
    let ts = targets
        .iter()
        .map(|&(a, dx, dy)| w.spawn_actor(pack.archetype(a).unwrap(), start + Vec2::new(dx, dy)))
        .collect();
    (w, p, start, ts)
}

/// Fill the Ultimate meter by dealing 100 damage to temporary dummies.
fn charge(w: &mut World, p: EntityId) {
    let dummy = w.pack().archetype("dummy").unwrap();
    let d = w.spawn_actor(dummy, Vec2::new(100.0, 100.0));
    let team = w.entity(p).unwrap().team;
    w.deal_damage(Hit {
        target: d,
        amount: 100,
        owner: p,
        owner_team: Some(team),
        credited: p,
        meter: true,
    });
    w.despawn(d);
    assert_eq!(meter(w, p), 100.0);
}

fn cast(w: &mut World, p: EntityId, aim: Vec2) {
    charge(w, p);
    press(w, p, "ultimate", aim);
}

fn fields_of(w: &World, name: &str) -> Vec<(FieldId, Vec2)> {
    let id = w.pack().phenomenon(name).unwrap();
    w.fields()
        .iter()
        .filter(|(_, f)| f.def == id)
        .map(|(i, f)| (i, f.pos))
        .collect()
}

fn n(w: &World, name: &str) -> usize {
    fields_of(w, name).len()
}

fn action_name(w: &World, p: EntityId) -> Option<String> {
    let id = w.entity(p)?.actions.as_ref()?.current.as_ref()?.action;
    Some(w.pack().action_def(id)?.name.clone())
}

fn drain(w: &mut World) -> Vec<Event> {
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    ev
}

const EAST: Vec2 = Vec2 { x: 1.0, y: 0.0 };

#[test]
fn infernal_tide_advances_and_hits_a_long_line_once() {
    let (mut w, p, _, t) = shipped(
        &["fire"],
        &[
            ("dummy", 150.0, 0.0),
            ("dummy", 500.0, 0.0),
            ("dummy", 900.0, 0.0),
            ("dummy", 300.0, 400.0),
        ],
    );
    cast(&mut w, p, EAST);
    let full = health(&w, t[3]);
    let mut front_hits: Vec<EntityId> = Vec::new();
    for _ in 0..260 {
        w.step();
        for e in drain(&mut w) {
            if let Event::Damaged {
                target, amount: 60, ..
            } = e
            {
                front_hits.push(target);
            }
        }
    }
    assert_eq!(
        front_hits,
        vec![t[0], t[1], t[2]],
        "each once, in order of arrival"
    );
    assert_eq!(health(&w, t[3]), full, "400 px off the line is untouched");
}

#[test]
fn infernal_tide_leaves_24_ember_patches() {
    let (mut w, p, _, _) = shipped(&["fire"], &[]);
    cast(&mut w, p, EAST);
    let mut born_total = 0;
    for _ in 0..320 {
        w.step();
        born_total += born(&mut w, "ember_patch").len();
    }
    assert_eq!(born_total, 24);
}

#[test]
fn infernal_tide_turns_every_wake_in_its_path_into_steam() {
    let (mut w, p, start, _) = shipped(&["fire"], &[]);
    let o = origin(&w, p);
    let mut wakes = 0;
    for x in [160.0, 300.0, 440.0, 580.0, 720.0, 860.0] {
        for y in [-200.0, -90.0, 0.0, 90.0, 200.0] {
            put(&mut w, "wake", start.x + x, start.y + y, o);
            wakes += 1;
        }
    }
    cast(&mut w, p, EAST);
    steps(&mut w, 240);
    assert_eq!(n(&w, "steam"), wakes, "every wake in the path became Steam");
}

#[test]
fn torrential_dominion_rains_for_12_seconds_with_bounded_water() {
    let (mut w, p, start, _) = shipped(&["water"], &[]);
    cast(&mut w, p, EAST);
    steps(&mut w, 66); // windup 50 (was 24)
    let storm = fields_of(&w, "torrent");
    assert_eq!(storm.len(), 1);
    assert!(
        (storm[0].1 - (start + Vec2::new(360.0, 0.0))).length() < 1.0,
        "at the aim point"
    );
    for tick in 66..1230u32 {
        w.step();
        let (rain, flood) = (n(&w, "rain_pool"), n(&w, "flood_water"));
        assert!(
            rain <= 6 && flood <= 3,
            "tick {tick}: rain {rain} flood {flood}"
        );
        if (126..746).contains(&tick) {
            assert!(rain >= 1, "tick {tick}: no rain water");
        }
        if tick == 726 {
            assert_eq!(n(&w, "torrent"), 1);
        }
        if tick == 791 {
            assert_eq!(n(&w, "torrent"), 0, "rain over");
            assert!(rain + flood > 0, "the ground stays wet");
        }
    }
    assert_eq!(n(&w, "rain_pool") + n(&w, "flood_water"), 0);
}

#[test]
fn torrential_dominion_deals_its_full_96_to_a_body_that_stays() {
    let (mut w, p, _, t) = shipped(&["water"], &[("dummy", 360.0, 0.0)]);
    cast(&mut w, p, EAST);
    steps(&mut w, 800);
    assert_eq!(200 - health(&w, t[0]), 96, "24 ticks of 4");
}

#[test]
fn consuming_the_storms_water_does_not_end_the_storm() {
    let (mut w, p, _, _) = shipped(&["water"], &[]);
    cast(&mut w, p, EAST);
    steps(&mut w, 200);
    for name in ["rain_pool", "flood_water"] {
        for (id, _) in fields_of(&w, name) {
            w.end_field(id, true);
        }
    }
    steps(&mut w, 60);
    assert_eq!(n(&w, "torrent"), 1);
    assert!(n(&w, "rain_pool") >= 1, "water keeps arriving");
}

#[test]
fn storm_fire_steam_vent_sequence() {
    let (mut w, p, start, _) = shipped(&["water", "fire"], &[]);
    cast(&mut w, p, EAST * 0.5); // storm 180 out, so some pools are within Vent's reach
    steps(&mut w, 176); // windup 50 (was 24)
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    let pool = fields_of(&w, "rain_pool")
        .into_iter()
        .map(|(_, at)| at)
        .min_by(|a, b| (*a - start).length().total_cmp(&(*b - start).length()))
        .unwrap();
    let o = origin(&w, p);
    let heat = put(&mut w, "heat_patch", pool.x, pool.y, o);
    steps(&mut w, 5);
    assert!(n(&w, "steam") >= 1, "Fire on storm water makes Steam");
    w.end_field(heat, false);
    let (steam, at) = fields_of(&w, "steam")[0];
    let to = at - w.entity(p).unwrap().pos;
    drain(&mut w);
    press(&mut w, p, "manipulate", to * (1.0 / 260.0));
    steps(&mut w, 30); // Vent lands at 18 (was 5)
    let vented = drain(&mut w)
        .iter()
        .any(|e| matches!(e, Event::Manipulate { verb: 0, source: Some(s), .. } if *s == steam));
    assert!(vented, "the Steam was vented");
    assert!(w.fields().get(steam).is_none());
    assert_eq!(n(&w, "torrent"), 1, "the storm rains on");
}

/// Each Ultimate's own damage returns nothing. Reactions do charge (policy A): see the
/// pool and Fire + Earth routes below.
#[test]
fn ultimates_do_not_refill_the_meter() {
    for element in ["fire", "water", "earth", "air"] {
        let mut targets = Vec::new();
        for i in 0..100 {
            targets.push((
                "dummy",
                120.0 + 40.0 * (i % 20) as f32,
                -80.0 + 40.0 * (i / 20) as f32,
            ));
        }
        let (mut w, p, _, t) = shipped(&[element], &targets);
        cast(&mut w, p, EAST);
        let before: i32 = t.iter().map(|&d| health(&w, d)).sum();
        steps(&mut w, 1200);
        let after: i32 = t.iter().map(|&d| health(&w, d)).sum();
        assert!(
            before - after > 1000,
            "{element}: the Ultimate hit hard ({})",
            before - after
        );
        assert_eq!(meter(&w, p), 0.0, "{element}");
    }
}

#[test]
fn ultimate_keeps_its_element_and_credit_after_swap_and_death() {
    let (mut w, p, _, _) = shipped(&["water", "fire"], &[("dummy", 360.0, 0.0)]);
    cast(&mut w, p, EAST);
    steps(&mut w, 60);
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    steps(&mut w, 10);
    let (storm, _) = fields_of(&w, "torrent")[0];
    w.despawn(p);
    drain(&mut w);
    steps(&mut w, 120);
    let f = w
        .fields()
        .get(storm)
        .expect("the storm outlives its caster");
    assert_eq!((f.owner, f.credited), (p, p));
    let ev = drain(&mut w);
    assert!(ev
        .iter()
        .any(|e| matches!(e, Event::Damaged { credited, amount: 4, .. } if *credited == p)));
    assert!(n(&w, "rain_pool") >= 1);
}

#[test]
fn meter_is_spent_once_and_only_when_the_cast_starts() {
    // Pressed during Strike recovery: buffered, spent once when it starts.
    let (mut w, p, _, _) = shipped(&["fire"], &[]);
    charge(&mut w, p);
    press(&mut w, p, "strike", EAST);
    steps(&mut w, 44); // the strike ends at 42; a press made earlier would expire from the buffer
    assert_eq!(meter(&w, p), 100.0);
    press(&mut w, p, "ultimate", EAST);
    let mut drops = 0;
    let mut last = meter(&w, p);
    for _ in 0..20 {
        w.step();
        if meter(&w, p) < last {
            drops += 1;
        }
        last = meter(&w, p);
    }
    assert_eq!((drops, last), (1, 0.0));
    assert_eq!(action_name(&w, p).as_deref(), Some("ult_fire"));

    // Committed during wind-up: no dodge before the effect, and clearing input keeps it.
    let (mut w, p, _, _) = shipped(&["fire"], &[]);
    cast(&mut w, p, EAST);
    steps(&mut w, 8);
    press(&mut w, p, "dodge", EAST);
    steps(&mut w, 2);
    assert_eq!(
        action_name(&w, p).as_deref(),
        Some("ult_fire"),
        "no dodge in wind-up"
    );
    cmd(&mut w, p, CommandKind::ClearInput);
    steps(&mut w, 54); // the effect lands at 60 (was 20)
    assert_eq!(n(&w, "inferno_front"), 1);
    press(&mut w, p, "dodge", EAST);
    steps(&mut w, 2);
    assert_eq!(
        action_name(&w, p).as_deref(),
        Some("dodge"),
        "dodge after the effect"
    );
}

/// Fill the store with ordinary fields far from the action.
fn fill_store(w: &mut World) {
    let def = w.pack().phenomenon("crosswind").unwrap();
    while w
        .spawn_field(def, Vec2::new(100.0, 1500.0), Origin::ENVIRONMENT)
        .is_some()
    {}
}

#[test]
fn infernal_tide_and_torrent_are_cast_even_when_the_store_is_full() {
    for (element, source) in [
        ("fire", "inferno_front"),
        ("water", "torrent"),
        ("earth", "cataclysm"),
        ("air", "tempest"),
    ] {
        let (mut w, p, _, _) = shipped(&[element], &[]);
        cast(&mut w, p, EAST);
        steps(&mut w, 15);
        fill_store(&mut w);
        steps(&mut w, 60); // the longest windup is 60
        assert_eq!(
            n(&w, source),
            1,
            "{element}: the reserved slots take the source"
        );
    }
}

#[test]
fn a_second_infernal_tide_replaces_the_first() {
    let (mut w, p, _, _) = shipped(&["fire"], &[]);
    cast(&mut w, p, EAST);
    steps(&mut w, 120); // windup 60, then the 110-tick cast ends
    let first = fields_of(&w, "inferno_front")[0].0;
    cast(&mut w, p, EAST);
    steps(&mut w, 70);
    let fronts = fields_of(&w, "inferno_front");
    assert_eq!(fronts.len(), 1);
    assert_ne!(fronts[0].0, first);
}

// --- Task 8: swirl ---

fn whirl(swirl: f32) -> Value {
    json!({ "id": "whirl", "shape": { "circle": { "radius": 200 } }, "lifetime": 100, "source": true, "swirl": swirl })
}

#[test]
fn swirl_moves_other_bodies_around_the_centre_by_mass_and_leaves_fields_alone() {
    let mut w = world(pack_with(|v| push(v, "phenomena", whirl(200.0))).unwrap());
    let p = spawn(&mut w, "player", 100.0, 100.0);
    let o = origin(&w, p);
    let s = spawn(&mut w, "swarm", 600.0, 300.0);
    let b = spawn(&mut w, "bulwark", 400.0, 300.0);
    let ally = spawn(&mut w, "ally", 500.0, 400.0);
    let d = spawn(&mut w, "dummy", 500.0, 200.0);
    let wake = put(&mut w, "wake", 500.0, 360.0, o);
    put(&mut w, "whirl", 500.0, 300.0, o);
    w.step();
    let vy = |w: &World, e| w.entity(e).unwrap().vel.y;
    assert!(vy(&w, s) >= 180.0, "{}", vy(&w, s));
    assert!((-70.0..=-50.0).contains(&vy(&w, b)), "{}", vy(&w, b));
    assert_eq!(w.entity(ally).unwrap().vel, Vec2::ZERO);
    assert_eq!(w.entity(d).unwrap().vel, Vec2::ZERO);
    assert_eq!(w.fields().get(wake).unwrap().pos, Vec2::new(500.0, 360.0));
}

#[test]
fn swirl_out_of_range_is_rejected() {
    let err = pack_with(|v| push(v, "phenomena", whirl(6000.0))).expect_err("rejected");
    assert!(format!("{err:?}").contains("swirl in [0, 5000]"), "{err:?}");
}

// --- Task 9: turning hostile projectiles ---

fn turner_world() -> World {
    world(
        pack_with(|v| {
            push(
                v,
                "phenomena",
                json!({ "id": "turner", "shape": { "circle": { "radius": 150 } },
                "lifetime": 300, "source": true, "turns_projectiles": true }),
            );
            push(
                v,
                "phenomena",
                json!({ "id": "front_source", "shape": { "circle": { "radius": 20 } },
                "lifetime": 100, "source": true, "projectile": { "damage": 1, "pierce": true } }),
            );
            push(
                v,
                "phenomena",
                json!({ "id": "slow_wave", "shape": { "circle": { "radius": 20 } },
                "lifetime": 100, "projectile": { "damage": 1, "pierce": true } }),
            );
        })
        .unwrap(),
    )
}

fn enemy_origin() -> Origin {
    Origin {
        owner: EntityId::NONE,
        owner_team: Some(TeamId(1)),
        credited: EntityId::NONE,
        lineage: 0,
    }
}

/// A spitter fires west into a player-owned turner at (500, 300). Returns the world, the
/// player and the bolt right after it was turned.
fn turned_bolt() -> (World, EntityId, FieldId) {
    let mut w = turner_world();
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let o = origin(&w, p);
    put(&mut w, "turner", 500.0, 300.0, o);
    let s = spawn(&mut w, "spitter", 700.0, 300.0);
    press(&mut w, s, "strike", Vec2::new(-1.0, 0.0));
    let bolt_def = w.pack().phenomenon("spit_bolt").unwrap();
    for _ in 0..60 {
        w.step();
        let team = w.entity(p).unwrap().team;
        let turned = w
            .fields()
            .iter()
            .find(|(_, f)| f.def == bolt_def && f.owner_team == Some(team));
        if let Some((id, _)) = turned {
            return (w, p, id);
        }
    }
    panic!("the bolt was never turned");
}

#[test]
fn hostile_bolt_changes_sides_once() {
    let (mut w, p, bolt) = turned_bolt();
    let f = w.fields().get(bolt).unwrap().clone();
    assert_eq!(f.credited, p);
    assert!(f.contributors.contains(&p));
    assert!(
        (f.vel.length() - 300.0).abs() < 0.5,
        "speed kept: {}",
        f.vel.length()
    );
    let radius = f.prev_pos.x - 500.0; // turned at its post-motion position
    assert!(radius.abs() > 100.0);
    assert!(
        f.vel.x.abs() < 40.0 && f.vel.y > 290.0,
        "tangent: {:?}",
        f.vel
    );
    for _ in 0..30 {
        w.step();
        if let Some(now) = w.fields().get(bolt) {
            assert_eq!(now.vel, f.vel, "turned only once");
        }
    }
}

#[test]
fn turned_bolt_charges_the_meter_when_it_hits() {
    let (mut w, p, bolt) = turned_bolt();
    let at = w.fields().get(bolt).unwrap().pos;
    let d = spawn(&mut w, "dummy", at.x, at.y + 70.0);
    let full = health(&w, d);
    steps(&mut w, 30);
    assert_eq!(full - health(&w, d), 9);
    assert_eq!(meter(&w, p), 9.0);
}

#[test]
fn own_team_projectiles_and_sources_are_not_turned() {
    let mut w = turner_world();
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let mate = spawn(&mut w, "ally", 900.0, 900.0);
    let (o, om) = (origin(&w, p), origin(&w, mate));
    put(&mut w, "turner", 500.0, 300.0, o);
    let own = put(&mut w, "spit_bolt", 520.0, 300.0, om);
    let src = put(&mut w, "front_source", 480.0, 300.0, enemy_origin());
    steps(&mut w, 3);
    assert_eq!(w.fields().get(own).unwrap().credited, mate);
    assert_eq!(w.fields().get(src).unwrap().owner_team, Some(TeamId(1)));
}

#[test]
fn turned_wave_keeps_its_hit_history() {
    let mut w = turner_world();
    let p = spawn(&mut w, "player", 100.0, 900.0);
    let ally = spawn(&mut w, "ally", 500.0, 300.0);
    let wave = put(&mut w, "slow_wave", 500.0, 300.0, enemy_origin());
    w.step();
    assert_eq!(w.fields().get(wave).unwrap().hit, vec![ally]);
    let o = origin(&w, p);
    put(&mut w, "turner", 500.0, 300.0, o);
    w.step();
    let f = w.fields().get(wave).unwrap();
    assert_eq!(f.credited, p);
    assert_eq!(f.hit, vec![ally]);
}

// --- Task 10: shipped Cataclysm and Tempest ---

#[test]
fn cataclysm_erupts_ten_times_in_sequence() {
    let (mut w, p, start, t) = shipped(&["earth"], &[("dummy", 120.0, 0.0), ("dummy", 780.0, 0.0)]);
    cast(&mut w, p, EAST);
    let (mut hits, mut craters, mut max_faults) = (Vec::new(), Vec::new(), 0);
    for tick in 0..260u32 {
        w.step();
        let faults = n(&w, "fault_line");
        max_faults = max_faults.max(faults);
        craters.extend(
            born(&mut w, "crater")
                .into_iter()
                .map(|at| (tick, at - start)),
        );
        // `born` drains events: read damage from health instead.
        for &d in &t {
            let lost = 200 - health(&w, d);
            if lost > 0 && !hits.iter().any(|&(e, _, _)| e == d) {
                hits.push((d, tick, lost));
            }
        }
    }
    assert_eq!(craters.len(), 10, "ten eruptions");
    assert!(
        craters.windows(2).all(|c| c[1].0 - c[0].0 == 18),
        "in sequence"
    );
    assert!((craters[9].1.x - 780.0).abs() < 1.0);
    assert_eq!(hits.len(), 2);
    assert!(
        hits[0].1 < 22 + 30,
        "first hit soon after the effect appears: {}",
        hits[0].1
    );
    assert!(hits[1].1 >= hits[0].1 + 150, "the far one much later");
    assert_eq!(200 - health(&w, t[0]), 45);
    assert_eq!(200 - health(&w, t[1]), 45);
    assert!((1..=3).contains(&max_faults));
}

#[test]
fn cataclysm_shoves_heavy_bodies_by_their_mass() {
    let (mut w, p, start, _) = shipped(&["earth"], &[]);
    cast(&mut w, p, EAST);
    steps(&mut w, 40); // first eruption (at 120) has passed
    let b = w.spawn_actor(
        w.pack().archetype("bulwark").unwrap(),
        start + Vec2::new(420.0, 0.0),
    );
    // The largest one-tick velocity change (it is walking the other way when hit).
    let mut kick: f32 = 0.0;
    let mut last = 0.0;
    for _ in 0..60 {
        w.step(); // the eruption at 340 catches it
        let v = w.entity(b).unwrap().vel.x;
        kick = kick.max(v - last);
        last = v;
    }
    assert!((140.0..=180.0).contains(&kick), "520 / mass 3: {kick}");
}

#[test]
fn cataclysm_over_embers_makes_magma_seam_and_over_water_makes_mud() {
    let (mut w, p, start, _) = shipped(&["earth"], &[]);
    let o = origin(&w, p);
    put(&mut w, "ember_patch", start.x + 340.0, start.y, o);
    put(&mut w, "rain_pool", start.x + 660.0, start.y + 120.0, o);
    let pool = put(
        &mut w,
        "pool",
        start.x + 440.0,
        start.y - 300.0,
        Origin::ENVIRONMENT,
    );
    cast(&mut w, p, EAST);
    steps(&mut w, 200);
    assert!(n(&w, "magma_seam") >= 1, "fault x heat");
    assert!(n(&w, "mud_trench") >= 1, "fault x water");
    assert!(w.fields().get(pool).is_some());
}

#[test]
fn tempest_gathers_spins_and_damages_for_ten_seconds() {
    let (mut w, p, start, t) = shipped(
        &["air"],
        &[
            ("bulwark", 380.0, 0.0),
            ("bulwark", -20.0, 0.0),
            ("dummy", 180.0, 0.0),
        ],
    );
    let centre = start + Vec2::new(180.0, 0.0);
    cast(&mut w, p, EAST * 0.5);
    steps(&mut w, 22);
    let dist = |w: &World, e: EntityId| (w.entity(e).unwrap().pos - centre).length();
    let before = (dist(&w, t[0]), dist(&w, t[1]));
    drain(&mut w);
    let mut ticks = 0;
    let mut swirled: f32 = 0.0;
    for step in 0..640u32 {
        w.step();
        for e in drain(&mut w) {
            if matches!(e, Event::Damaged { target, amount: 4, .. } if target == t[2]) {
                ticks += 1;
            }
        }
        if let Some(b) = w.entity(t[0]) {
            let r = b.pos - centre;
            let tangent = Vec2::new(-r.y, r.x).normalize_or(Vec2::ZERO);
            swirled = swirled.max(b.vel.dot(tangent));
        }
        if step == 90 {
            assert!(
                dist(&w, t[0]) < before.0 && dist(&w, t[1]) < before.1,
                "gathered"
            );
        }
        if step == 560 {
            assert_eq!(n(&w, "tempest"), 1);
        }
    }
    assert!(swirled > 40.0, "bodies circle: {swirled}");
    assert_eq!(ticks, 30, "4 damage every 20 ticks");
    assert_eq!(n(&w, "tempest"), 0);
}

#[test]
fn tempest_gathers_mobile_fields_so_they_react() {
    let (mut w, p, start, _) = shipped(&["air"], &[]);
    let centre = start + Vec2::new(180.0, 0.0);
    let o = origin(&w, p);
    put(&mut w, "wake", centre.x - 160.0, centre.y, o);
    put(&mut w, "heat_patch", centre.x + 160.0, centre.y, o);
    cast(&mut w, p, EAST * 0.5);
    steps(&mut w, 120);
    assert_eq!(n(&w, "steam"), 1);
    assert!(
        (fields_of(&w, "steam")[0].1 - centre).length() < 100.0,
        "met near the centre"
    );
}

#[test]
fn tempest_turns_a_spit_bolt() {
    let (mut w, p, _, t) = shipped(&["air"], &[("spitter", 520.0, 0.0)]);
    cast(&mut w, p, EAST * 0.5);
    steps(&mut w, 24);
    press(&mut w, t[0], "strike", Vec2::new(-1.0, 0.0));
    let team = w.entity(p).unwrap().team;
    let bolt = w.pack().phenomenon("spit_bolt").unwrap();
    let mut turned = false;
    for _ in 0..90 {
        w.step();
        turned |= w
            .fields()
            .iter()
            .any(|(_, f)| f.def == bolt && f.owner_team == Some(team));
    }
    assert!(turned);
}

// --- Task 12: integration ---

fn dummy_field(columns: u32) -> Vec<(&'static str, f32, f32)> {
    (0..columns * 5)
        .map(|i| {
            (
                "dummy",
                120.0 + 45.0 * (i % columns) as f32,
                -100.0 + 50.0 * (i / columns) as f32,
            )
        })
        .collect()
}

#[test]
fn all_four_overlap_without_errors_and_replay() {
    let run = || {
        let (mut w, p, start, _) = shipped(&["fire"], &dummy_field(16));
        let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
        let mut casters = vec![p];
        for (i, element) in ["water", "earth", "air"].iter().enumerate() {
            let at = start + Vec2::new(-30.0, 40.0 * (i as f32 + 1.0));
            let c = w.spawn_actor(pack.archetype("player").unwrap(), at);
            game_core::testing::equip_old_moves(&mut w, c); // pre-M6.5a moves
            w.set_loadout(c, &[pack.element(element).unwrap()]);
            casters.push(c);
        }
        for &c in &casters {
            cast(&mut w, c, EAST * 0.7);
        }
        steps(&mut w, 66); // every source is up by the longest windup (60) + 6
        for source in ["inferno_front", "torrent", "cataclysm", "tempest"] {
            assert_eq!(n(&w, source), 1, "{source} is live");
        }
        steps(&mut w, 1200);
        assert_eq!(
            n(&w, "torrent") + n(&w, "tempest") + n(&w, "cataclysm") + n(&w, "inferno_front"),
            0
        );
        (w.state_hash(), w.reaction_counters().0)
    };
    let (a, b) = (run(), run());
    assert_eq!(a, b);
    assert!(a.1 > 0, "they interact through the existing rules");
}

#[test]
fn two_ultimates_meter_report() {
    let (mut w, p, _, _) = shipped(&["water", "fire"], &dummy_field(16));
    cast(&mut w, p, EAST);
    steps(&mut w, 120);
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    cast(&mut w, p, EAST);
    steps(&mut w, 30);
    assert_eq!(meter(&w, p), 0.0, "setup: both cast");
    steps(&mut w, 1200);
    let m = meter(&w, p);
    eprintln!("two-Ultimate meter after both end (rain x embers): {m}");
    assert!(m.is_finite() && (0.0..=100.0).contains(&m));
}

#[test]
fn saturated_store_keeps_reactions_whole() {
    let (mut w, p, start, _) = shipped(&["water"], &[]);
    let o = origin(&w, p);
    put(
        &mut w,
        "pool",
        start.x + 600.0,
        start.y,
        Origin::ENVIRONMENT,
    );
    put(&mut w, "heat_patch", start.x + 690.0, start.y, o);
    fill_store(&mut w);
    cast(&mut w, p, EAST);
    steps(&mut w, 400);
    assert_eq!(n(&w, "torrent"), 1, "the cast is never lost");
    assert!(w.refused_fields() > 0, "water is skipped, and counted");
    assert!(
        w.reaction_capacity_blocked() > 0,
        "pool Steam waits instead of vanishing"
    );
    assert!(w.fields().len() <= w.field_cap(true));
}

// --- Final review: the front at the arena edge, and the meter near the pool ---

#[test]
fn infernal_tide_ends_at_the_wall_without_piling_embers() {
    // Cast south from (1200, 1000): the wall at y 1600 is closer than the front's reach.
    let (mut w, p, _, t) = shipped(&["fire"], &[("dummy", 0.0, 585.0)]);
    cast(&mut w, p, Vec2::new(0.0, 1.0));
    let mut embers: Vec<Vec2> = Vec::new();
    for _ in 0..200 {
        w.step();
        embers.extend(born(&mut w, "ember_patch"));
    }
    assert_eq!(n(&w, "inferno_front"), 0, "the front ends at the wall");
    assert!(!embers.is_empty());
    assert!(
        embers.iter().all(|e| e.y < 1599.0),
        "none on the wall: {embers:?}"
    );
    for (i, a) in embers.iter().enumerate() {
        assert!(
            embers[i + 1..].iter().all(|b| (*a - *b).length() > 1.0),
            "stacked at {a:?}"
        );
    }
    assert!(
        200 - health(&w, t[0]) >= 60,
        "a body by the wall is still hit"
    );
}

#[test]
fn a_front_cast_into_a_nearby_wall_still_hits_what_is_between() {
    let (mut w, _, _, _) = shipped(&["fire"], &[]);
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let p = w.spawn_actor(pack.archetype("player").unwrap(), Vec2::new(1200.0, 1550.0));
    game_core::testing::equip_old_moves(&mut w, p); // pre-M6.5a moves
    w.set_loadout(p, &[pack.element("fire").unwrap()]);
    let d = w.spawn_actor(pack.archetype("dummy").unwrap(), Vec2::new(1200.0, 1590.0));
    cast(&mut w, p, Vec2::new(0.0, 1.0));
    steps(&mut w, 100);
    assert!(200 - health(&w, d) >= 60, "{}", health(&w, d));
}

// Known behaviour awaiting the owner's decision (work/0018 §6). These pin the routes by
// which reaction damage refills the meter; a policy change should update them.

#[test]
fn known_a_fire_ultimate_beside_the_pool_refills_the_meter_through_steam() {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    w.spawn_sources();
    let pool = fields_of(&w, "pool")[0].1;
    let p = w.spawn_actor(
        pack.archetype("player").unwrap(),
        pool - Vec2::new(250.0, 0.0),
    );
    game_core::testing::equip_old_moves(&mut w, p); // pre-M6.5a moves
    w.set_loadout(p, &[pack.element("fire").unwrap()]);
    for d in [(-60.0, 0.0), (40.0, 50.0), (40.0, -50.0)] {
        w.spawn_actor(pack.archetype("dummy").unwrap(), pool + Vec2::new(d.0, d.1));
    }
    cast(&mut w, p, EAST * 0.7);
    steps(&mut w, 1400);
    assert_eq!(meter(&w, p), 100.0);
}

#[test]
fn known_fire_then_earth_refills_the_meter_through_the_magma_seam() {
    let targets: Vec<(&str, f32, f32)> = (0..10)
        .map(|i| {
            (
                "dummy",
                260.0 + 60.0 * (i % 5) as f32,
                -50.0 + 100.0 * (i / 5) as f32,
            )
        })
        .collect();
    let (mut w, p, _, _) = shipped(&["fire", "earth"], &targets);
    cast(&mut w, p, EAST);
    steps(&mut w, 100);
    cmd(&mut w, p, CommandKind::SelectElement { index: 1 });
    cast(&mut w, p, EAST);
    steps(&mut w, 1400);
    assert_eq!(meter(&w, p), 100.0);
}

// --- PR #13 technical follow-up: all four Ultimates under field saturation ---

/// The shipped pack plus an inert 1 px permanent field, used only to occupy slots.
fn shipped_with_filler() -> Arc<Pack> {
    let mut v: Value = serde_json::from_str(SHIPPED).unwrap();
    push(
        &mut v,
        "phenomena",
        json!({ "id": "test_filler", "shape": { "circle": { "radius": 1 } },
        "lifetime": 600, "permanent": true }),
    );
    Arc::new(Pack::from_json(&v.to_string()).unwrap())
}

/// Fill the ordinary capacity with fillers spread far from the action.
fn saturate(w: &mut World) {
    let def = w.pack().phenomenon("test_filler").unwrap();
    let mut i = 0;
    while w.fields().len() < w.field_cap(false) {
        let at = Vec2::new(20.0 + 5.0 * (i % 60) as f32, 1400.0 + 5.0 * (i / 60) as f32);
        w.spawn_field(def, at, Origin::ENVIRONMENT).expect("room");
        i += 1;
    }
}

#[test]
fn all_four_ultimates_under_saturation_stay_bounded_deterministic_and_counted() {
    let run = || {
        let pack = shipped_with_filler();
        let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
        let start = w.map().unwrap().player_start;
        let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
        game_core::testing::equip_old_moves(&mut w, p); // pre-M6.5a moves
        w.set_loadout(p, &[pack.element("fire").unwrap()]);
        let mut casters = vec![p];
        for (i, element) in ["water", "earth", "air"].iter().enumerate() {
            let at = start + Vec2::new(-30.0, 40.0 * (i as f32 + 1.0));
            let c = w.spawn_actor(pack.archetype("player").unwrap(), at);
            game_core::testing::equip_old_moves(&mut w, c); // pre-M6.5a moves
            w.set_loadout(c, &[pack.element(element).unwrap()]);
            casters.push(c);
        }
        let target = w.spawn_actor(
            pack.archetype("dummy").unwrap(),
            start + Vec2::new(90.0, 80.0),
        );
        for &c in &casters {
            cast(&mut w, c, EAST * 0.7);
        }
        saturate(&mut w);
        let (normal, hard) = (w.field_cap(false), w.field_cap(true));
        assert_eq!(w.fields().len(), normal);
        let before = w.refused_fields();
        let full = health(&w, target);
        drain(&mut w);
        let (mut peak, mut peak_sources, mut children, mut sources) = (0, 0, 0, 0);
        for _ in 0..900 {
            w.step();
            let live_sources = w
                .fields()
                .iter()
                .filter(|(_, f)| pack.phenomenon_def(f.def).unwrap().source)
                .count();
            peak = peak.max(w.fields().len());
            peak_sources = peak_sources.max(live_sources);
            assert!(w.fields().len() <= hard);
            for e in drain(&mut w) {
                if let Event::FieldSpawned { def, .. } = e {
                    if pack.phenomenon_def(def).unwrap().source {
                        sources += 1;
                    } else {
                        children += 1;
                    }
                }
            }
        }
        assert_eq!(
            (sources, peak_sources),
            (4, 4),
            "every cast landed in a reserved slot"
        );
        assert_eq!(peak, normal + 4);
        assert_eq!(children, 0, "no child fits");
        // Every scheduled child is counted: embers 8x3, rain 17 + flood 4, eruptions 10x2.
        assert_eq!(w.refused_fields() - before, 24 + 21 + 20);
        assert!(full - health(&w, target) > 0, "sources still act on bodies");
        assert_eq!(
            w.fields().len(),
            normal,
            "sources ended and left nothing behind"
        );
        (w.state_hash(), w.refused_fields())
    };
    assert_eq!(run(), run());
}

#[test]
fn a_refused_eruption_child_does_not_cancel_its_burst() {
    let pack = shipped_with_filler();
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    game_core::testing::equip_old_moves(&mut w, p); // pre-M6.5a moves
    w.set_loadout(p, &[pack.element("earth").unwrap()]);
    let dummy = pack.archetype("dummy").unwrap();
    let t = [w.spawn_actor(dummy, start + Vec2::new(780.0, 0.0))];
    cast(&mut w, p, EAST);
    saturate(&mut w);
    steps(&mut w, 260);
    assert_eq!(n(&w, "fault_line") + n(&w, "crater"), 0);
    assert_eq!(200 - health(&w, t[0]), 45);
}
