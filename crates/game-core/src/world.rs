//! Authoritative world state and the fixed-step update.
//! Controller-agnostic: no actor is special; touch input and AI both arrive as commands.

use crate::clock::DT;
use crate::command::{Command, CommandKind, CommandQueue};
use crate::entity::{Entities, Entity, EntityId, Motion};
use crate::pack::{ArchetypeId, Pack, TeamId};
use crate::rng::Rng;
use crate::spatial::Grid;
use crate::stats::{ModOp, StatId};
use crate::vec2::Vec2;
use std::sync::Arc;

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
    Spawned {
        id: EntityId,
        archetype: ArchetypeId,
    },
    Despawned {
        id: EntityId,
        archetype: ArchetypeId,
    },
    /// A hit that passed the team filter. `owner` caused it; `credited` gets credit
    /// (kills, meters). They differ once reactions/redirection exist (M5).
    Damaged {
        target: EntityId,
        owner: EntityId,
        credited: EntityId,
        amount: i32,
    },
    /// Emitted before the dead entity's Despawned event.
    Died { id: EntityId, credited: EntityId },
}

/// A damage application. `owner_team` is captured when the hit is created, so the
/// team filter still works after the owner has died or despawned.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Hit {
    pub target: EntityId,
    pub amount: i32,
    pub owner: EntityId,
    pub owner_team: Option<TeamId>,
    pub credited: EntityId,
}

pub struct World {
    cfg: WorldConfig,
    pack: Arc<Pack>,
    tick: u64,
    entities: Entities,
    grid: Grid,
    grid_dirty: bool,
    max_radius: f32,
    commands: CommandQueue,
    cmd_buf: Vec<Command>,
    corrections: Vec<Vec2>,
    events: Vec<Event>,
    rng: Rng,
}

impl World {
    pub fn new(cfg: WorldConfig, pack: Arc<Pack>) -> Self {
        Self {
            cfg,
            pack,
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
        }
    }

    pub fn config(&self) -> &WorldConfig {
        &self.cfg
    }
    pub fn pack(&self) -> &Pack {
        &self.pack
    }
    /// Index of the next tick to simulate (= ticks simulated so far).
    pub fn tick(&self) -> u64 {
        self.tick
    }
    pub fn entities(&self) -> &Entities {
        &self.entities
    }
    pub fn entity(&self, id: EntityId) -> Option<&Entity> {
        self.entities.get(id)
    }

    /// Spawn an archetype at `pos`. Panics on an id not from this world's pack
    /// (caller bug); untrusted ids go through `CommandKind::Spawn`, which validates.
    pub fn spawn_actor(&mut self, archetype: ArchetypeId, pos: Vec2) -> EntityId {
        let def = self
            .pack
            .archetype_def(archetype)
            .expect("archetype id from this pack");
        let e = Entity::from_archetype(archetype, def, pos);
        self.insert(e)
    }

    /// Spawn at a seeded random position; ballistic actors also get a random velocity.
    pub fn spawn_random(&mut self, archetype: ArchetypeId) -> EntityId {
        let pos = Vec2::new(
            self.rng.range(0.0, self.cfg.width),
            self.rng.range(0.0, self.cfg.height),
        );
        let id = self.spawn_actor(archetype, pos);
        let a = self.rng.range(0.0, std::f32::consts::TAU);
        let f = self.rng.range(0.25, 1.0);
        let e = self.entities.get_mut(id).unwrap();
        if e.motion == Motion::Ballistic {
            let s = e.stats.get(StatId::MaxSpeed) * f;
            e.vel = Vec2::new(a.cos() * s, a.sin() * s);
        }
        id
    }

    fn insert(&mut self, e: Entity) -> EntityId {
        let archetype = e.archetype;
        self.max_radius = self.max_radius.max(e.radius());
        let id = self.entities.insert(e);
        self.grid_dirty = true;
        self.events.push(Event::Spawned { id, archetype });
        id
    }

    pub fn despawn(&mut self, id: EntityId) -> bool {
        match self.entities.remove(id) {
            Some(e) => {
                self.grid_dirty = true;
                self.events.push(Event::Despawned {
                    id,
                    archetype: e.archetype,
                });
                true
            }
            None => false,
        }
    }

