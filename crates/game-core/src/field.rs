//! Phenomena (fields) runtime store and per-tick update (M5).
//!
//! Fields live in their own generational store, separate from actors (plan §2.1), so actor
//! buffers, AI, admission, collision and the M4 horde benchmark are unaffected by field
//! counts. Every field carries ADR 0006 attribution: owner, team captured at creation,
//! credited actor, a bounded contributor list and lineage depth. Environment fields use
//! `EntityId::NONE` and no team.
//!
//! Statuses on actors are applied through the stat-modifier system: a slow is a MaxSpeed
//! Mul modifier with a reserved source id, removed when the status ends.

use crate::entity::EntityId;
use crate::pack::TeamId;
use crate::phenomena::{PhenomenonId, StatusId};
use crate::stats::{ModOp, Modifier, StatId};
use crate::vec2::Vec2;
use crate::world::{Event, Hit, World};
use std::sync::Arc;

/// Modifier sources at or above this value are reserved for statuses (status id added).
pub const STATUS_MODIFIER_SOURCE: u32 = 0xFFFF_0000;
/// Unit vector a quarter turn from the radius `r` (zero at the centre).
fn tangent(r: Vec2) -> Vec2 {
    Vec2::new(-r.y, r.x).normalize_or(Vec2::ZERO)
}

/// One position an emitter produces this tick, applied after motion and expiry.
struct Emission {
    spawn: Option<PhenomenonId>,
    burst: Option<crate::phenomena::EmitBurst>,
    field: FieldId,
    pos: Vec2,
    angle: f32,
    origin: Origin,
    meter: bool,
}

/// Contributors kept per field (oldest first; later ones are dropped).
pub const MAX_CONTRIBUTORS: usize = 4;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct FieldId {
    pub index: u32,
    pub generation: u32,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Field {
    pub def: PhenomenonId,
    pub pos: Vec2,
    pub prev_pos: Vec2,
    pub vel: Vec2,
    /// Orientation in radians (line shapes run along it).
    pub angle: f32,
    /// Ticks left; the field expires when it reaches 0.
    pub remaining: u32,
    /// Ticks since spawn (drives periodic effects).
    pub age: u32,
    pub owner: EntityId,
    pub owner_team: Option<TeamId>,
    pub credited: EntityId,
    pub contributors: Vec<EntityId>,
    /// Reaction generations that led to this field (0 = cast directly).
    pub lineage: u8,
    /// Monotonic spawn serial: stable ordering and tie-breaks.
    pub serial: u64,
    /// Water Draw in progress.
    pub draw: Option<crate::manipulate::DrawMotion>,
    /// Momentum decay per second while moving freely (Air Carry); 0 = keeps its speed.
    pub drag: f32,
    /// Bodies inside are carried along the field's motion at `push / mass` (Draw, Carry).
    pub push: f32,
    /// Actors a piercing projectile already hit (generation-safe ids; kept when carried).
    pub hit: Vec<EntityId>,
    /// Follows its caster's active action (M6.1b `attach`); ends when that action does.
    pub attached: bool,
    /// A projectile stopped at a wall or the arena edge; it ends as `FieldEnd::Blocked`.
    /// Presentation provenance only: never read by a rule, not hashed.
    pub stopped: bool,
}

/// Why a field ended (`Event::FieldEnded`); the contract's code is the discriminant.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum FieldEnd {
    /// Its lifetime ran out.
    Expired = 0,
    /// A projectile spent on what it hit.
    Hit = 1,
    /// A projectile that stopped at a wall or the arena edge, then ran out.
    Blocked = 2,
    /// Used up by a reaction (including a transform, which keeps the id) or a Manipulate.
    Consumed = 3,
    /// Replaced: displaced by its owner's newer field, or settled into another field.
    Replaced = 4,
    /// A projectile broken by a wall rising over it.
    Broken = 5,
    /// An attached field whose caster's action ended.
    Detached = 6,
}

impl FieldEnd {
    /// The v5 `consumed` flag: reactions, manipulation and projectile hits.
    pub fn consumed(self) -> bool {
        matches!(self, FieldEnd::Hit | FieldEnd::Consumed | FieldEnd::Broken)
    }
}

/// Default hit limit of a piercing wave (`projectile.max_hits`); it ends at the limit.
pub const MAX_PIERCE_HITS: usize = 16;

/// What created a field and who answers for it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Origin {
    pub owner: EntityId,
    pub owner_team: Option<TeamId>,
    pub credited: EntityId,
    pub lineage: u8,
}

impl Origin {
    pub const ENVIRONMENT: Origin = Origin {
        owner: EntityId::NONE,
        owner_team: None,
        credited: EntityId::NONE,
        lineage: 0,
    };
}

struct Slot {
    generation: u32,
    field: Option<Field>,
}

#[derive(Default)]
pub struct Fields {
    slots: Vec<Slot>,
    free: Vec<u32>,
    live: usize,
    next_serial: u64,
}

impl Fields {
    fn insert(&mut self, mut f: Field) -> FieldId {
        f.serial = self.next_serial;
        self.next_serial += 1;
        self.live += 1;
        if let Some(index) = self.free.pop() {
            let s = &mut self.slots[index as usize];
            s.field = Some(f);
            FieldId {
                index,
                generation: s.generation,
            }
        } else {
            self.slots.push(Slot {
                generation: 0,
                field: Some(f),
            });
            FieldId {
                index: self.slots.len() as u32 - 1,
                generation: 0,
            }
        }
    }

    fn remove(&mut self, id: FieldId) -> Option<Field> {
        let s = self.slots.get_mut(id.index as usize)?;
        if s.generation != id.generation {
            return None;
        }
        let f = s.field.take()?;
        s.generation = s.generation.wrapping_add(1);
        self.free.push(id.index);
        self.live -= 1;
        Some(f)
    }

