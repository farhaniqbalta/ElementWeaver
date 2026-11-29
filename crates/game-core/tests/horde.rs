//! M4 horde slice: maps and static collision, navigation, AI, admission, spawning.

use game_core::testing::{archetype, test_map_world};
use game_core::{Command, CommandKind, EntityId, Vec2, World};

fn cmd(w: &mut World, actor: EntityId, kind: CommandKind) {
    let tick = w.tick();
    w.submit(Command { tick, actor, kind });
}

fn steps(w: &mut World, n: u32) {
    for _ in 0..n {
        w.step();
    }
}

#[test]
fn map_defines_arena_and_walls_block_movement() {
    let mut w = test_map_world();
    assert_eq!((w.config().width, w.config().height), (1000.0, 1000.0));
    // Player south of the wall (y 480..520) walks north into it and stops below it.
    let p = w.spawn_actor(archetype(&w, "player"), Vec2::new(500.0, 600.0));
    cmd(&mut w, p, CommandKind::Move { x: 0.0, y: -1.0 });
    steps(&mut w, 60);
    let e = w.entity(p).unwrap();
    assert!(
        (e.pos.y - (520.0 + e.radius())).abs() < 0.5,
        "stopped at wall: {:?}",
        e.pos
    );
    assert!(e.vel.y.abs() < 1e-3, "velocity into the wall removed");
    // Disabling the wall lets the player through; the change is replayable state.
    let before = w.state_hash();
    cmd(
        &mut w,
        EntityId::NONE,
        CommandKind::SetObstacle {
            index: 0,
            enabled: false,
        },
    );
    steps(&mut w, 30);
    assert!(w.entity(p).unwrap().pos.y < 480.0);
    assert!(!w.obstacles()[0]);
    assert_ne!(before, w.state_hash());
}

#[test]
fn knockback_and_circle_pillar_cannot_push_through() {
    let mut w = test_map_world();
    let b = w.spawn_actor(archetype(&w, "bouncer"), Vec2::new(150.0, 140.0));
    // Fast ballistic actor aimed straight at the pillar (centre 150,200 r40) reflects.
    steps(&mut w, 1);
    for _ in 0..120 {
        w.step();
        let e = w.entity(b).unwrap();
        let d = (e.pos - Vec2::new(150.0, 200.0)).length();
        assert!(d >= 40.0 + e.radius() - 0.5, "inside pillar: {d}");
    }
}

#[test]
fn overlapping_crowd_against_wall_stays_out() {
    let mut w = test_map_world();
    let ids: Vec<_> = (0..200)
        .map(|i| {
            let a = archetype(&w, "ally");
            w.spawn_actor(
                a,
                Vec2::new(480.0 + (i % 20) as f32, 540.0 + (i / 20) as f32),
            )
        })
        .collect();
    for &id in &ids {
        cmd(&mut w, id, CommandKind::Move { x: 0.0, y: -1.0 });
    }
    steps(&mut w, 120);
    for &id in &ids {
        let e = w.entity(id).unwrap();
        assert!(e.pos.x.is_finite() && e.pos.y.is_finite());
        // Deeper than 1 unit inside the wall would mean the crowd pushed it through.
        let wall = &w.map().unwrap().colliders[0];
        assert!(
            !wall.overlaps(e.pos, e.radius() - 1.0),
            "crowd member inside wall: {:?}",
            e.pos
        );
    }
}

// --- navigation, targeting, admission, spawning ---

use game_core::action::Phase;
use game_core::{Event, TeamId};

fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
    let a = archetype(w, name);
    w.spawn_actor(a, Vec2::new(x, y))
}

fn target_of(w: &World, id: EntityId) -> Option<EntityId> {
    w.entity(id).and_then(|e| e.brain).and_then(|b| b.target)
}

const ENEMY: TeamId = TeamId(1);

#[test]
fn multi_goal_routing_picks_nearest_with_stable_ties() {
    let mut w = test_map_world();
    // Two opposing combatants (player, ally) both south of the wall.
    let p = spawn(&mut w, "player", 300.0, 800.0);
    let a = spawn(&mut w, "ally", 700.0, 800.0);
    let near_ally = spawn(&mut w, "swarm", 650.0, 650.0);
    let near_player = spawn(&mut w, "swarm", 350.0, 650.0);
    let tie = spawn(&mut w, "swarm", 500.0, 800.0); // equidistant: lower slot (player) wins
    w.step();
    assert_eq!(target_of(&w, near_ally), Some(a));
    assert_eq!(target_of(&w, near_player), Some(p));
    assert_eq!(target_of(&w, tie), Some(p));
    // A swarm north of the wall routes around it, not through it.
    let north = spawn(&mut w, "swarm", 500.0, 300.0);
    w.step();
    let f = w.flow_field(ENEMY, 0).unwrap();
    let d = f.dir_at(w.entity(north).unwrap().pos).unwrap();
    assert!(d.x.abs() > 0.5, "detours sideways around the wall: {d:?}");
}

