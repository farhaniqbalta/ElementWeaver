//! Godot integration layer (GDExtension). Thin, batched wrapper over game-core.
//! Snapshot layout: docs/contracts/snapshot-v1.md.

use game_core::snapshot::{self, TRANSFORM_STRIDE};
use game_core::{Clock, Command, CommandKind, EntityId, Event, World, WorldConfig};
use godot::prelude::*;
use std::time::Instant;

struct ElementWeaver;

#[gdextension]
unsafe impl ExtensionLibrary for ElementWeaver {}

/// Simulation handle exposed to GDScript. Per-entity data crosses the boundary
/// only as packed buffers.
#[derive(GodotClass)]
#[class(base = RefCounted)]
struct Sim {
    world: World,
    clock: Clock,
    bouncers: Vec<EntityId>,
    /// Reused across frames; returned by value (copy-on-write, no per-frame copy in Rust).
    transforms: PackedFloat32Array,
    ints: Vec<i32>,
    floats: Vec<f32>,
    events: Vec<Event>,
    event_ints: Vec<i32>,
    last_step_usec: f64,
}

#[godot_api]
impl IRefCounted for Sim {
    fn init(_base: Base<RefCounted>) -> Self {
        Self {
            world: World::new(WorldConfig::default()),
            clock: Clock::default(),
            bouncers: Vec::new(),
            transforms: PackedFloat32Array::new(),
            ints: Vec::new(),
            floats: Vec::new(),
            events: Vec::new(),
            event_ints: Vec::new(),
            last_step_usec: 0.0,
        }
    }
}

#[godot_api]
impl Sim {
    #[constant]
    const CONTRACT_VERSION: i32 = snapshot::CONTRACT_VERSION as i32;

    #[func]
    fn setup(&mut self, size: Vector2, seed: i64) {
        self.world = World::new(WorldConfig {
            width: size.x,
            height: size.y,
            seed: seed as u32,
            ..Default::default()
        });
        self.clock = Clock::default();
        self.bouncers.clear();
    }

    /// Bench/test filler: grow or shrink the bouncer population to `n`.
    #[func]
    fn set_bouncer_count(&mut self, n: i64) {
        let n = n.max(0) as usize;
        while self.bouncers.len() > n {
            let id = self.bouncers.pop().unwrap();
            self.world.despawn(id);
        }
        while self.bouncers.len() < n {
            let id = self.world.spawn_random_bouncer();
            self.bouncers.push(id);
        }
    }

    /// Player move intent, applied at the next simulated tick.
    #[func]
    fn submit_move(&mut self, dir: Vector2) {
        let tick = self.world.tick();
        self.world.submit(Command {
            tick,
            kind: CommandKind::Move { x: dir.x, y: dir.y },
        });
    }

    /// Feed real frame time; runs 0..=max_catchup fixed ticks. Returns ticks run.
    #[func]
    fn advance(&mut self, delta: f64) -> i64 {
        let t = Instant::now();
        let n = self.clock.advance(delta);
        for _ in 0..n {
            self.world.step();
        }
        self.last_step_usec = t.elapsed().as_secs_f64() * 1e6;
        n as i64
    }

    #[func]
    fn set_paused(&mut self, paused: bool) {
        self.clock.set_paused(paused);
    }

    /// Interpolated MultiMesh 2D transforms for all live entities (stable slot order).
    #[func]
    fn transform_buffer(&mut self) -> PackedFloat32Array {
        let len = self.world.entities().len() * TRANSFORM_STRIDE;
        self.transforms.resize(len);
        snapshot::write_transforms(
            &self.world,
            self.clock.alpha(),
            self.transforms.as_mut_slice(),
        );
        self.transforms.clone()
    }

    /// Contract v1 int record per entity: [index, generation, kind, flags].
    #[func]
    fn entity_ints(&mut self) -> PackedInt32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedInt32Array::from(self.ints.as_slice())
    }

    /// Contract v1 float record per entity: [x, y, prev_x, prev_y, vx, vy, facing, radius].
    #[func]
    fn entity_floats(&mut self) -> PackedFloat32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedFloat32Array::from(self.floats.as_slice())
    }

    /// Events since the last call: [type, index, generation, kind] per event.
    #[func]
    fn drain_events(&mut self) -> PackedInt32Array {
        self.world.drain_events(&mut self.events);
        snapshot::encode_events(&self.events, &mut self.event_ints);
        PackedInt32Array::from(self.event_ints.as_slice())
    }

    #[func]
    fn instance_count(&self) -> i64 {
        self.world.entities().len() as i64
    }

    /// Interpolated player position, matching transform_buffer().
    #[func]
    fn player_position(&self) -> Vector2 {
        let e = self
            .world
            .entity(self.world.player())
            .expect("player always exists");
        let p = e.prev_pos.lerp(e.pos, self.clock.alpha());
        Vector2::new(p.x, p.y)
    }

    #[func]
    fn tick(&self) -> i64 {
        self.world.tick() as i64
    }

    #[func]
    fn state_hash(&self) -> i64 {
        self.world.state_hash() as i64
    }

    #[func]
    fn last_step_usec(&self) -> f64 {
        self.last_step_usec
    }
}