    pub fn get(&self, id: FieldId) -> Option<&Field> {
        let s = self.slots.get(id.index as usize)?;
        (s.generation == id.generation)
            .then_some(s.field.as_ref())
            .flatten()
    }

    pub fn get_mut(&mut self, id: FieldId) -> Option<&mut Field> {
        let s = self.slots.get_mut(id.index as usize)?;
        if s.generation != id.generation {
            return None;
        }
        s.field.as_mut()
    }

    pub fn len(&self) -> usize {
        self.live
    }

    pub fn is_empty(&self) -> bool {
        self.live == 0
    }

    /// Live fields in stable slot order.
    pub fn iter(&self) -> impl Iterator<Item = (FieldId, &Field)> {
        self.slots.iter().enumerate().filter_map(|(i, s)| {
            s.field.as_ref().map(|f| {
                (
                    FieldId {
                        index: i as u32,
                        generation: s.generation,
                    },
                    f,
                )
            })
        })
    }

    pub(crate) fn hash_into(&self, mix: &mut impl FnMut(u64)) {
        let id = |e: EntityId| ((e.index as u64) << 32) | e.generation as u64;
        mix(self.next_serial);
        mix(self.slots.len() as u64);
        for s in &self.slots {
            mix(((s.generation as u64) << 1) | s.field.is_some() as u64);
        }
        mix(self.free.len() as u64);
        for &i in &self.free {
            mix(i as u64);
        }
        for (_, f) in self.iter() {
            mix(f.def.0 as u64);
            for v in [
                f.pos.x,
                f.pos.y,
                f.prev_pos.x,
                f.prev_pos.y,
                f.vel.x,
                f.vel.y,
                f.angle,
            ] {
                mix(v.to_bits() as u64);
            }
            mix(f.remaining as u64);
            mix(f.age as u64);
            mix(id(f.owner));
            mix(f.owner_team.map_or(u64::MAX, |t| t.0 as u64));
            mix(id(f.credited));
            mix(f.contributors.len() as u64);
            for &c in &f.contributors {
                mix(id(c));
            }
            mix(f.lineage as u64);
            mix(f.serial);
            mix(f.drag.to_bits() as u64);
            mix(f.push.to_bits() as u64);
            mix(f.attached as u64);
            mix(f.hit.len() as u64);
            for &h in &f.hit {
                mix(id(h));
            }
            match f.draw {
                None => mix(u64::MAX),
                Some(d) => {
                    for v in [d.dest.x, d.dest.y, d.speed, d.push] {
                        mix(v.to_bits() as u64);
                    }
                }
            }
        }
    }
}

/// A status on an actor. Damage from it is attributed to whoever applied it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ActiveStatus {
    pub id: StatusId,
    pub remaining: u32,
    pub age: u32,
    pub owner_team: Option<TeamId>,
    pub credited: EntityId,
}

impl World {
    /// Spawn a phenomenon. Refused (None, counted) at the store limit for its kind
    /// ([`World::field_cap`]); a source first replaces its owner's previous one. Panics on
    /// a def id not from this pack (caller bug).
    pub fn spawn_field(&mut self, def: PhenomenonId, pos: Vec2, origin: Origin) -> Option<FieldId> {
        self.spawn_field_oriented(def, pos, 0.0, origin)
    }

    /// Spawn a phenomenon with an orientation (line shapes run along `angle`).
    pub fn spawn_field_oriented(
        &mut self,
        def: PhenomenonId,
        pos: Vec2,
        angle: f32,
        origin: Origin,
    ) -> Option<FieldId> {
        let d = self
            .pack
            .phenomenon_def(def)
            .expect("phenomenon id from this pack");
        let (source, lifetime, solid, shape, drag) =
            (d.source, d.lifetime, d.solid, d.shape, d.drag);
        // Replacement is atomic: what this spawn would end, ends only if it is placed.
        let displaced = self.displaced_by(def, origin.owner);
        if self.fields.len() - displaced.len() >= self.field_cap(source) {
            self.refused_fields += 1;
            return None;
        }
        for id in displaced {
            self.end_field_as(id, FieldEnd::Replaced);
        }
        if self.fields.len() >= self.field_cap(source) {
            self.refused_fields += 1;
            return None;
        }
        let pos = Vec2::new(
            pos.x.clamp(0.0, self.cfg.width),
            pos.y.clamp(0.0, self.cfg.height),
        );
        let mut contributors = Vec::new();
        if origin.owner != EntityId::NONE {
            contributors.push(origin.owner);
        }
        let id = self.fields.insert(Field {
            def,
            pos,
            prev_pos: pos,
            vel: Vec2::ZERO,
            angle,
            remaining: lifetime,
            age: 0,
            owner: origin.owner,
            owner_team: origin.owner_team,
            credited: origin.credited,
            contributors,
            lineage: origin.lineage,
            serial: 0,
            draw: None,
            drag,
            push: 0.0,
            hit: Vec::new(),
            attached: false,
            stopped: false,
        });
        self.events.push(Event::FieldSpawned {
            field: id,
            def,
            action: self.spawning_action,
            parent: self.spawning_parent,
        });
        if solid {
            self.clear_rising_wall(shape, pos, angle, origin.owner);
        }
        Some(id)
    }

