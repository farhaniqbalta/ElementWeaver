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
