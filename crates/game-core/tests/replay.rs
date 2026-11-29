//! Input-replay determinism: same binary + same seed + same command log => same state.

use game_core::{Command, CommandKind, World, WorldConfig};

/// Scripted session: movement commands plus spawn/despawn churn, returns per-100-tick hashes.
fn run(script: &[(u64, f32, f32)]) -> Vec<u64> {
    let mut w = World::new(WorldConfig {
        seed: 1234,
        ..Default::default()
    });
    let mut bouncers: Vec<_> = (0..300).map(|_| w.spawn_random_bouncer()).collect();
    for &(tick, x, y) in script {
        w.submit(Command {
            tick,
            kind: CommandKind::Move { x, y },
        });
    }
    let mut hashes = Vec::new();
    for t in 0..1200u64 {
        if t % 7 == 0 {
            let victim = bouncers.remove((t as usize * 31) % bouncers.len());
            w.despawn(victim);
            bouncers.push(w.spawn_random_bouncer());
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