    /// Fields a spawn of `def` for `owner` ends first: the owner's oldest beyond
    /// `max_per_owner` (of `def`, and of what `def` settles into, so the caster's own wall
    /// never stops the new stone; EH01) and, for a source, the owner's previous one.
    fn displaced_by(&self, def: PhenomenonId, owner: EntityId) -> Vec<FieldId> {
        let mut out = Vec::new();
        if owner == EntityId::NONE {
            return out;
        }
        let d = self.pack.phenomenon_def(def).expect("pack phenomenon");
        let into = d
            .settle
            .and_then(|i| Some((i, self.pack.phenomenon_def(i)?.max_per_owner)));
        for (def, limit) in [(def, d.max_per_owner)].into_iter().chain(into) {
            if limit == 0 {
                continue;
            }
            // At most `limit` live per owner: the oldest ones end first (serial order).
            let mut mine: Vec<(u64, FieldId)> = self
                .fields
                .iter()
                .filter(|(_, f)| f.def == def && f.owner == owner)
                .map(|(id, f)| (f.serial, id))
                .collect();
            mine.sort_unstable_by_key(|m| m.0);
            let n = (mine.len() + 1).saturating_sub(limit as usize);
            out.extend(mine.iter().take(n).map(|m| m.1));
        }
        if d.source {
            // One live source per (owner, definition): a new cast ends the old one.
            for (id, f) in self.fields.iter() {
                if f.def == def && f.owner == owner && !out.contains(&id) {
                    out.push(id);
                }
            }
        }
        out
    }

    /// A rising solid field moves bodies it lands on to its far side from the owner, so
    /// the wall ends up between them (M61-D11). Without a live owner: the nearest side.
    /// Projectiles it lands on break: they could otherwise reach the moved bodies.
    fn clear_rising_wall(
        &mut self,
        shape: crate::phenomena::Shape,
        pos: Vec2,
        angle: f32,
        owner: EntityId,
    ) {
        let pack = Arc::clone(&self.pack);
        let broken: Vec<FieldId> = self
            .fields
            .iter()
            .filter(|(_, f)| {
                pack.phenomenon_def(f.def).is_some_and(|d| {
                    d.projectile.is_some() && d.shape.overlaps(f.pos, f.angle, &shape, pos, angle)
                })
            })
            .map(|(id, _)| id)
            .collect();
        for id in broken {
            self.end_field_as(id, FieldEnd::Broken);
        }
        let owner_pos = self.entities.get(owner).map(|e| e.pos);
        let (a, b, half) = shape.core(pos, angle);
        let ab = b - a;
        let touched: Vec<EntityId> = self
            .entities
            .iter()
            .filter(|(id, e)| {
                e.motion != crate::entity::Motion::Static
                    && *id != owner
                    && shape.touches(pos, angle, e.pos, e.radius())
            })
            .map(|(id, _)| id)
            .collect();
        // Never across another wall or out of the arena: every obstacle but this one.
        let own = crate::map::Collider::Capsule {
            a: [a.x, a.y],
            b: [b.x, b.y],
            radius: half,
        };
        let others: Vec<_> = self
            .active_colliders()
            .into_iter()
            .filter(|c| *c != own)
            .collect();
        let (w, h) = (self.cfg.width, self.cfg.height);
        for id in touched {
            let e = self.entities.get_mut(id).expect("live");
            let r = e.radius();
            let t = if ab.length_squared() > 1e-12 {
                ((e.pos - a).dot(ab) / ab.length_squared()).clamp(0.0, 1.0)
            } else {
                0.0
            };
            let on_axis = a + ab * t;
            let near = shape.away(pos, angle, e.pos);
            let far = owner_pos.map_or(near, |o| shape.away(pos, angle, o) * -1.0);
            let clear = |to: Vec2| {
                (r..=w - r).contains(&to.x)
                    && (r..=h - r).contains(&to.y)
                    && !others
                        .iter()
                        .any(|c| c.overlaps(to, r) || c.blocks_segment(e.pos, to, r))
            };
            // Far side first; else the nearest side; else the caster's side (against an
            // arena edge both may be blocked); else leave it to normal push-out.
            if let Some(to) = [far, near, far * -1.0]
                .into_iter()
                .map(|side| on_axis + side * (half + r + 0.01))
                .find(|&to| clear(to))
            {
                e.pos = to;
                self.grid_dirty = true; // same-tick queries must see the new position
            }
        }
    }

    /// Where a projectile launched from `from` toward `to` starts: `to`, or, when a wall
    /// ahead is in the way, the last point along the path (2 px steps) where its shape is
    /// still clear of that wall. Without this a point-blank cast spawns past the wall.
    /// `None` when no clear spot exists (the shot breaks on the wall, unplaced): the final
    /// spot must be clear of every wall and inside the arena (no later clamp moves it).
    pub(crate) fn short_of_walls(
        &self,
        def: PhenomenonId,
        from: Vec2,
        to: Vec2,
        angle: f32,
        owner: EntityId,
    ) -> Option<Vec2> {
        let Some(d) = self
            .pack
            .phenomenon_def(def)
            .filter(|d| d.projectile.is_some())
        else {
            return Some(to);
        };
        // Walls this launch ends (the caster's previous one) do not stop it.
        let displaced = self.displaced_by(def, owner);
        // (centre, angle, shape, ahead of the caster)
        let walls: Vec<_> = self
            .fields
            .iter()
            .filter(|(id, _)| !displaced.contains(id))
            .filter_map(|(_, f)| {
                let w = self.pack.phenomenon_def(f.def).filter(|w| w.solid)?;
                let (a, b, _) = w.shape.core(f.pos, f.angle);
                let ab = b - a;
                let t = if ab.length_squared() > 1e-12 {
                    ((from - a).dot(ab) / ab.length_squared()).clamp(0.0, 1.0)
                } else {
                    0.0
                };
                let ahead = (a + ab * t - from).dot(to - from) > 0.0;
                Some((f.pos, f.angle, w.shape, ahead))
            })
            .collect();
        // A field that settles into a wall must never start in a map wall either (EH01):
        // map walls stop it wherever they are, ahead or behind.
        let map = if d.settle.is_some() {
            self.map_colliders()
        } else {
            Vec::new()
        };
        if walls.is_empty() && d.settle.is_none() {
            return Some(to);
        }
        let (w, h) = (self.cfg.width, self.cfg.height);
        let meets = |p: Vec2, only_ahead: bool| {
            (d.settle.is_some() && !shape_in_arena(d.shape, p, angle, w, h))
                || shape_hits_colliders(d.shape, p, angle, &map)
                || walls.iter().any(|&(c, a, s, ahead)| {
                    (ahead || !only_ahead) && d.shape.overlaps(p, angle, &s, c, a)
                })
        };
        let clear =
            |p: Vec2| (0.0..=w).contains(&p.x) && (0.0..=h).contains(&p.y) && !meets(p, false);
        // Only walls ahead stop the shot: one behind the caster must not stop a shot away
        // from it. A long shot already meeting a wall ahead at the caster would reach
        // through it: it starts behind the caster instead, so it still sweeps the near side.
        let start = from;
        let mut from = from;
        if meets(from, true) {
            if d.settle.is_some() {
                return None; // no room in front: a wall must not rise behind the caster
            }
            let back = (from - to).normalize_or(Vec2::ZERO) * 2.0;
            from = (0..=(d.shape.reach() as u32))
                .map(|i| from + back * i as f32)
                .find(|&p| clear(p))?;
        }
        let n = ((to - from).length() / 2.0).ceil().max(1.0) as u32;
        let (mut last, mut stopped) = (from, false);
        for i in 1..=n {
            let p = from + (to - from) * (i as f32 / n as f32);
            if meets(p, true) {
                stopped = true;
                break;
            }
            last = p;
        }
        if from == start && !stopped {
            return Some(to); // no wall ahead in the way: unchanged (the arena clamp applies)
        }
        // A moved spot must be clear of walls behind too and inside the arena, or the
        // shot is not placed at all.
        clear(last).then_some(last)
    }