    /// Queue a command. A tick in the past applies at the start of the next step.
    pub fn submit(&mut self, cmd: Command) {
        self.commands.push(cmd);
    }

    pub fn drain_events(&mut self, out: &mut Vec<Event>) {
        out.clear();
        out.append(&mut self.events);
    }

    /// Apply a committed hit: team filter (using the team captured in the hit, never a
    /// live lookup of the owner), damage, death. Returns whether damage was applied.
    ///
    /// Semantics (contract v2, ADR 0006):
    /// - zero or negative requested damage is a no-op: no state change, no event;
    /// - `Damaged.amount` is the health actually removed, so overkill is capped at the
    ///   target's remaining health; health never goes below 0.
    pub fn deal_damage(&mut self, hit: Hit) -> bool {
        if hit.amount <= 0 {
            return false;
        }
        let friendly_fire = self.pack.rules().friendly_fire;
        let Some(t) = self.entities.get_mut(hit.target) else {
            return false;
        };
        if !friendly_fire && hit.owner_team == Some(t.team) {
            return false;
        }
        let amount = hit.amount.min(t.health);
        t.health -= amount;
        let dead = t.health == 0;
        self.events.push(Event::Damaged {
            target: hit.target,
            owner: hit.owner,
            credited: hit.credited,
            amount,
        });
        if dead {
            self.events.push(Event::Died {
                id: hit.target,
                credited: hit.credited,
            });
            self.despawn(hit.target);
        }
        true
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
        for c in &cmds {
            self.apply(*c);
        }
        self.cmd_buf = cmds;

        let (w, h) = (self.cfg.width, self.cfg.height);
        for e in self.entities.iter_mut() {
            e.prev_pos = e.pos;
            match e.motion {
                Motion::Steered => {
                    let desired = e.move_intent * e.stats.get(StatId::MaxSpeed);
                    e.vel = e.vel.move_toward(desired, e.stats.get(StatId::Accel) * DT);
                }
                Motion::Ballistic => {}
                Motion::Static => e.vel = Vec2::ZERO,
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

    /// Commands from untrusted sources (bridge) are validated here; invalid ones are ignored.
    fn apply(&mut self, c: Command) {
        match c.kind {
            CommandKind::Move { x, y } => {
                if let Some(e) = self.entities.get_mut(c.actor) {
                    if e.motion == Motion::Steered && x.is_finite() && y.is_finite() {
                        e.move_intent = Vec2::new(x, y).clamp_length(1.0);
                    }
                }
            }
            CommandKind::Spawn { archetype, x, y } => {
                if self.pack.archetype_def(archetype).is_some() && x.is_finite() && y.is_finite() {
                    let pos =
                        Vec2::new(x.clamp(0.0, self.cfg.width), y.clamp(0.0, self.cfg.height));
                    self.spawn_actor(archetype, pos);
                }
            }
            CommandKind::Damage { target, amount } => {
                // Only a live actor can issue a direct damage command; its team is
                // captured into the hit here, so the hit stands on its own afterwards.
                let Some(owner) = self.entities.get(c.actor) else {
                    return;
                };
                let owner_team = Some(owner.team);
                self.deal_damage(Hit {
                    target,
                    amount,
                    owner: c.actor,
                    owner_team,
                    credited: c.actor,
                });
            }
            CommandKind::AddModifier { modifier } => {
                if let Some(e) = self.entities.get_mut(c.actor) {
                    if e.stats.add(modifier).is_ok() {
                        let r = after_stats_change(e);
                        self.max_radius = self.max_radius.max(r);
                    }
                }
            }
            CommandKind::RemoveModifiers { source } => {
                if let Some(e) = self.entities.get_mut(c.actor) {
                    e.stats.remove_source(source);
                    let r = after_stats_change(e);
                    self.max_radius = self.max_radius.max(r);
                }
            }
            CommandKind::GrantElement { element } => {
                let valid = (element.0 as usize) < self.pack.elements().len();
                if let Some(l) = self
                    .entities
                    .get_mut(c.actor)
                    .and_then(|e| e.loadout.as_mut())
                {
                    if valid {
                        l.grant(element);
                    }
                }
            }
        }
    }

    fn ensure_grid(&mut self) {
        if self.grid_dirty {
            let ents = &self.entities;
            self.grid
                .rebuild(ents.iter().map(|(id, e)| (id.index, e.pos)));
            self.grid_dirty = false;
        }
    }

    /// One pass of circle separation; corrections accumulate then apply, so the result
    /// does not depend on iteration order. Static actors are immovable (weight 0).
    fn resolve_collisions(&mut self) {
        self.grid_dirty = true;
        self.ensure_grid();
        let ents = &self.entities;
        let corr = &mut self.corrections;
        corr.clear();
        corr.resize(ents.capacity(), Vec2::ZERO);
        let max_r = self.max_radius;
        let weight = |e: &Entity| if e.motion == Motion::Static { 0.0 } else { 1.0 };
        for (id, e) in ents.iter() {
            let i = id.index;
            let (er, ew) = (e.radius(), weight(e));
            self.grid.query(e.pos, er + max_r, |j| {
                if j <= i {
                    return;
                }
                let Some(o) = ents.by_index(j) else { return };
                let ow = weight(o);
                if ew + ow == 0.0 {
                    return;
                }
                let d = o.pos - e.pos;
                let min = er + o.radius();
                let d2 = d.length_squared();
                if d2 < min * min {
                    let dist = d2.sqrt();
                    // Coincident centres: fixed axis keeps the result deterministic.
                    let n = if dist > 1e-6 {
                        d * (1.0 / dist)
                    } else {
                        Vec2::new(1.0, 0.0)
                    };
                    let push = n * ((min - dist) / (ew + ow));
                    corr[i as usize] -= push * ew;
                    corr[j as usize] += push * ow;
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

    /// Order-sensitive FNV-1a hash of all authoritative state: config, pack, tick, RNG,
    /// entity store layout (vacant generations, free-list order), pending commands and
    /// every entity field. Excluded: derived caches (grid, corrections) and undrained
    /// events (output, not state). Any new state field must be added here.
    pub fn state_hash(&self) -> u64 {
        let mut h: u64 = 0xcbf2_9ce4_8422_2325;
        let mut mix = |v: u64| h = (h ^ v).wrapping_mul(0x100_0000_01b3);
        let c = &self.cfg;
        for f in [c.width, c.height, c.cell_size] {
            mix(f.to_bits() as u64);
        }
        mix(c.seed as u64);
        mix(self.pack.fingerprint());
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
        // Variable-length collections are prefixed with their length (structural delimiter).
        mix(self.commands.pending().count() as u64);
        for cmd in self.commands.pending() {
            mix(cmd.tick);
            mix(((cmd.actor.index as u64) << 32) | cmd.actor.generation as u64);
            cmd.kind.hash_into(&mut mix);
        }
        mix(self.entities.len() as u64);
        for (id, e) in self.entities.iter() {
            mix(((id.index as u64) << 32) | id.generation as u64);
            mix(e.archetype.0 as u64);
            mix(e.team.0 as u64);
            mix(e.motion as u64);
            mix(e.health as u32 as u64);
            for f in [
                e.pos.x,
                e.pos.y,
                e.prev_pos.x,
                e.prev_pos.y,
                e.vel.x,
                e.vel.y,
                e.facing,
                e.move_intent.x,
                e.move_intent.y,
            ] {
                mix(f.to_bits() as u64);
            }
            for s in StatId::ALL {
                mix(e.stats.get(s).to_bits() as u64);
            }
            mix(e.stats.modifiers().len() as u64);
            for m in e.stats.modifiers() {
                mix(m.stat as u64);
                mix(matches!(m.op, ModOp::Mul) as u64);
                mix(m.value.to_bits() as u64);
                mix(m.source as u64);
            }
            match &e.loadout {
                None => mix(u64::MAX),
                Some(l) => {
                    mix(l.capacity() as u64);
                    mix(l.active_index() as u64);
                    mix(l.elements().len() as u64);
                    for el in l.elements() {
                        mix(el.0 as u64);
                    }
                }
            }
        }
        h
    }
}

/// Re-establish invariants after any stat change: health clamped to the new max (never
/// refilled), and return the new radius so the caller keeps the collision
/// broad-phase bound (`max_radius`) >= every live radius.
fn after_stats_change(e: &mut Entity) -> f32 {
    e.health = e.health.min(e.max_health());
    e.radius()
}

/// Clamp inside the arena. With `react`, ballistic actors reflect and steered ones stop on that axis.
fn keep_in_bounds(e: &mut Entity, w: f32, h: f32, react: bool) {
    let r = e.radius();
    let motion = e.motion;
    for (p, v, hi) in [
        (&mut e.pos.x, &mut e.vel.x, w),
        (&mut e.pos.y, &mut e.vel.y, h),
    ] {
        let out_lo = *p < r;
        let out_hi = *p > hi - r;
        if out_lo || out_hi {
            *p = p.clamp(r, (hi - r).max(r));
            if react {
                *v = match motion {
                    Motion::Ballistic if out_lo => v.abs(),
                    Motion::Ballistic => -v.abs(),
                    Motion::Steered | Motion::Static => 0.0,
                };
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pack::ElementId;
    use crate::stats::Modifier;
    use crate::testing::{archetype, test_config, test_pack, test_world};

    fn cmd(w: &World, actor: EntityId, kind: CommandKind) -> Command {
        Command {
            tick: w.tick(),
            actor,
            kind,
        }
    }

    fn mv(w: &mut World, actor: EntityId, x: f32, y: f32) {
        let c = cmd(w, actor, CommandKind::Move { x, y });
        w.submit(c);
    }

    fn spawn(w: &mut World, name: &str, x: f32, y: f32) -> EntityId {
        let a = archetype(w, name);
        w.spawn_actor(a, Vec2::new(x, y))
    }

    fn hit(w: &World, owner: EntityId, target: EntityId, amount: i32) -> Hit {
        Hit {
            target,
            amount,
            owner,
            owner_team: w.entity(owner).map(|e| e.team),
            credited: owner,
        }
    }

    #[test]
    fn two_actors_driven_independently_by_commands() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 200.0, 500.0);
        let a = spawn(&mut w, "ally", 800.0, 500.0);
        mv(&mut w, p, 1.0, 0.0);
        mv(&mut w, a, 0.0, -1.0);
        for _ in 0..30 {
            w.step();
        }
        let (pe, ae) = (w.entity(p).unwrap(), w.entity(a).unwrap());
        assert!(pe.vel.x > 299.0 && pe.vel.y.abs() < 1e-3);
        assert!(ae.vel.y < -249.0 && ae.vel.x.abs() < 1e-3); // ally's own max_speed (data)
    }

    #[test]
    fn move_ignored_for_non_steered_and_dead_actors() {
        let mut w = test_world();
        let d = spawn(&mut w, "dummy", 500.0, 500.0);
        mv(&mut w, d, 1.0, 0.0);
        mv(&mut w, EntityId::NONE, 1.0, 0.0);
        w.step();
        assert_eq!(w.entity(d).unwrap().pos, Vec2::new(500.0, 500.0));
    }

    #[test]
    fn steered_accelerates_with_momentum_then_caps_and_decelerates() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 500.0, 500.0);
        mv(&mut w, p, 0.0, 1.0);
        w.step();
        let v1 = w.entity(p).unwrap().vel.y;
        assert!(v1 > 0.0 && v1 < 300.0, "not instant: {v1}");
        for _ in 0..30 {
            w.step();
        }
        assert!((w.entity(p).unwrap().vel.y - 300.0).abs() < 1e-3);
        assert!((w.entity(p).unwrap().facing - std::f32::consts::FRAC_PI_2).abs() < 1e-4);
        mv(&mut w, p, 0.0, 0.0);
        for _ in 0..31 {
            w.step();
        }
        let e = w.entity(p).unwrap();
        assert_eq!(e.vel, Vec2::ZERO);
        assert!(
            (e.facing - std::f32::consts::FRAC_PI_2).abs() < 1e-4,
            "facing kept"
        );
    }

    #[test]
    fn future_command_waits_for_its_tick() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 500.0, 500.0);
        w.submit(Command {
            tick: 3,
            actor: p,
            kind: CommandKind::Move { x: 1.0, y: 0.0 },
        });
        for _ in 0..3 {
            w.step();
        }
        assert_eq!(w.entity(p).unwrap().vel, Vec2::ZERO);
        w.step();
        assert!(w.entity(p).unwrap().vel.x > 0.0);
    }

    #[test]
    fn team_filter_blocks_friendly_damage_only() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let ally = spawn(&mut w, "ally", 200.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        assert!(!w.deal_damage(hit(&w, p, ally, 10)));
        assert_eq!(w.entity(ally).unwrap().health, 80);
        assert!(w.deal_damage(hit(&w, p, d, 10)));
        assert_eq!(w.entity(d).unwrap().health, 40);
        assert!(w.deal_damage(hit(&w, d, p, 5))); // enemies hit players
    }

    #[test]
    fn friendly_fire_flag_from_pack_data() {
        let json = crate::testing::TEST_PACK_JSON
            .replace(r#""friendly_fire": false"#, r#""friendly_fire": true"#);
        let pack = Arc::new(Pack::from_json(&json).unwrap());
        let mut w = World::new(test_config(), pack);
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let ally = spawn(&mut w, "ally", 200.0, 100.0);
        assert!(w.deal_damage(hit(&w, p, ally, 10)));
    }

    #[test]
    fn attribution_recorded_and_death_despawns_after_event() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        let mut ev = Vec::new();
        w.drain_events(&mut ev);
        let credited = spawn(&mut w, "ally", 600.0, 600.0);
        w.drain_events(&mut ev);
        // Owner died before the hit lands: team captured at creation still filters.
        let stale_owner = Hit {
            credited,
            ..hit(&w, p, d, 50)
        };
        w.despawn(p);
        w.drain_events(&mut ev);
        assert!(w.deal_damage(stale_owner));
        w.drain_events(&mut ev);
        assert_eq!(
            ev,
            vec![
                Event::Damaged {
                    target: d,
                    owner: p,
                    credited,
                    amount: 50
                },
                Event::Died { id: d, credited },
                Event::Despawned {
                    id: d,
                    archetype: archetype(&w, "dummy")
                },
            ]
        );
        assert!(w.entity(d).is_none());
        assert!(
            !w.deal_damage(hit(&w, credited, d, 1)),
            "dead target ignored"
        );
    }

    #[test]
    fn damage_via_command_uses_actor_as_owner() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        let ally = spawn(&mut w, "ally", 500.0, 100.0);
        for (target, amount) in [(d, 20), (ally, 20), (d, -5)] {
            let c = cmd(&w, p, CommandKind::Damage { target, amount });
            w.submit(c);
        }
        w.step();
        assert_eq!(
            w.entity(d).unwrap().health,
            30,
            "negative damage clamps to 0"
        );
        assert_eq!(w.entity(ally).unwrap().health, 80);
    }

    #[test]
    fn modifier_commands_change_movement_and_clamp_health() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 500.0, 500.0);
        let m = |stat, op, value| CommandKind::AddModifier {
            modifier: Modifier {
                stat,
                op,
                value,
                source: 9,
            },
        };
        for k in [
            m(StatId::MaxSpeed, ModOp::Mul, 2.0),
            m(StatId::MaxHealth, ModOp::Add, -60.0),
        ] {
            let c = cmd(&w, p, k);
            w.submit(c);
        }
        mv(&mut w, p, 1.0, 0.0);
        for _ in 0..40 {
            w.step();
        }
        let e = w.entity(p).unwrap();
        assert!((e.vel.x - 600.0).abs() < 1e-3);
        assert_eq!((e.health, e.max_health()), (40, 40));
        let c = cmd(&w, p, CommandKind::RemoveModifiers { source: 9 });
        w.submit(c);
        w.step();
        let e = w.entity(p).unwrap();
        assert_eq!((e.health, e.max_health()), (40, 100), "health not refilled");
    }

    #[test]
    fn grant_element_validates_and_respects_capacity() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 500.0, 500.0);
        let d = spawn(&mut w, "dummy", 100.0, 100.0);
        for (actor, e) in [(p, 1), (p, 99), (p, 0), (p, 1), (d, 0)] {
            let c = cmd(
                &w,
                actor,
                CommandKind::GrantElement {
                    element: ElementId(e),
                },
            );
            w.submit(c);
        }
        w.step();
        let l = w.entity(p).unwrap().loadout.as_ref().unwrap();
        assert_eq!(l.elements(), &[ElementId(1), ElementId(0)]);
        assert_eq!(l.active(), Some(ElementId(1)));
        assert!(w.entity(d).unwrap().loadout.is_none());
    }

