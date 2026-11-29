//! Authoritative world state and the fixed-step update.

use crate::clock::DT;
use crate::command::{Command, CommandKind, CommandQueue};
use crate::entity::{Entities, Entity, EntityId, Kind};
use crate::rng::Rng;
use crate::spatial::Grid;
use crate::vec2::Vec2;

#[derive(Clone, Copy, Debug)]
pub struct WorldConfig {
    pub width: f32,
    pub height: f32,
    pub seed: u32,
    /// Spatial grid cell size; roughly the typical interaction radius.
    pub cell_size: f32,
}

impl Default for WorldConfig {
    fn default() -> Self {
        Self {
            width: 1366.0,
            height: 1024.0,
            seed: 1,
            cell_size: 32.0,
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Event {
    Spawned { id: EntityId, kind: Kind },
    Despawned { id: EntityId, kind: Kind },
}

pub struct World {
    cfg: WorldConfig,
    tick: u64,
    entities: Entities,
    grid: Grid,
    grid_dirty: bool,
    max_radius: f32,
    commands: CommandQueue,
    cmd_buf: Vec<CommandKind>,
    corrections: Vec<Vec2>,
    events: Vec<Event>,
    rng: Rng,
    player: EntityId,
}

impl World {
    pub fn new(cfg: WorldConfig) -> Self {
        let mut w = Self {
            cfg,
            tick: 0,
            entities: Entities::default(),
            grid: Grid::new(cfg.width, cfg.height, cfg.cell_size),
            grid_dirty: true,
            max_radius: 0.0,
            commands: CommandQueue::default(),
            cmd_buf: Vec::new(),
            corrections: Vec::new(),
            events: Vec::new(),
            rng: Rng::new(cfg.seed),
            player: EntityId {
                index: 0,
                generation: 0,
            },
        };
        let mut p = Entity::new(Kind::Player, Vec2::new(cfg.width / 2.0, cfg.height / 2.0));
        p.radius = 14.0;
        w.player = w.spawn(p);
        w
    }

    pub fn config(&self) -> &WorldConfig {
        &self.cfg
    }
    /// Index of the next tick to simulate (= ticks simulated so far).
    pub fn tick(&self) -> u64 {
        self.tick
    }
    pub fn player(&self) -> EntityId {
        self.player
    }
    pub fn entities(&self) -> &Entities {
        &self.entities
    }
    pub fn entity(&self, id: EntityId) -> Option<&Entity> {
        self.entities.get(id)
    }

    pub fn spawn(&mut self, e: Entity) -> EntityId {
        let kind = e.kind;
        self.max_radius = self.max_radius.max(e.radius);
        let id = self.entities.insert(e);
        self.grid_dirty = true;
        self.events.push(Event::Spawned { id, kind });
        id
    }

    pub fn despawn(&mut self, id: EntityId) -> bool {
        match self.entities.remove(id) {
            Some(e) => {
                self.grid_dirty = true;
                self.events.push(Event::Despawned { id, kind: e.kind });
                true
            }
            None => false,
        }
    }

    /// Bouncer at a seeded random position and velocity.
    pub fn spawn_random_bouncer(&mut self) -> EntityId {
        let pos = Vec2::new(
            self.rng.range(0.0, self.cfg.width),
            self.rng.range(0.0, self.cfg.height),
        );
        let a = self.rng.range(0.0, std::f32::consts::TAU);
        let s = self.rng.range(50.0, 200.0);
        let mut e = Entity::new(Kind::Bouncer, pos);
        e.vel = Vec2::new(a.cos() * s, a.sin() * s);
        e.radius = 4.0;
        self.spawn(e)
    }

    /// Queue a command. A tick in the past applies at the start of the next step.
    pub fn submit(&mut self, cmd: Command) {
        self.commands.push(cmd);
    }

    pub fn drain_events(&mut self, out: &mut Vec<Event>) {
        out.clear();
        out.append(&mut self.events);
    }

    /// Live entities whose centre lies within `r` of `p`, in stable slot order.
    pub fn query_radius(&mut self, p: Vec2, r: f32, out: &mut Vec<EntityId>) {
        self.ensure_grid();
        out.clear();
        let ents = &self.entities;
        let mut hits: Vec<u32> = Vec::new();
        self.grid.query(p, r, |i| {
            if ents
                .by_index(i)
                .is_some_and(|e| (e.pos - p).length_squared() <= r * r)
            {
                hits.push(i);
            }
        });
        hits.sort_unstable();
        out.extend(hits.into_iter().filter_map(|i| ents.id_at(i)));
    }

    pub fn step(&mut self) {
        let mut cmds = std::mem::take(&mut self.cmd_buf);
        self.commands.drain_due(self.tick, &mut cmds);
        for k in &cmds {
            match *k {
                CommandKind::Move { x, y } => {
                    if let Some(p) = self.entities.get_mut(self.player) {
                        p.move_intent = Vec2::new(x, y).clamp_length(1.0);
                    }
                }
            }
        }
        self.cmd_buf = cmds;

        let (w, h) = (self.cfg.width, self.cfg.height);
        for e in self.entities.iter_mut() {
            e.prev_pos = e.pos;
            if e.kind == Kind::Player {
                let desired = e.move_intent * e.max_speed;
                e.vel = e.vel.move_toward(desired, e.accel * DT);
            }
            e.pos += e.vel * DT;
            keep_in_bounds(e, w, h, true);
            if e.vel.length_squared() > 1.0 {
                e.facing = e.vel.y.atan2(e.vel.x);
            }
        }
        self.resolve_collisions();
        self.tick += 1;
    }

    fn ensure_grid(&mut self) {
        if self.grid_dirty {
            let ents = &self.entities;
            self.grid
                .rebuild(ents.iter().map(|(id, e)| (id.index, e.pos)));
            self.grid_dirty = false;
        }
    }

    /// One pass of symmetric circle separation; corrections accumulate then apply,
    /// so the result does not depend on iteration order.
    fn resolve_collisions(&mut self) {
        self.grid_dirty = true;
        self.ensure_grid();
        let ents = &self.entities;
        let corr = &mut self.corrections;
        corr.clear();
        corr.resize(ents.capacity(), Vec2::ZERO);
        let max_r = self.max_radius;
        for (id, e) in ents.iter() {
            let i = id.index;
            self.grid.query(e.pos, e.radius + max_r, |j| {
                if j <= i {
                    return;
                }
                let Some(o) = ents.by_index(j) else { return };
                let d = o.pos - e.pos;
                let min = e.radius + o.radius;
                let d2 = d.length_squared();
                if d2 < min * min {
                    let dist = d2.sqrt();
                    // Coincident centres: fixed axis keeps the result deterministic.
                    let n = if dist > 1e-6 {
                        d * (1.0 / dist)
                    } else {
                        Vec2::new(1.0, 0.0)
                    };
                    let push = n * ((min - dist) * 0.5);
                    corr[i as usize] -= push;
                    corr[j as usize] += push;
                }
            });
        }
        let (w, h) = (self.cfg.width, self.cfg.height);
        for i in 0..self.corrections.len() {
            let c = self.corrections[i];
            if c != Vec2::ZERO {
                if let Some(e) = self.entities.by_index_mut(i as u32) {
                    e.pos += c;
                    keep_in_bounds(e, w, h, false);
                }
            }
        }
        self.grid_dirty = true;
    }

    /// Order-sensitive FNV-1a hash of all authoritative state: config, tick, RNG, entity
    /// store layout (vacant generations, free-list order), pending commands and every
    /// entity field. Excluded: derived caches (grid, corrections) and undrained events
    /// (output, not state). Any new state field must be added here.
    pub fn state_hash(&self) -> u64 {
        let mut h: u64 = 0xcbf2_9ce4_8422_2325;
        let mut mix = |v: u64| h = (h ^ v).wrapping_mul(0x100_0000_01b3);
        let c = &self.cfg;
        for f in [c.width, c.height, c.cell_size] {
            mix(f.to_bits() as u64);
        }
        mix(c.seed as u64);
        mix(self.max_radius.to_bits() as u64); // collision query reach
        mix(self.tick);
        mix(self.rng.state() as u64);
        // Store layout: vacant generations and free-list order decide future ids.
        mix(self.entities.capacity() as u64);
        for (generation, occupied) in self.entities.slot_states() {
            mix(((generation as u64) << 1) | occupied as u64);
        }
        mix(self.entities.free_list().len() as u64);
        for &i in self.entities.free_list() {
            mix(i as u64);
        }
        mix(((self.player.index as u64) << 32) | self.player.generation as u64);
        for (tick, kind) in self.commands.pending() {
            mix(tick);
            match kind {
                CommandKind::Move { x, y } => {
                    mix(0);
                    mix(x.to_bits() as u64);
                    mix(y.to_bits() as u64);
                }
            }
        }
        for (id, e) in self.entities.iter() {
            mix(((id.index as u64) << 32) | id.generation as u64);
            mix(e.kind as u64);
            for f in [
                e.pos.x,
                e.pos.y,
                e.prev_pos.x,
                e.prev_pos.y,
                e.vel.x,
                e.vel.y,
                e.facing,
                e.radius,
                e.max_speed,
                e.accel,
                e.move_intent.x,
                e.move_intent.y,
            ] {
                mix(f.to_bits() as u64);
            }
        }
        h
    }
}

/// Clamp inside the arena. With `react`, bouncers reflect and the player stops on that axis.
fn keep_in_bounds(e: &mut Entity, w: f32, h: f32, react: bool) {
    let r = e.radius;
    for (p, v, hi) in [
        (&mut e.pos.x, &mut e.vel.x, w),
        (&mut e.pos.y, &mut e.vel.y, h),
    ] {
        let out_lo = *p < r;
        let out_hi = *p > hi - r;
        if out_lo || out_hi {
            *p = p.clamp(r, (hi - r).max(r));
            if react {
                *v = match e.kind {
                    Kind::Bouncer if out_lo => v.abs(),
                    Kind::Bouncer => -v.abs(),
                    Kind::Player => 0.0,
                };
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn world() -> World {
        World::new(WorldConfig {
            width: 1000.0,
            height: 1000.0,
            seed: 3,
            cell_size: 32.0,
        })
    }

    fn mv(w: &mut World, x: f32, y: f32) {
        let tick = w.tick();
        w.submit(Command {
            tick,
            kind: CommandKind::Move { x, y },
        });
    }

    #[test]
    fn player_accelerates_with_momentum_then_caps() {
        let mut w = world();
        mv(&mut w, 1.0, 0.0);
        w.step();
        let v1 = w.entity(w.player()).unwrap().vel.x;
        assert!(v1 > 0.0 && v1 < 300.0, "not instant: {v1}");
        for _ in 0..30 {
            w.step();
        }
        assert!((w.entity(w.player()).unwrap().vel.x - 300.0).abs() < 1e-3);
    }

    #[test]
    fn player_decelerates_when_input_released_and_keeps_facing() {
        let mut w = world();
        mv(&mut w, 0.0, 1.0);
        for _ in 0..30 {
            w.step();
        }
        let p = w.entity(w.player()).unwrap();
        assert!((p.facing - std::f32::consts::FRAC_PI_2).abs() < 1e-4);
        mv(&mut w, 0.0, 0.0);
        w.step();
        let p = w.entity(w.player()).unwrap();
        assert!(p.vel.y > 0.0 && p.vel.y < 300.0);
        for _ in 0..30 {
            w.step();
        }
        let p = w.entity(w.player()).unwrap();
        assert_eq!(p.vel, Vec2::ZERO);
        assert!((p.facing - std::f32::consts::FRAC_PI_2).abs() < 1e-4);
    }

    #[test]
    fn future_command_waits_for_its_tick() {
        let mut w = world();
        w.submit(Command {
            tick: 3,
            kind: CommandKind::Move { x: 1.0, y: 0.0 },
        });
        for _ in 0..3 {
            w.step();
        }
        assert_eq!(w.entity(w.player()).unwrap().vel, Vec2::ZERO);
        w.step();
        assert!(w.entity(w.player()).unwrap().vel.x > 0.0);
    }

    #[test]
    fn overlapping_circles_separate() {
        let mut w = world();
        let a = w.spawn(Entity::new(Kind::Bouncer, Vec2::new(100.0, 100.0)));
        let b = w.spawn(Entity::new(Kind::Bouncer, Vec2::new(104.0, 100.0)));
        w.step();
        let (pa, pb) = (w.entity(a).unwrap().pos, w.entity(b).unwrap().pos);
        assert!((pb - pa).length() >= 16.0 - 1e-3);
        assert!((pa.y - 100.0).abs() < 1e-4 && (pb.y - 100.0).abs() < 1e-4);
    }

    #[test]
    fn bouncer_reflects_and_stays_in_bounds() {
        let mut w = world();
        let mut e = Entity::new(Kind::Bouncer, Vec2::new(995.0, 500.0));
        e.vel = Vec2::new(600.0, 0.0);
        let id = w.spawn(e);
        w.step();
        let e = w.entity(id).unwrap();
        assert!(e.vel.x < 0.0);
        assert!(e.pos.x <= 1000.0 - e.radius);
    }

    #[test]
    fn query_radius_sees_spawns_and_not_despawns() {
        let mut w = world();
        let a = w.spawn(Entity::new(Kind::Bouncer, Vec2::new(200.0, 200.0)));
        let b = w.spawn(Entity::new(Kind::Bouncer, Vec2::new(230.0, 200.0)));
        let _far = w.spawn(Entity::new(Kind::Bouncer, Vec2::new(600.0, 600.0)));
        let mut out = Vec::new();
        w.query_radius(Vec2::new(210.0, 200.0), 25.0, &mut out);
        assert_eq!(out, vec![a, b]);
        w.despawn(a);
        w.query_radius(Vec2::new(210.0, 200.0), 25.0, &mut out);
        assert_eq!(out, vec![b]);
    }

    fn dummy() -> Entity {
        Entity::new(Kind::Bouncer, Vec2::new(300.0, 300.0))
    }

    #[test]
    fn hash_covers_world_config() {
        let base = WorldConfig {
            width: 1000.0,
            height: 1000.0,
            seed: 3,
            cell_size: 32.0,
        };
        let h = World::new(base).state_hash();
        assert_ne!(
            h,
            World::new(WorldConfig {
                cell_size: 64.0,
                ..base
            })
            .state_hash()
        );
        assert_ne!(
            h,
            World::new(WorldConfig {
                width: 1001.0,
                ..base
            })
            .state_hash()
        );
        assert_ne!(
            h,
            World::new(WorldConfig {
                height: 999.0,
                ..base
            })
            .state_hash()
        );
    }

    #[test]
    fn hash_covers_vacant_slot_generations() {
        // Same live entities and RNG; only the vacant slot's generation differs.
        let (mut a, mut b) = (world(), world());
        let id = a.spawn(dummy());
        a.despawn(id);
        for _ in 0..2 {
            let id = b.spawn(dummy());
            b.despawn(id);
        }
        assert_ne!(a.state_hash(), b.state_hash());
        // And it matters: the next spawn gets a different id.
        assert_ne!(a.spawn(dummy()), b.spawn(dummy()));
    }

    #[test]
    fn hash_covers_free_list_order() {
        let (mut a, mut b) = (world(), world());
        let (ax, ay) = (a.spawn(dummy()), a.spawn(dummy()));
        let (bx, by) = (b.spawn(dummy()), b.spawn(dummy()));
        a.despawn(ax);
        a.despawn(ay);
        b.despawn(by);
        b.despawn(bx);
        assert_ne!(a.state_hash(), b.state_hash());
        assert_ne!(a.spawn(dummy()), b.spawn(dummy()));
    }

    #[test]
    fn identical_histories_hash_equal() {
        let run = || {
            let mut w = world();
            let ids: Vec<_> = (0..5).map(|_| w.spawn_random_bouncer()).collect();
            w.despawn(ids[1]);
            w.despawn(ids[3]);
            w.step();
            w.state_hash()
        };
        assert_eq!(run(), run());
    }

    #[test]
    fn spawn_and_despawn_emit_events_once() {
        let mut w = world();
        let mut ev = Vec::new();
        w.drain_events(&mut ev);
        assert_eq!(ev.len(), 1); // player
        let id = w.spawn_random_bouncer();
        assert!(w.despawn(id));
        assert!(!w.despawn(id));
        w.drain_events(&mut ev);
        assert_eq!(
            ev,
            vec![
                Event::Spawned {
                    id,
                    kind: Kind::Bouncer
                },
                Event::Despawned {
                    id,
                    kind: Kind::Bouncer
                }
            ]
        );
    }
}