    /// Spawns refused because the store was full (hashed).
    pub fn refused_fields(&self) -> u64 {
        self.refused_fields
    }

    /// Live-field limit: `max_phenomena`, minus the reserved slots for non-sources.
    pub fn field_cap(&self, source: bool) -> usize {
        let r = self.pack.rules();
        let reserved = if source { 0 } else { r.reserved_phenomena };
        (r.max_phenomena - reserved) as usize
    }

    /// Remove a field. `consumed` distinguishes reactions/manipulation from expiry.
    /// Replaces a settling field with its `settle.into`, at its position and angle and
    /// with its origin, through the normal spawn path (rising-wall clearing, limits).
    /// Its own slot is freed first, so a full store still takes the new field.
    fn settle_field(&mut self, id: FieldId) {
        let Some(f) = self.fields.get(id) else {
            return;
        };
        let Some(into) = self.pack.phenomenon_def(f.def).and_then(|d| d.settle) else {
            return;
        };
        let (pos, angle) = (f.pos, f.angle);
        // The replacement's whole shape must fit: inside the arena, clear of map walls and
        // of solid fields, including walls risen earlier this tick (two stones settling
        // into one spot: the later one, in id order, leaves no wall).
        let (w, h) = (self.cfg.width, self.cfg.height);
        let blocked = self.pack.phenomenon_def(into).is_none_or(|d| {
            !shape_in_arena(d.shape, pos, angle, w, h)
                || shape_hits_colliders(d.shape, pos, angle, &self.active_colliders())
        });
        let origin = Origin {
            owner: f.owner,
            owner_team: f.owner_team,
            credited: f.credited,
            lineage: f.lineage,
        };
        self.end_field_as(id, FieldEnd::Replaced);
        if !blocked {
            self.spawning_parent = Some(id);
            self.spawn_field_oriented(into, pos, angle, origin);
            self.spawning_parent = None;
        }
    }

    /// Remove a field from outside the rules (tests, tools): consumed or expired.
    pub fn end_field(&mut self, id: FieldId, consumed: bool) -> bool {
        self.end_field_as(
            id,
            if consumed {
                FieldEnd::Consumed
            } else {
                FieldEnd::Expired
            },
        )
    }

    pub(crate) fn end_field_as(&mut self, id: FieldId, reason: FieldEnd) -> bool {
        match self.fields.remove(id) {
            Some(f) => {
                self.events.push(Event::FieldEnded {
                    field: id,
                    def: f.def,
                    consumed: reason.consumed(),
                    reason,
                    pos: f.pos,
                });
                let by_itself = matches!(
                    reason,
                    FieldEnd::Expired | FieldEnd::Hit | FieldEnd::Blocked
                );
                let leaves = self.pack.phenomenon_def(f.def).and_then(|d| d.leaves);
                if let Some(into) = leaves.filter(|_| by_itself) {
                    let origin = Origin {
                        owner: f.owner,
                        owner_team: f.owner_team,
                        credited: f.credited,
                        lineage: f.lineage,
                    };
                    self.spawn_field_oriented(into, f.pos, f.angle, origin);
                }
                true
            }
            None => false,
        }
    }

    pub fn fields(&self) -> &Fields {
        &self.fields
    }

    /// Apply (or refresh) a status. Refresh, no stacking (plan §2.4).
    pub fn apply_status(
        &mut self,
        target: EntityId,
        status: StatusId,
        ticks: u32,
        owner_team: Option<TeamId>,
        credited: EntityId,
    ) {
        let Some(def) = self.pack.statuses().get(status.0 as usize).cloned() else {
            return;
        };
        let Some(e) = self.entities.get_mut(target) else {
            return;
        };
        if let Some(s) = e.statuses.iter_mut().find(|s| s.id == status) {
            s.remaining = s.remaining.max(ticks);
            s.owner_team = owner_team;
            s.credited = credited;
            return;
        }
        e.statuses.push(ActiveStatus {
            id: status,
            remaining: ticks,
            age: 0,
            owner_team,
            credited,
        });
        if def.max_speed_mul < 1.0 {
            let _ = e.stats.add(Modifier {
                stat: StatId::MaxSpeed,
                op: ModOp::Mul,
                value: def.max_speed_mul,
                source: STATUS_MODIFIER_SOURCE + status.0 as u32,
            });
        }
        self.events.push(Event::StatusChanged {
            actor: target,
            status,
            on: true,
        });
    }