    #[test]
    fn spawn_command_validates_archetype() {
        let mut w = test_world();
        for a in [archetype(&w, "dummy"), ArchetypeId(999)] {
            let c = cmd(
                &w,
                EntityId::NONE,
                CommandKind::Spawn {
                    archetype: a,
                    x: 50.0,
                    y: 50.0,
                },
            );
            w.submit(c);
        }
        w.step();
        assert_eq!(w.entities().len(), 1);
    }

    #[test]
    fn new_archetype_through_data_only() {
        let json = crate::testing::TEST_PACK_JSON.replace(
            r#""archetypes": ["#,
            r#""archetypes": [
    { "id": "brute", "team": "enemy", "motion": "steered",
      "stats": { "max_health": 400, "max_speed": 90, "accel": 300, "radius": 30 } },"#,
        );
        let pack = Arc::new(Pack::from_json(&json).unwrap());
        let mut w = World::new(test_config(), pack);
        let b = spawn(&mut w, "brute", 500.0, 500.0);
        mv(&mut w, b, -1.0, 0.0);
        for _ in 0..60 {
            w.step();
        }
        let e = w.entity(b).unwrap();
        assert_eq!((e.health, e.radius()), (400, 30.0));
        assert!((e.vel.x + 90.0).abs() < 1e-3);
        assert_eq!(w.pack().teams()[e.team.0 as usize], "enemy");
    }