#[test]
fn retarget_waits_for_cooldown_then_follows_nearest() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 100.0, 800.0);
    let s = spawn(&mut w, "swarm", 600.0, 800.0);
    w.step();
    assert_eq!(target_of(&w, s), Some(p));
    let retarget_at = w.entity(s).unwrap().brain.unwrap().retarget_at;
    // A closer goal appears: the swarm keeps its target until the cooldown expires.
    let a = spawn(&mut w, "ally", 700.0, 800.0);
    w.step();
    assert_eq!(target_of(&w, s), Some(p), "cooldown holds the target");
    while w.tick() <= retarget_at {
        w.step();
    }
    assert_eq!(target_of(&w, s), Some(a));
    // A dead target is replaced immediately.
    w.despawn(a);
    w.step();
    assert_eq!(target_of(&w, s), Some(p));
}

#[test]
fn field_rebuild_after_obstacle_change_is_deterministic() {
    let run = |toggle: bool| {
        let mut w = test_map_world();
        spawn(&mut w, "player", 500.0, 800.0);
        let s = spawn(&mut w, "swarm", 500.0, 300.0);
        w.step();
        if toggle {
            cmd(
                &mut w,
                EntityId::NONE,
                CommandKind::SetObstacle {
                    index: 0,
                    enabled: false,
                },
            );
        }
        w.step();
        let f = w.flow_field(ENEMY, 0).unwrap();
        let cells: Vec<_> = f.debug_cells().collect();
        (cells, f.dir_at(w.entity(s).unwrap().pos), w.state_hash())
    };
    let (walled, dir_walled, _) = run(false);
    let (open, dir_open, h1) = run(true);
    assert_ne!(walled, open);
    assert!(
        dir_open.unwrap().y > 0.9,
        "straight south once the wall is gone: {dir_open:?}"
    );
    assert!(dir_walled.unwrap().y < 0.9);
    assert_eq!(run(true).2, h1, "same history, same state");
}

fn committed(w: &World) -> (u32, u32) {
    let (mut n, mut rushers) = (0, 0);
    for (_, e) in w.entities().iter() {
        let Some(c) = e.actions.as_ref().and_then(|a| a.current.as_ref()) else {
            continue;
        };
        if e.brain.is_none() {
            continue;
        }
        let ph = w.pack().action_def(c.action).unwrap().phase_at(c.t);
        if matches!(ph, Some(Phase::Windup) | Some(Phase::Active)) {
            n += 1;
            rushers += (w.pack().archetype_def(e.archetype).unwrap().name == "rusher") as u32;
        }
    }
    (n, rushers)
}

#[test]
fn admission_bounds_concurrent_attacks_under_churn() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    let default = w.pack().pressure("default");
    assert!(w.start_encounter(w.pack().encounter("test_wave").unwrap(), default));
    // Huge health so the player survives; ring of swarm and rushers around it.
    cmd(
        &mut w,
        p,
        CommandKind::AddModifier {
            modifier: game_core::Modifier {
                stat: game_core::StatId::MaxHealth,
                op: game_core::ModOp::Add,
                value: 1e5,
                source: 1,
            },
        },
    );
    w.step();
    w.entities().iter().count();
    for k in 0..12 {
        let a = std::f32::consts::TAU * k as f32 / 12.0;
        spawn(
            &mut w,
            if k % 4 == 0 { "rusher" } else { "swarm" },
            500.0 + a.cos() * 60.0,
            800.0 + a.sin() * 60.0,
        );
    }
    let mut max_live = 0;
    let mut peak = 0;
    let mut starts = Vec::new();
    let mut ev = Vec::new();
    for t in 0..900u32 {
        // Churn: the player kills whatever is adjacent every 40 ticks.
        if t % 40 == 0 {
            let mut near = Vec::new();
            w.query_radius(w.entity(p).unwrap().pos, 40.0, &mut near);
            for id in near.into_iter().filter(|&id| id != p) {
                cmd(
                    &mut w,
                    p,
                    CommandKind::Damage {
                        target: id,
                        amount: 1000,
                    },
                );
            }
        }
        w.step();
        let (n, r) = committed(&w);
        assert!(n <= 2, "tick {t}: {n} committed attackers (cap 2)");
        assert!(r <= 1, "tick {t}: {r} committed rushers (cap 1)");
        peak = peak.max(n);
        let st = w.encounter_status().unwrap();
        assert!(st.live <= 20, "live cap");
        max_live = max_live.max(st.live);
        w.drain_events(&mut ev);
        for e in &ev {
            if let Event::ActionStarted { actor, .. } = *e {
                if actor != p {
                    starts.push(w.tick());
                }
            }
        }
    }
    assert!(max_live >= 15, "the cap is actually reached: {max_live}");
    assert_eq!(peak, 2, "attack cap is reached, not just respected");
    assert!(starts.len() > 10, "attacks happen: {}", starts.len());
    for pair in starts.windows(2) {
        assert!(pair[1] - pair[0] >= 20, "attack gap honoured: {pair:?}");
    }
}