    /// Per-tick phenomena and status update: field motion, lifetime, periodic effects on
    /// actors inside fields (slot order), status ticking and expiry.
    pub(crate) fn update_fields(&mut self) {
        // Attached fields whose action ended between steps (death, despawn) end before
        // they act again; the end-of-step sync handles the rest (PR #18 P1.3).
        self.sync_attached();
        let pack = Arc::clone(&self.pack);
        // Motion and lifetime.
        let mut expired = Vec::new();
        let mut emissions: Vec<Emission> = Vec::new();
        let mut swirls = Vec::new(); // (centre, angle, shape, swirl, team)
        let mut turners = Vec::new(); // (centre, angle, shape, team, credited)
        let ids: Vec<FieldId> = self.fields.iter().map(|(id, _)| id).collect();
        let (w, h) = (self.cfg.width, self.cfg.height);
        // Walls (solid fields never move): projectiles stop at them (M61-D11).
        let solids: Vec<(Vec2, f32, crate::phenomena::Shape)> = self
            .fields
            .iter()
            .filter_map(|(_, f)| {
                let d = pack.phenomenon_def(f.def)?;
                d.solid.then_some((f.pos, f.angle, d.shape))
            })
            .collect();
        // Settling fields also stop in front of map walls (EH01).
        let map_walls = self.map_colliders();
        // An island map's rim ends a projectile like the rectangle's edge does (graybox maps
        // have no outline, so nothing changes there).
        let island = self
            .map
            .map(|mi| &pack.maps()[mi])
            .filter(|m| !m.boundary.is_empty());
        let mut settling: Vec<FieldId> = Vec::new();
        // M6.5d holds: (centre, radius now, ticks left, team)
        let mut holds: Vec<(Vec2, f32, u32, Option<TeamId>)> = Vec::new();
        // Attraction wells: (centre, angle, shape, pull, team, own id)
        let mut wells: Vec<(
            Vec2,
            f32,
            crate::phenomena::Shape,
            f32,
            Option<TeamId>,
            FieldId,
        )> = Vec::new();
        // (position, angle, shape, push direction, push, team)
        let mut flows: Vec<(
            Vec2,
            f32,
            crate::phenomena::Shape,
            Vec2,
            f32,
            Option<TeamId>,
        )> = Vec::new();
        // Flows that also carry movable fields: (position, angle, shape, direction, speed, own id)
        let mut field_flows: Vec<(Vec2, f32, crate::phenomena::Shape, Vec2, f32, FieldId)> =
            Vec::new();
        for &id in &ids {
            let f = self.fields.get_mut(id).expect("live");
            let def = pack.phenomenon_def(f.def).expect("pack phenomenon");
            f.prev_pos = f.pos;
            if let Some(d) = f.draw {
                // Water Draw: travel toward the destination, then settle there.
                let to = d.dest - f.pos;
                let step = d.speed * crate::clock::DT;
                if to.length() <= step {
                    f.vel = Vec2::ZERO;
                    f.pos = d.dest;
                    f.draw = None;
                    f.push = 0.0;
                } else {
                    f.vel = to.normalize_or(Vec2::ZERO) * d.speed;
                }
            } else if f.vel.length_squared() > 0.0 {
                // Free momentum (Air Carry, projectiles): decays by drag, then stops.
                f.vel = f.vel * (1.0 - f.drag * crate::clock::DT).max(0.0);
                if f.vel.length_squared() < 100.0 {
                    f.vel = Vec2::ZERO;
                    f.push = 0.0;
                }
            }
            if f.push > 0.0 && f.vel.length_squared() > 0.0 {
                flows.push((
                    f.pos,
                    f.angle,
                    def.shape,
                    f.vel.normalize_or(Vec2::ZERO),
                    f.push,
                    f.owner_team,
                ));
            }
            if def.flow_fields {
                field_flows.push((
                    f.pos,
                    f.angle,
                    def.shape,
                    Vec2::from_angle(f.angle),
                    def.flow,
                    id,
                ));
            }
            if def.flow > 0.0 {
                flows.push((
                    f.pos,
                    f.angle,
                    def.shape,
                    Vec2::from_angle(f.angle),
                    def.flow,
                    f.owner_team,
                ));
            }
            let to = f.pos + f.vel * crate::clock::DT;
            if def.settle.is_some() {
                // Stops at its last clear position: in front of a wall, at the arena edge,
                // or at rest; then it is replaced where it stands.
                // The arena edge is a wall too: the replacement must fit wholly inside,
                // or bodies between it and the edge have nowhere to go.
                let blocked = !shape_in_arena(def.shape, to, f.angle, w, h)
                    || solids
                        .iter()
                        .any(|(c, a, s)| def.shape.overlaps(to, f.angle, s, *c, *a))
                    || shape_hits_colliders(def.shape, to, f.angle, &map_walls);
                if !blocked {
                    f.pos = to;
                }
                if blocked || f.vel == Vec2::ZERO {
                    f.vel = Vec2::ZERO;
                    settling.push(id);
                }
            } else {
                f.pos = Vec2::new(to.x.clamp(0.0, w), to.y.clamp(0.0, h));
            }
            // A travelling source that reaches the arena edge is over: it stops emitting
            // and lives one more tick, so this tick's hits still land.
            let walled = def.source && def.projectile.is_some() && f.pos != to;
            if walled {
                f.remaining = f.remaining.min(2);
                f.stopped = true;
            }
            // A projectile that reaches a wall stops there; like the arena edge, it lives
            // one more tick so this tick's hits still land.
            if def.projectile.is_some()
                && (island.is_some_and(|m| !m.playable(f.pos))
                    || solids
                        .iter()
                        .any(|(c, a, s)| def.shape.overlaps(f.pos, f.angle, s, *c, *a)))
            {
                f.vel = Vec2::ZERO;
                f.remaining = f.remaining.min(2);
                f.stopped = true;
            }
            f.age += 1;
            for rule in def.emit.iter().filter(|_| !walled) {
                if f.age < rule.start || !(f.age - rule.start).is_multiple_of(rule.every) {
                    continue;
                }
                let k = ((f.age - rule.start) / rule.every) as usize;
                let (sin, cos) = f.angle.sin_cos();
                for i in 0..rule.count as usize {
                    let p = rule.at[(k * rule.count as usize + i) % rule.at.len()];
                    let pos = f.pos + Vec2::new(p.x * cos - p.y * sin, p.x * sin + p.y * cos);
                    if pos.x <= 0.0 || pos.x >= w || pos.y <= 0.0 || pos.y >= h {
                        continue; // never pile children onto the arena edge
                    }
                    let origin = Origin {
                        owner: f.owner,
                        owner_team: f.owner_team,
                        credited: f.credited,
                        lineage: f.lineage,
                    };
                    emissions.push(Emission {
                        spawn: rule.spawn,
                        burst: rule.burst,
                        field: id,
                        pos,
                        angle: f.angle + rule.turn,
                        origin,
                        meter: def.meter,
                    });
                }
            }
            if !def.permanent {
                f.remaining = f.remaining.saturating_sub(1);
                if f.remaining == 0 {
                    if def.settle.is_some() {
                        if !settling.contains(&id) {
                            settling.push(id);
                        }
                    } else {
                        expired.push(id);
                    }
                }
            }
            if def.turns_projectiles {
                turners.push((f.pos, f.angle, def.shape, f.owner_team, f.credited));
            }
            if def.swirl > 0.0 {
                swirls.push((f.pos, f.angle, def.shape, def.swirl, f.owner_team));
            }
            if def.pull > 0.0 {
                wells.push((f.pos, f.angle, def.shape, def.pull, f.owner_team, id));
            }
            if let Some(h) = def.hold.filter(|h| f.age < h.until) {
                let grown = (f.age as f32 / h.spread as f32).min(1.0).powf(h.power);
                holds.push((f.pos, h.radius * grown, h.until - f.age, f.owner_team));
            }
        }
        for id in expired {
            let stopped = self.fields.get(id).is_some_and(|f| f.stopped);
            self.end_field_as(
                id,
                if stopped {
                    FieldEnd::Blocked
                } else {
                    FieldEnd::Expired
                },
            );
        }
        // Emitter output, after expiry (freed slots are usable): child, then burst.
        for e in emissions {
            if let Some(child) = e.spawn {
                self.spawn_field_oriented(child, e.pos, e.angle, e.origin);
            }
            if let Some(b) = e.burst {
                let skip = match (b.once, self.fields.get(e.field)) {
                    (true, Some(f)) => f.hit.clone(),
                    _ => Vec::new(),
                };
                let reached = self.radial_effect_except(
                    e.pos, b.radius, b.damage, b.impulse, None, e.origin, e.meter, &skip,
                );
                if let Some(f) = self.fields.get_mut(e.field).filter(|_| b.once) {
                    f.hit.extend(reached);
                }
            }
        }
        // Turning: a hostile projectile inside a turner changes sides and leaves along
        // the tangent. Afterwards it is on that team, so it is turned only once. Sources
        // are never turned; hit history is kept.
        for (c, angle, shape, team, credited) in turners {
            for &id in &ids {
                let Some(f) = self.fields.get_mut(id) else {
                    continue;
                };
                let def = pack.phenomenon_def(f.def).expect("pack phenomenon");
                if def.projectile.is_none()
                    || def.source
                    || settling.contains(&id) // stopped: keeps its caster's side
                    || f.owner_team == team
                    || !shape.touches(c, angle, f.pos, 0.0)
                {
                    continue;
                }
                let speed = f.vel.length().min(def.shape.max_untunnelled_speed());
                // At the exact centre there is no tangent: turn the velocity instead.
                let out = tangent(f.pos - c);
                let out = if out == Vec2::ZERO {
                    tangent(f.vel)
                } else {
                    out
                };
                f.owner_team = team;
                f.credited = credited;
                if f.contributors.len() < MAX_CONTRIBUTORS && !f.contributors.contains(&credited) {
                    f.contributors.push(credited);
                }
                f.draw = None;
                f.vel = out * speed;
            }
        }
        // Projectiles: hit the first non-team actor touched (lowest slot), then consumed.
        // Piercing ones hit every touched actor not hit before (slot order) and travel on.
        self.ensure_grid();
        // (field, target, projectile, direction, origin, charges meter)
        let mut proj_hits: Vec<(
            FieldId,
            EntityId,
            crate::phenomena::Projectile,
            Vec2,
            Origin,
            bool,
        )> = Vec::new();
        let mut touched: Vec<u32> = Vec::new();
        for (fid, f) in self.fields.iter() {
            let def = pack.phenomenon_def(f.def).expect("pack phenomenon");
            let Some(pr) = def.projectile else {
                continue;
            };
            let ents = &self.entities;
            touched.clear();
            self.grid
                .query(f.pos, def.shape.reach() + self.max_radius, |i| {
                    if let (Some(e), Some(id)) = (ents.by_index(i), ents.id_at(i)) {
                        if f.owner_team != Some(e.team)
                            && !f.hit.contains(&id)
                            && def.shape.touches(f.pos, f.angle, e.pos, e.radius())
                        {
                            touched.push(i);
                        }
                    }
                });
            touched.sort_unstable();
            let room = if pr.pierce {
                (pr.max_hits as usize).saturating_sub(f.hit.len())
            } else {
                1
            };
            let origin = Origin {
                owner: f.owner,
                owner_team: f.owner_team,
                credited: f.credited,
                lineage: f.lineage,
            };
            let fwd = f.vel.normalize_or(Vec2::from_angle(f.angle));
            let axis = Vec2::from_angle(f.angle);
            let half = match def.shape {
                crate::phenomena::Shape::Line { length, .. } => length * 0.5,
                crate::phenomena::Shape::Circle { radius } => radius,
            };
            for &i in touched.iter().take(room) {
                let target = self.entities.id_at(i).expect("live");
                let mut dir = fwd;
                if pr.impulse_spread_deg > 0.0 {
                    // Outward from the centre line, by the target's share of the half-length.
                    let pos = self.entities.by_index(i).expect("live").pos;
                    let frac = ((pos - f.pos).dot(axis) / half.max(1e-3)).clamp(-1.0, 1.0);
                    let side = if axis.dot(Vec2::new(-fwd.y, fwd.x)) >= 0.0 {
                        1.0
                    } else {
                        -1.0
                    };
                    let a = pr.impulse_spread_deg.to_radians() * frac * side;
                    dir = Vec2::from_angle(fwd.y.atan2(fwd.x) + a);
                }
                proj_hits.push((fid, target, pr, dir, origin, def.meter));
            }
        }
        for (fid, target, pr, dir, o, meter) in proj_hits {
            if let Some(e) = self.entities.get_mut(target) {
                if e.motion != crate::entity::Motion::Static && pr.impulse > 0.0 {
                    e.vel += dir * (pr.impulse / e.stats.get(StatId::Mass));
                }
            }
            self.deal_damage(Hit {
                target,
                amount: pr.damage,
                owner: o.owner,
                owner_team: o.owner_team,
                credited: o.credited,
                meter,
            });
            let spent = match self.fields.get_mut(fid) {
                Some(f) if pr.pierce => {
                    f.hit.push(target);
                    f.hit.len() >= pr.max_hits as usize
                }
                _ => true,
            };
            if spent {
                if self.fields.get(fid).is_some_and(|f| {
                    pack.phenomenon_def(f.def)
                        .is_some_and(|d| d.settle.is_some())
                }) {
                    if !settling.contains(&fid) {
                        settling.push(fid);
                    }
                } else {
                    self.end_field_as(fid, FieldEnd::Hit);
                }
            }
        }
        // Settling after every projectile hit of this tick: a stopping field's final
        // impact lands before its wall rises (hit history and credit unchanged).
        for id in settling {
            self.settle_field(id);
        }
        // Attraction: bodies inside a well move toward its centre at least at pull / mass;
        // movable fields (those with on_carry) drift toward it at `pull` (no new reaction
        // rules: whatever they meet there reacts through the usual properties).
        for &(c, angle, shape, pull, team, own) in &wells {
            for e in self.entities.iter_mut() {
                if e.motion == crate::entity::Motion::Static
                    || Some(e.team) == team
                    || !shape.touches(c, angle, e.pos, e.radius())
                {
                    continue;
                }
                let dir = (c - e.pos).normalize_or(Vec2::ZERO);
                let target = pull / e.stats.get(StatId::Mass);
                let along = e.vel.dot(dir);
                if along < target {
                    e.vel += dir * (target - along);
                }
            }
            let movable: Vec<FieldId> = self
                .fields
                .iter()
                .filter(|(id, f)| {
                    *id != own
                        && f.draw.is_none()
                        && pack
                            .phenomenon_def(f.def)
                            .is_some_and(|d| d.on_carry.is_some())
                        && shape.touches(c, angle, f.pos, 0.0)
                })
                .map(|(id, _)| id)
                .collect();
            for id in movable {
                let safe = pack
                    .phenomenon_def(self.fields.get(id).map_or(PhenomenonId(0), |f| f.def))
                    .filter(|d| d.projectile.is_some())
                    .map_or(f32::INFINITY, |d| d.shape.max_untunnelled_speed());
                if let Some(f) = self.fields.get_mut(id) {
                    let to = c - f.pos;
                    // Projectiles are drawn in no faster than their tunnelling limit.
                    let step = pull.min(safe) * crate::clock::DT;
                    f.pos = if to.length() <= step {
                        c
                    } else {
                        f.pos + to.normalize_or(Vec2::ZERO) * step
                    };
                }
            }
        }
        // Holds: enemies inside are frozen (hitstop) until the hold's end; late arrivals too.
        let now = self.tick;
        for &(c, radius, left, team) in &holds {
            for e in self.entities.iter_mut() {
                if e.motion == crate::entity::Motion::Static
                    || Some(e.team) == team
                    || (e.pos - c).length() > radius
                {
                    continue;
                }
                e.hitstop = e.hitstop.max(left);
                e.held_until = e.held_until.max(now + left as u64);
            }
        }
        // Flows: bodies inside a moving Draw/Carry field, or a crosswind, are carried along
        // at least at `push / mass` (heavier bodies resist).
        for (pos, angle, shape, dir, push, team) in flows {
            for e in self.entities.iter_mut() {
                if e.motion == crate::entity::Motion::Static
                    || Some(e.team) == team
                    || !shape.touches(pos, angle, e.pos, e.radius())
                {
                    continue;
                }
                let target = push / e.stats.get(StatId::Mass);
                let along = e.vel.dot(dir);
                if along < target {
                    e.vel += dir * (target - along);
                }
            }
        }

        // Field flows (M6.1b): movable fields inside drift along the flow. Projectiles,
        // sources and fields being drawn are left alone.
        for (pos, angle, shape, dir, speed, own) in field_flows {
            let movable: Vec<FieldId> = self
                .fields
                .iter()
                .filter(|(id, f)| {
                    *id != own
                        && f.draw.is_none()
                        && pack.phenomenon_def(f.def).is_some_and(|d| {
                            d.on_carry.is_some() && d.projectile.is_none() && !d.source
                        })
                        && shape.touches(pos, angle, f.pos, 0.0)
                })
                .map(|(id, _)| id)
                .collect();
            for id in movable {
                if let Some(f) = self.fields.get_mut(id) {
                    let to = f.pos + dir * (speed * crate::clock::DT);
                    f.pos = Vec2::new(to.x.clamp(0.0, w), to.y.clamp(0.0, h));
                }
            }
        }

        // Swirl: bodies inside circle the centre at least at `swirl / mass` (fields are
        // never swirled, so nothing orbits forever).
        for (c, angle, shape, swirl, team) in swirls {
            for e in self.entities.iter_mut() {
                if e.motion == crate::entity::Motion::Static
                    || Some(e.team) == team
                    || !shape.touches(c, angle, e.pos, e.radius())
                {
                    continue;
                }
                let tangent = tangent(e.pos - c);
                let target = swirl / e.stats.get(StatId::Mass);
                let along = e.vel.dot(tangent);
                if along < target {
                    e.vel += tangent * (target - along);
                }
            }
        }

        // Periodic effects on actors inside each field.
        struct Effect {
            meter: bool,
            target: EntityId,
            damage: i32,
            status: Option<(crate::phenomena::StatusId, u32)>,
            owner: EntityId,
            owner_team: Option<TeamId>,
            credited: EntityId,
        }
        let mut effects: Vec<Effect> = Vec::new();
        self.ensure_grid();
        let max_r = self.max_radius;
        let mut near: Vec<u32> = Vec::new();
        for (_, f) in self.fields.iter() {
            let d = pack.phenomenon_def(f.def).expect("pack phenomenon");
            let Some(t) = d.tick.filter(|t| f.age % t.every == 0) else {
                continue;
            };
            near.clear();
            let reach = d.shape.reach();
            let ents = &self.entities;
            self.grid.query(f.pos, reach + max_r, |i| {
                if let Some(e) = ents.by_index(i) {
                    if d.shape.touches(f.pos, f.angle, e.pos, e.radius())
                        && f.owner_team != Some(e.team)
                    {
                        near.push(i);
                    }
                }
            });
            near.sort_unstable();
            for &i in &near {
                let target = self.entities.id_at(i).expect("live");
                effects.push(Effect {
                    meter: d.meter,
                    target,
                    damage: t.damage,
                    status: t.status.map(|s| (s, t.status_ticks)),
                    owner: f.owner,
                    owner_team: f.owner_team,
                    credited: f.credited,
                });
            }
        }
        for fx in effects {
            if let Some((s, ticks)) = fx.status {
                self.apply_status(fx.target, s, ticks, fx.owner_team, fx.credited);
            }
            if fx.damage > 0 {
                self.deal_damage(Hit {
                    target: fx.target,
                    amount: fx.damage,
                    owner: fx.owner,
                    owner_team: fx.owner_team,
                    credited: fx.credited,
                    meter: fx.meter,
                });
            }
        }

        // Statuses: periodic damage, then expiry (slot order).
        let mut status_hits: Vec<Hit> = Vec::new();
        let mut ended: Vec<(EntityId, StatusId)> = Vec::new();
        for idx in 0..self.entities.capacity() as u32 {
            let Some(id) = self.entities.id_at(idx) else {
                continue;
            };
            let e = self.entities.by_index_mut(idx).expect("live");
            for s in e.statuses.iter_mut() {
                s.age += 1;
                s.remaining = s.remaining.saturating_sub(1);
                let def = &pack.statuses()[s.id.0 as usize];
                if def.damage > 0 && s.age % def.every == 0 {
                    status_hits.push(Hit {
                        target: id,
                        amount: def.damage,
                        owner: EntityId::NONE,
                        owner_team: s.owner_team,
                        credited: s.credited,
                        meter: true,
                    });
                }
                if s.remaining == 0 {
                    ended.push((id, s.id));
                }
            }
            e.statuses.retain(|s| s.remaining > 0);
        }
        for (id, s) in ended {
            if let Some(e) = self.entities.get_mut(id) {
                e.stats.remove_source(STATUS_MODIFIER_SOURCE + s.0 as u32);
                e.health = e.health.min(e.max_health());
            }
            self.events.push(Event::StatusChanged {
                actor: id,
                status: s,
                on: false,
            });
        }
        for hit in status_hits {
            self.deal_damage(hit);
        }
    }
}