    #[test]
    fn overlapping_movers_separate_and_static_is_immovable() {
        let mut w = test_world();
        let a = spawn(&mut w, "ally", 100.0, 100.0);
        let b = spawn(&mut w, "ally", 104.0, 100.0);
        let d = spawn(&mut w, "dummy", 500.0, 500.0);
        let p = spawn(&mut w, "player", 510.0, 500.0);
        w.step();
        let (pa, pb) = (w.entity(a).unwrap().pos, w.entity(b).unwrap().pos);
        assert!((pb - pa).length() >= 24.0 - 1e-3);
        assert_eq!(w.entity(d).unwrap().pos, Vec2::new(500.0, 500.0));
        assert!(
            (w.entity(p).unwrap().pos.x - 530.0).abs() < 1e-3,
            "mover takes full push"
        );
    }

    #[test]
    fn ballistic_reflects_and_stays_in_bounds() {
        let mut w = test_world();
        let id = spawn(&mut w, "bouncer", 995.0, 500.0);
        w.entities.get_mut(id).unwrap().vel = Vec2::new(600.0, 0.0);
        w.step();
        let e = w.entity(id).unwrap();
        assert!(e.vel.x < 0.0);
        assert!(e.pos.x <= 1000.0 - e.radius());
    }

    #[test]
    fn query_radius_sees_spawns_and_not_despawns() {
        let mut w = test_world();
        let a = spawn(&mut w, "bouncer", 200.0, 200.0);
        let b = spawn(&mut w, "bouncer", 230.0, 200.0);
        spawn(&mut w, "bouncer", 600.0, 600.0);
        let mut out = Vec::new();
        w.query_radius(Vec2::new(210.0, 200.0), 25.0, &mut out);
        assert_eq!(out, vec![a, b]);
        w.despawn(a);
        w.query_radius(Vec2::new(210.0, 200.0), 25.0, &mut out);
        assert_eq!(out, vec![b]);
    }