#[test]
fn spawner_waves_patterns_and_clear() {
    let mut w = test_map_world();
    spawn(&mut w, "player", 500.0, 900.0);
    assert!(w.start_encounter(w.pack().encounter("test_wave").unwrap(), None));
    // Budget 4 per tick: the first tick spawns at most 4.
    w.step();
    assert_eq!(w.encounter_status().unwrap().live, 4);
    for _ in 0..8 {
        w.step();
    }
    let st = w.encounter_status().unwrap();
    assert_eq!(st.live, 20, "capped at live_cap");
    assert!(st.pending > 0, "the rest wait");
    // The front spreads across ~200 units near the north point.
    let xs: Vec<f32> = w
        .entities()
        .iter()
        .filter(|(_, e)| e.group == Some(0))
        .map(|(_, e)| e.pos.x)
        .collect();
    let spread =
        xs.iter().cloned().fold(f32::MIN, f32::max) - xs.iter().cloned().fold(f32::MAX, f32::min);
    assert!(spread > 120.0, "broad front: {spread}");
    // Kill everything repeatedly until the encounter clears; it must clear in bounded time.
    let mut cleared_at = None;
    for t in 0..2000 {
        let ids: Vec<_> = w
            .entities()
            .iter()
            .filter(|(_, e)| e.group.is_some())
            .map(|(id, _)| id)
            .collect();
        for id in ids {
            w.despawn(id);
        }
        w.step();
        if w.encounter_status().unwrap().cleared {
            cleared_at = Some(t);
            break;
        }
    }
    let st = w.encounter_status().unwrap();
    assert!(cleared_at.is_some(), "cleared: {st:?}");
    // 3 swarm waves of 30 (queue bound 40 can drop some) + 2 rushers.
    assert_eq!(st.spawned + st.dropped, 92);
}

#[test]
fn concentrated_crowd_stays_finite_bounded_and_deterministic() {
    let run = || {
        let mut w = test_map_world();
        let p = spawn(&mut w, "player", 500.0, 800.0);
        cmd(
            &mut w,
            p,
            CommandKind::AddModifier {
                modifier: game_core::Modifier {
                    stat: game_core::StatId::MaxHealth,
                    op: game_core::ModOp::Add,
                    value: 1e5,
                    source: 1,
                },
            },
        );
        for k in 0..400 {
            spawn(
                &mut w,
                "swarm",
                500.0 + (k % 20) as f32 * 0.5,
                700.0 + (k / 20) as f32 * 0.5,
            );
        }
        for _ in 0..300 {
            w.step();
        }
        for (_, e) in w.entities().iter() {
            assert!(e.pos.x.is_finite() && e.pos.y.is_finite());
            assert!(e.pos.x >= 0.0 && e.pos.x <= 1000.0 && e.pos.y >= 0.0 && e.pos.y <= 1000.0);
            let wall = &w.map().unwrap().colliders[0];
            assert!(
                !wall.overlaps(e.pos, e.radius() - 1.5),
                "in wall: {:?}",
                e.pos
            );
        }
        w.state_hash()
    };
    assert_eq!(run(), run());
}

