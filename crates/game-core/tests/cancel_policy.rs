//! PR #33 review: the M6.4a retime (scripts/retune_timing.py) keeps the gameplay cancel policy.
//! Every cancel window of the pack before the retime (`old_cancels` in scripts/anim_timing.json)
//! keeps, per destination, its start offset from the end of `active` and its end offset from the
//! action's last tick. Only a strike destination waits for the lab's combo-chain tick; dodge and
//! the other destinations never do. Checked on every tick of all 32 retimed actions, and in play.

use game_core::{CommandKind, EntityId, Pack, World};
use serde_json::Value;
use std::sync::Arc;

const SHIPPED: &str = include_str!("../../../packs/gameplay/elemental/pack.json");
const TABLE: &str = include_str!("../../../scripts/anim_timing.json");

fn table() -> Vec<(String, Value)> {
    let t: Value = serde_json::from_str(TABLE).unwrap();
    t.as_object()
        .unwrap()
        .iter()
        .filter(|(k, _)| !k.starts_with('_'))
        .map(|(k, v)| (k.clone(), v.clone()))
        .collect()
}

fn n(v: &Value, k: &str) -> i64 {
    v[k].as_i64().unwrap_or_else(|| panic!("{k}"))
}

/// The ticks each destination slot may cancel on, by the policy above: (open, close) inclusive.
fn expected(row: &Value, dest: &str) -> Vec<(i64, i64)> {
    let old: Vec<i64> = row["old"]
        .as_array()
        .unwrap()
        .iter()
        .map(|x| x.as_i64().unwrap())
        .collect();
    let (w, a, total) = (n(row, "contact"), n(row, "active"), n(row, "total"));
    let old_last = old[0] + old[1] + old[2] - 1;
    let mut out = vec![];
    for c in row["old_cancels"].as_array().unwrap() {
        let into: Vec<&str> = c[2]
            .as_array()
            .unwrap()
            .iter()
            .map(|s| s.as_str().unwrap())
            .collect();
        if !into.contains(&dest) {
            continue;
        }
        let mut open = (w + a + c[0].as_i64().unwrap() - (old[0] + old[1])).max(0);
        if dest == "strike" {
            open = open.max(row["chain"].as_i64().unwrap_or(0));
        }
        let close = total - 1 + (c[1].as_i64().unwrap() - old_last);
        out.push((open, close));
    }
    out
}

const SLOTS: [&str; 5] = ["strike", "dodge", "control", "manipulate", "ultimate"];

#[test]
fn all_32_actions_keep_their_timing_and_each_destinations_cancel_policy() {
    let pack = Pack::from_json(SHIPPED).unwrap();
    let rows = table();
    assert_eq!(rows.len(), 32, "the table covers the 32 retimed actions");
    for (name, row) in &rows {
        let def = pack
            .action_def(pack.action(name).unwrap_or_else(|| panic!("{name}")))
            .unwrap();
        assert_eq!(
            def.windup as i64,
            n(row, "contact"),
            "{name}: windup = contact"
        );
        assert_eq!(def.active as i64, n(row, "active"), "{name}: active");
        assert_eq!(def.total() as i64, n(row, "total"), "{name}: total = clip");
        for dest in SLOTS {
            let slot = pack.slot(dest).unwrap();
            let want = expected(row, dest);
            for t in 0..def.total() as i64 + 2 {
                let open = want.iter().any(|&(a, b)| a <= t && t <= b);
                assert_eq!(
                    def.can_cancel_into(t as u32, slot),
                    open,
                    "{name}: cancel into {dest} at tick {t} (policy windows {want:?})"
                );
            }
        }
    }
}

