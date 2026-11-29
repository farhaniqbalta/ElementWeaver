//! Input-replay determinism: same binary + same seed + same command log => same state.

use game_core::rng::Rng;
use game_core::testing::{test_config, test_pack};
use game_core::{Command, CommandKind, EntityId, SlotId, Vec2, World, WorldConfig};

/// World with a player and 300 bouncers; returns (world, player).
fn setup(cfg: WorldConfig) -> (World, EntityId) {
    let mut w = World::new(cfg, test_pack());
    let player = w.spawn_actor(
        w.pack().archetype("player").unwrap(),
        Vec2::new(500.0, 500.0),
    );
    let b = w.pack().archetype("bouncer").unwrap();
    for _ in 0..300 {
        w.spawn_random(b);
    }
    (w, player)
}

/// Scripted session: movement + damage commands plus spawn/despawn churn; returns
/// per-100-tick hashes.
fn run(script: &[(u64, f32, f32)]) -> Vec<u64> {
    let (mut w, player) = setup(WorldConfig {
        seed: 1234,
        ..test_config()
    });
    let b = w.pack().archetype("bouncer").unwrap();
    let mut bouncers: Vec<_> = w
        .entities()
        .iter()
        .map(|(id, _)| id)
        .filter(|&id| id != player)
        .collect();
    for &(tick, x, y) in script {
        w.submit(Command {
            tick,
            actor: player,
            kind: CommandKind::Move { x, y },
        });
    }
    let mut hashes = Vec::new();
    for t in 0..1200u64 {
        if t % 7 == 0 {
            let victim = bouncers.remove((t as usize * 31) % bouncers.len());
            // Alternate removal paths: plain despawn and damage-death via command.
            if t % 14 == 0 {
                w.despawn(victim);
            } else {
                w.submit(Command {
                    tick: t,
                    actor: player,
                    kind: CommandKind::Damage {
                        target: victim,
                        amount: 1000,
                    },
                });
            }
            bouncers.push(w.spawn_random(b));
        }
        w.step();
        if t % 100 == 99 {
            hashes.push(w.state_hash());
        }
    }
    hashes
}

const SCRIPT: &[(u64, f32, f32)] = &[
    (0, 1.0, 0.0),
    (90, 0.0, 1.0),
    (91, -1.0, -1.0),
    (400, 0.3, 0.2),
    (800, 0.0, 0.0),
];

#[test]
fn replay_is_bit_identical() {
    assert_eq!(run(SCRIPT), run(SCRIPT));
}

#[test]
fn different_input_diverges() {
    let mut other = SCRIPT.to_vec();
    other[2].1 = 1.0;
    assert_ne!(run(SCRIPT), run(&other));
}

/// Movement and action input mixed: moves, slot presses (auto and manual aim),
/// releases and input clears, over all five slots.
fn random_kind(input: &mut Rng) -> CommandKind {
    let slot = SlotId((input.next_u32() % 5) as u8);
    match input.next_u32() % 12 {
        0..=4 => CommandKind::Move {
            x: input.range(-1.5, 1.5),
            y: input.range(-1.5, 1.5),
        },
        5 | 6 => CommandKind::SlotPress {
            slot,
            aim_x: 0.0,
            aim_y: 0.0,
        },
        7 => CommandKind::SlotPress {
            slot,
            aim_x: input.range(-1.0, 1.0),
            aim_y: input.range(-1.0, 1.0),
        },
        8 => CommandKind::SlotRelease { slot },
        9 => CommandKind::SlotAim {
            slot,
            aim_x: input.range(-1.0, 1.0),
            aim_y: input.range(-1.0, 1.0),
        },
        10 => CommandKind::SelectElement {
            index: (input.next_u32() % 3) as u8,
        },
        _ => CommandKind::ClearInput,
    }
}

/// Live session with irregular random input (multiple commands per tick, gaps, late
/// commands) is recorded as (submitted-before-step, command); replaying only the log must
/// match the live hash on every tick.
#[test]
fn recorded_log_replays_tick_for_tick() {
    let cfg = WorldConfig {
        seed: 77,
        ..test_config()
    };
    let (mut live, player) = setup(cfg);
    let mut input = Rng::new(5);
    let mut log: Vec<(u64, Command)> = Vec::new();
    let mut live_hashes = Vec::new();
    let mut actions_started = 0;
    for _ in 0..900 {
        for _ in 0..(input.next_u32() % 3) {
            let late = input.next_u32().is_multiple_of(4) as u64; // sometimes stamped one tick in the past
            let cmd = Command {
                tick: live.tick().saturating_sub(late),
                actor: player,
                kind: random_kind(&mut input),
            };
            live.submit(cmd);
            log.push((live.tick(), cmd));
        }
        live.step();
        let mut ev = Vec::new();
        live.drain_events(&mut ev);
        actions_started += ev
            .iter()
            .filter(|e| matches!(e, game_core::Event::ActionStarted { .. }))
            .count();
        live_hashes.push(live.state_hash());
    }
    assert!(
        actions_started > 20,
        "replay must exercise actions: {actions_started}"
    );

    let (mut replay, _) = setup(cfg);
    let mut log = log.into_iter().peekable();
    for (t, want) in live_hashes.iter().enumerate() {
        while let Some((_, cmd)) = log.next_if(|&(at, _)| at == t as u64) {
            replay.submit(cmd);
        }
        replay.step();
        assert_eq!(replay.state_hash(), *want, "diverged at tick {t}");
    }
}

#[test]
fn hash_covers_rng_state() {
    let mut a = World::new(test_config(), test_pack());
    let b = World::new(test_config(), test_pack());
    let id = a.spawn_random(a.pack().archetype("bouncer").unwrap());
    a.despawn(id); // RNG advanced; also leaves a vacant slot
    let mut c = World::new(test_config(), test_pack());
    let id = c.spawn_actor(c.pack().archetype("bouncer").unwrap(), Vec2::new(1.0, 1.0));
    c.despawn(id); // same store layout as `a`, RNG untouched
    assert_ne!(a.state_hash(), b.state_hash());
    assert_ne!(a.state_hash(), c.state_hash(), "only RNG differs");
}