#[test]
fn dense_same_tick_defeats_remove_threat_immediately() {
    let mut w = test_map_world();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    let ring: Vec<_> = (0..40)
        .map(|k| {
            let a = std::f32::consts::TAU * k as f32 / 40.0;
            spawn(
                &mut w,
                "swarm",
                500.0 + a.cos() * 30.0,
                800.0 + a.sin() * 30.0,
            )
        })
        .collect();
    // Let some swarm commit to attacks (bite windup 10), then kill all on one tick.
    for _ in 0..5 {
        w.step();
    }
    assert!(committed(&w).0 > 0, "some attacks are in windup");
    let mut ev = Vec::new();
    w.drain_events(&mut ev);
    for &id in &ring {
        cmd(
            &mut w,
            p,
            CommandKind::Damage {
                target: id,
                amount: 100,
            },
        );
    }
    let health = w.entity(p).unwrap().health;
    w.step();
    w.drain_events(&mut ev);
    let died = ev
        .iter()
        .filter(|e| matches!(e, Event::Died { .. }))
        .count();
    assert_eq!(died, ring.len(), "all defeated on the same tick");
    assert!(ring.iter().all(|&id| w.entity(id).is_none()));
    assert_eq!(committed(&w).0, 0, "no live commitments remain");
    for _ in 0..60 {
        w.step();
    }
    assert_eq!(
        w.entity(p).unwrap().health,
        health,
        "dead attackers never land hits"
    );
}

#[test]
fn encounter_replay_is_bit_identical() {
    let run = || {
        let mut w = test_map_world();
        let p = spawn(&mut w, "player", 500.0, 900.0);
        let harder = w.pack().pressure("harder");
        w.start_encounter(w.pack().encounter("test_wave").unwrap(), harder);
        let strike = w.pack().slot("strike").unwrap();
        let mut hashes = Vec::new();
        for t in 0..1200u64 {
            let a = t as f32 * 0.02;
            cmd(
                &mut w,
                p,
                CommandKind::Move {
                    x: a.cos(),
                    y: a.sin() * 0.5,
                },
            );
            if t % 15 == 0 {
                cmd(
                    &mut w,
                    p,
                    CommandKind::SlotPress {
                        slot: strike,
                        aim_x: 0.0,
                        aim_y: 0.0,
                    },
                );
                cmd(&mut w, p, CommandKind::SlotRelease { slot: strike });
            }
            w.step();
            if t % 100 == 99 {
                hashes.push(w.state_hash());
            }
        }
        hashes
    };
    assert_eq!(run(), run());
}

#[test]
fn attacker_cap_holds_without_attack_gap() {
    // Isolate max_attackers from the gap: same profile with attack_gap_ticks 0.
    let json = game_core::testing::TEST_PACK_JSON
        .replace(r#""attack_gap_ticks": 20"#, r#""attack_gap_ticks": 0"#);
    let pack = std::sync::Arc::new(game_core::Pack::from_json(&json).unwrap());
    let mut w = World::from_map(pack, "test_arena", 3).unwrap();
    spawn(&mut w, "player", 500.0, 800.0);
    for k in 0..12 {
        let a = std::f32::consts::TAU * k as f32 / 12.0;
        spawn(
            &mut w,
            "swarm",
            500.0 + a.cos() * 32.0,
            800.0 + a.sin() * 32.0,
        );
    }
    let mut peak = 0;
    for _ in 0..200 {
        w.step();
        peak = peak.max(committed(&w).0);
    }
    assert_eq!(peak, 2);
}

#[test]
fn stream_of_new_targets_cannot_lock_attacker_in_hitstop() {
    // Regression: an active hitbox kept hitting newly arriving targets while its owner was
    // frozen, refreshing the owner's hitstop forever (found by the horde300 workload).
    // Ultimate made free and given hitstop, like the shipped pack's.
    let json = game_core::testing::TEST_PACK_JSON.replace(
        r#""meter_cost": 100 }"#,
        r#""meter_cost": 0, "on_hit": { "hitstop": 8, "knockback": 0 } }"#,
    );
    assert_ne!(json, game_core::testing::TEST_PACK_JSON);
    let pack = std::sync::Arc::new(game_core::Pack::from_json(&json).unwrap());
    let mut w = World::from_map(pack, "test_arena", 3).unwrap();
    let p = spawn(&mut w, "player", 500.0, 800.0);
    let heavy = w.pack().slot("ultimate").unwrap();
    cmd(
        &mut w,
        p,
        CommandKind::SlotPress {
            slot: heavy,
            aim_x: 0.0,
            aim_y: 0.0,
        },
    );
    cmd(&mut w, p, CommandKind::SlotRelease { slot: heavy });
    let mut finished = false;
    let mut ev = Vec::new();
    for t in 0..240 {
        // A new target walks into range every tick.
        spawn(&mut w, "dummy", 500.0 + (t % 7) as f32 * 20.0 - 60.0, 700.0);
        w.step();
        w.drain_events(&mut ev);
        if ev
            .iter()
            .any(|e| matches!(e, Event::ActionEnded { actor, .. } if *actor == p))
        {
            finished = true;
            break;
        }
    }
    assert!(
        finished,
        "ultimate completes despite a continuous stream of targets"
    );
}