    #[test]
    fn spawn_and_despawn_emit_events_once() {
        let mut w = test_world();
        let bouncer = archetype(&w, "bouncer");
        let id = w.spawn_random(bouncer);
        assert!(w.despawn(id));
        assert!(!w.despawn(id));
        let mut ev = Vec::new();
        w.drain_events(&mut ev);
        assert_eq!(
            ev,
            vec![
                Event::Spawned {
                    id,
                    archetype: bouncer
                },
                Event::Despawned {
                    id,
                    archetype: bouncer
                }
            ]
        );
    }

    // --- PR #4 review regressions ---

    fn events(w: &mut World) -> Vec<Event> {
        let mut ev = Vec::new();
        w.drain_events(&mut ev);
        ev
    }

    #[test]
    fn damage_command_from_dead_or_absent_actor_is_rejected() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        // Queued while p was alive, applied after p died.
        let c = cmd(
            &w,
            p,
            CommandKind::Damage {
                target: d,
                amount: 10,
            },
        );
        w.submit(c);
        w.despawn(p);
        let c = cmd(
            &w,
            EntityId::NONE,
            CommandKind::Damage {
                target: d,
                amount: 10,
            },
        );
        w.submit(c);
        events(&mut w);
        w.step();
        assert_eq!(w.entity(d).unwrap().health, 50);
        assert!(events(&mut w).is_empty());
    }

    #[test]
    fn committed_hit_keeps_captured_team_after_owner_dies() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let ally = spawn(&mut w, "ally", 200.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        let on_ally = hit(&w, p, ally, 10);
        let on_dummy = hit(&w, p, d, 10);
        w.despawn(p);
        // Same slot reused by an enemy: a live owner lookup would now see the wrong team.
        let impostor = spawn(&mut w, "dummy", 900.0, 900.0);
        assert_eq!(impostor.index, p.index);
        assert!(!w.deal_damage(on_ally), "still filtered as player-team hit");
        assert!(w.deal_damage(on_dummy));
        assert_eq!(w.entity(ally).unwrap().health, 80);
        assert_eq!(w.entity(d).unwrap().health, 40);
    }

    #[test]
    fn zero_damage_is_a_noop_without_event() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        events(&mut w);
        let before = w.state_hash();
        assert!(!w.deal_damage(hit(&w, p, d, 0)));
        assert!(!w.deal_damage(hit(&w, p, d, -7)));
        assert!(events(&mut w).is_empty());
        assert_eq!(w.state_hash(), before);
    }

    #[test]
    fn overkill_reports_health_actually_removed() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 100.0, 100.0);
        let d = spawn(&mut w, "dummy", 300.0, 100.0);
        w.deal_damage(hit(&w, p, d, 45));
        events(&mut w);
        assert!(w.deal_damage(hit(&w, p, d, 1000)));
        let ev = events(&mut w);
        assert_eq!(
            ev[0],
            Event::Damaged {
                target: d,
                owner: p,
                credited: p,
                amount: 5
            }
        );
        assert_eq!(ev[1], Event::Died { id: d, credited: p });
    }

    #[test]
    fn invalid_modifier_command_leaves_state_unchanged() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 500.0, 500.0);
        let before = w.state_hash();
        for value in [f32::NAN, f32::INFINITY, -2.0, 1.0e9] {
            let c = cmd(
                &w,
                p,
                CommandKind::AddModifier {
                    modifier: Modifier {
                        stat: StatId::Radius,
                        op: ModOp::Mul,
                        value,
                        source: 1,
                    },
                },
            );
            w.submit(c);
        }
        w.step();
        let e = w.entity(p).unwrap();
        assert!(e.stats.modifiers().is_empty());
        assert_eq!(e.radius(), 14.0);
        assert_ne!(w.state_hash(), before, "tick advanced");
    }

    #[test]
    fn modifier_removal_restoring_radius_keeps_broad_phase_bound() {
        // Order matters: shrink first (x0.1), then +100 while shrunk => radius 11.4 and
        // max_radius stays at the spawn value. Removing the shrink restores radius 114,
        // which must raise max_radius or collision queries would miss contacts.
        let mut w = test_world();
        let p = spawn(&mut w, "player", 300.0, 500.0);
        let other = spawn(&mut w, "ally", 410.0, 500.0); // within 114 + 12 of p
        let m = |op, value, source| CommandKind::AddModifier {
            modifier: Modifier {
                stat: StatId::Radius,
                op,
                value,
                source,
            },
        };
        for k in [m(ModOp::Mul, 0.1, 1), m(ModOp::Add, 100.0, 2)] {
            let c = cmd(&w, p, k);
            w.submit(c);
        }
        w.step();
        assert!((w.entity(p).unwrap().radius() - 11.4).abs() < 1e-3);
        let c = cmd(&w, p, CommandKind::RemoveModifiers { source: 1 });
        w.submit(c);
        w.step();
        let r = w.entity(p).unwrap().radius();
        assert_eq!(r, 114.0);
        assert!(
            w.max_radius >= r,
            "broad-phase bound {} < radius {r}",
            w.max_radius
        );
        let gap = (w.entity(other).unwrap().pos - w.entity(p).unwrap().pos).length();
        assert!(
            gap >= r + 12.0 - 1e-3,
            "restored radius collides: gap {gap}"
        );
    }

    // --- state hash coverage ---

    fn dummy(w: &mut World) -> EntityId {
        spawn(w, "bouncer", 300.0, 300.0)
    }

    #[test]
    fn hash_covers_world_config_and_pack() {
        let base = test_config();
        let h = World::new(base, test_pack()).state_hash();
        for cfg in [
            WorldConfig {
                cell_size: 64.0,
                ..base
            },
            WorldConfig {
                width: 1001.0,
                ..base
            },
            WorldConfig {
                height: 999.0,
                ..base
            },
        ] {
            assert_ne!(h, World::new(cfg, test_pack()).state_hash());
        }
        let other = crate::testing::TEST_PACK_JSON.replace("\"radius\": 14", "\"radius\": 15");
        let pack = Arc::new(Pack::from_json(&other).unwrap());
        assert_ne!(h, World::new(base, pack).state_hash());
    }

    #[test]
    fn hash_covers_vacant_slot_generations() {
        let (mut a, mut b) = (test_world(), test_world());
        let id = dummy(&mut a);
        a.despawn(id);
        for _ in 0..2 {
            let id = dummy(&mut b);
            b.despawn(id);
        }
        assert_ne!(a.state_hash(), b.state_hash());
        assert_ne!(dummy(&mut a), dummy(&mut b));
    }

    #[test]
    fn hash_covers_free_list_order() {
        let (mut a, mut b) = (test_world(), test_world());
        let (ax, ay) = (dummy(&mut a), dummy(&mut a));
        let (bx, by) = (dummy(&mut b), dummy(&mut b));
        a.despawn(ax);
        a.despawn(ay);
        b.despawn(by);
        b.despawn(bx);
        assert_ne!(a.state_hash(), b.state_hash());
        assert_ne!(dummy(&mut a), dummy(&mut b));
    }

    #[test]
    fn hash_covers_health_modifiers_and_loadout() {
        let base = || {
            let mut w = test_world();
            let p = spawn(&mut w, "player", 500.0, 500.0);
            (w, p)
        };
        let (w0, _) = base();
        let h0 = w0.state_hash();
        let (mut w1, p1) = base();
        w1.entities.get_mut(p1).unwrap().health -= 1;
        let (mut w2, p2) = base();
        w2.entities
            .get_mut(p2)
            .unwrap()
            .stats
            .add(Modifier {
                stat: StatId::Accel,
                op: ModOp::Add,
                value: 0.0, // resolved value unchanged; the modifier itself is state
                source: 1,
            })
            .unwrap();
        let (mut w3, p3) = base();
        w3.entities
            .get_mut(p3)
            .unwrap()
            .loadout
            .as_mut()
            .unwrap()
            .grant(ElementId(0));
        let hashes = [h0, w1.state_hash(), w2.state_hash(), w3.state_hash()];
        for i in 0..hashes.len() {
            for j in i + 1..hashes.len() {
                assert_ne!(hashes[i], hashes[j], "{i} vs {j}");
            }
        }
    }

    #[test]
    fn identical_histories_hash_equal() {
        let run = || {
            let mut w = test_world();
            let b = archetype(&w, "bouncer");
            let ids: Vec<_> = (0..5).map(|_| w.spawn_random(b)).collect();
            w.despawn(ids[1]);
            w.despawn(ids[3]);
            w.step();
            w.state_hash()
        };
        assert_eq!(run(), run());
    }
}