/// Whether `shape` at (`pos`, `angle`) overlaps any collider (exact capsule test).
fn shape_hits_colliders(
    shape: crate::phenomena::Shape,
    pos: Vec2,
    angle: f32,
    colliders: &[crate::map::Collider],
) -> bool {
    let (a, b, t) = shape.core(pos, angle);
    colliders.iter().any(|c| c.overlaps_capsule(a, b, t))
}

/// Whether `shape` at (`pos`, `angle`) lies wholly inside a `w` × `h` arena.
fn shape_in_arena(shape: crate::phenomena::Shape, pos: Vec2, angle: f32, w: f32, h: f32) -> bool {
    let (a, b, t) = shape.core(pos, angle);
    [a, b]
        .iter()
        .all(|p| (t..=w - t).contains(&p.x) && (t..=h - t).contains(&p.y))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::map::Collider;
    use crate::phenomena::Shape;

    #[test]
    fn shape_hits_colliders_catches_a_grazing_corner() {
        // Core (-130,0)..(130,0), radius 40. A box corner 39.5 px from the core, midway
        // between where a sampled check would place circles (every 20 px from -130).
        let line = Shape::Line {
            length: 260.0,
            width: 80.0,
        };
        let corner = Collider::Aabb {
            min: [-120.5, 39.5],
            max: [-119.5, 60.0],
        };
        assert!(shape_hits_colliders(line, Vec2::ZERO, 0.0, &[corner]));
        let clear = Collider::Aabb {
            min: [-120.5, 40.5],
            max: [-119.5, 60.0],
        };
        assert!(!shape_hits_colliders(line, Vec2::ZERO, 0.0, &[clear]));
    }
}