/// The begin, middle and end of the affected windows, spelled out (first tick, middle tick, last
/// tick open; the ticks either side closed).
#[test]
fn affected_windows_open_and_close_where_the_policy_says() {
    let pack = Pack::from_json(SHIPPED).unwrap();
    let check = |action: &str, dest: &str, open: u32, close: u32| {
        let def = pack.action_def(pack.action(action).unwrap()).unwrap();
        let slot = pack.slot(dest).unwrap();
        let mid = (open + close) / 2;
        assert!(
            open == 0 || !def.can_cancel_into(open - 1, slot),
            "{action}->{dest}: shut before {open}"
        );
        for t in [open, mid, close] {
            assert!(
                def.can_cancel_into(t, slot),
                "{action}->{dest}: open at {t}"
            );
        }
        assert!(
            !def.can_cancel_into(close + 1, slot),
            "{action}->{dest}: shut after {close}"
        );
    };
    // Mixed strike+dodge: dodge as soon as active ends (offset 0, as before), strike at the chain.
    check("fire_strike_1", "dodge", 16, 41);
    check("fire_strike_1", "strike", 22, 41);
    check("water_strike_1", "dodge", 26, 61);
    check("water_strike_1", "strike", 38, 61);
    check("earth_strike_2", "dodge", 24, 69);
    check("earth_strike_2", "strike", 34, 69);
    check("air_strike_2", "dodge", 25, 59);
    check("air_strike_2", "strike", 38, 59);
    // No chain tick: one shared window, unchanged policy.
    check("air_crosswind", "strike", 36, 59);
    check("air_crosswind", "dodge", 36, 59);
    // Held and ultimate offsets (opened before the end of active) are kept.
    check("fire_strike_heavy", "dodge", 14, 51);
    check("ult_water", "dodge", 51, 113);
    // The air dodge's way out (no chain): strike/control/manipulate/ultimate from tick 9.
    check("air_dodge", "strike", 9, 33);
    check("air_dodge", "ultimate", 9, 33);
}

fn world(element: &str) -> (World, EntityId) {
    let pack = Arc::new(Pack::from_json(SHIPPED).unwrap());
    let mut w = World::from_map(pack.clone(), "graybox", 5).unwrap();
    let start = w.map().unwrap().player_start;
    let p = w.spawn_actor(pack.archetype("player").unwrap(), start);
    w.set_loadout(p, &[pack.element(element).unwrap()]);
    (w, p)
}

fn press(w: &mut World, p: EntityId, slot: &str) {
    let slot = w.pack().slot(slot).unwrap();
    let tick = w.tick();
    for kind in [
        CommandKind::SlotPress {
            slot,
            aim_x: 1.0,
            aim_y: 0.0,
        },
        CommandKind::SlotRelease { slot },
    ] {
        w.submit(game_core::Command {
            tick,
            actor: p,
            kind,
        });
    }
}

fn current(w: &World, p: EntityId) -> Option<(String, u32)> {
    let c = w.entity(p)?.actions.as_ref()?.current.as_ref()?;
    Some((w.pack().action_def(c.action)?.name.clone(), c.t))
}

/// Steps until the player's action is `action` at local tick `t`.
fn reach(w: &mut World, p: EntityId, action: &str, t: u32) {
    for _ in 0..400 {
        if current(w, p).is_some_and(|(a, at)| a == action && at == t) {
            return;
        }
        w.step();
    }
    panic!("never reached {action} tick {t}: {:?}", current(w, p));
}

/// In play, each element's first strike: a dodge pressed on the first tick after active cancels at
/// once, before the combo chain; the next strike still starts only at the chain tick.
#[test]
fn dodge_cancels_before_the_combo_chain_and_the_chain_keeps_its_tick() {
    for (element, first, second, dodge_at, chain) in [
        ("fire", "fire_strike_1", "fire_strike_2", 16, 22),
        ("water", "water_strike_1", "water_strike_2", 26, 38),
        ("earth", "earth_strike_1", "earth_strike_2", 26, 30),
        ("air", "air_strike_1", "air_strike_2", 21, 30),
    ] {
        // Dodge on the first open tick.
        let (mut w, p) = world(element);
        press(&mut w, p, "strike");
        reach(&mut w, p, first, dodge_at);
        press(&mut w, p, "dodge");
        w.step();
        let now = current(&w, p).unwrap().0;
        assert!(
            now.ends_with("dodge"),
            "{element}: dodge cancels {first} at {dodge_at} (now {now})"
        );

        // Combo: a strike pressed the tick before the chain is held back one tick (buffered),
        // then the next strike starts on the chain tick.
        let (mut w, p) = world(element);
        press(&mut w, p, "strike");
        reach(&mut w, p, first, chain - 1);
        press(&mut w, p, "strike");
        w.step();
        assert_eq!(
            current(&w, p).unwrap(),
            (first.to_string(), chain),
            "{element}: no chain before tick {chain}"
        );
        w.step();
        assert_eq!(
            current(&w, p).unwrap().0,
            second,
            "{element}: chains at tick {chain}"
        );
    }
}
