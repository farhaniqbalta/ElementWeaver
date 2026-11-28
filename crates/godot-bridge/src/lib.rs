//! Godot integration layer (GDExtension). Thin, batched wrapper over game-core.

use game_core::World;
use godot::prelude::*;
use std::time::Instant;

struct ElementWeaver;

#[gdextension]
unsafe impl ExtensionLibrary for ElementWeaver {}

/// Simulation handle exposed to GDScript. All per-entity data crosses the
/// boundary as one packed buffer per frame.
#[derive(GodotClass)]
#[class(base = RefCounted)]
struct Sim {
    world: World,
    buf: Vec<f32>,
    last_step_usec: f64,
}

#[godot_api]
impl IRefCounted for Sim {
    fn init(_base: Base<RefCounted>) -> Self {
        Self {
            world: World::new(1024.0, 768.0, 1),
            buf: Vec::new(),
            last_step_usec: 0.0,
        }
    }
}

#[godot_api]
impl Sim {
    #[func]
    fn setup(&mut self, size: Vector2, seed: i64) {
        self.world = World::new(size.x, size.y, seed as u32);
    }

    #[func]
    fn set_mover_count(&mut self, n: i64) {
        self.world.set_mover_count(n.max(0) as usize);
    }

    #[func]
    fn set_player_input(&mut self, dir: Vector2) {
        self.world.set_player_input(dir.x, dir.y);
    }

    /// Advance `ticks` fixed steps and refresh the transform buffer.
    #[func]
    fn step(&mut self, ticks: i64) {
        let t = Instant::now();
        for _ in 0..ticks.max(0) {
            self.world.step();
        }
        self.world.write_transform2d_buffer(&mut self.buf);
        self.last_step_usec = t.elapsed().as_secs_f64() * 1e6;
    }

    /// MultiMesh 2D transform buffer, 8 floats per instance; index 0 is the player.
    #[func]
    fn transform_buffer(&self) -> PackedFloat32Array {
        PackedFloat32Array::from(self.buf.as_slice())
    }

    #[func]
    fn instance_count(&self) -> i64 {
        self.world.len() as i64
    }

    #[func]
    fn player_position(&self) -> Vector2 {
        let p = self.world.pos[0];
        Vector2::new(p[0], p[1])
    }

    #[func]
    fn tick(&self) -> i64 {
        self.world.tick as i64
    }

    #[func]
    fn last_step_usec(&self) -> f64 {
        self.last_step_usec
    }
}
