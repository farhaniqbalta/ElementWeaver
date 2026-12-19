//! Authoritative world state and the fixed-step update.
//! Controller-agnostic: no actor is special; touch input and AI both arrive as commands.

use crate::action::{ActionId, ActionInstance, AimMode, Buffered, Combo, Phase, SlotId};
use crate::clock::DT;
use crate::command::{Command, CommandKind, CommandQueue};
use crate::entity::{Entities, Entity, EntityId, Motion};
use crate::loadout::Loadout;
use crate::map::Collider;
use crate::pack::{Archetype, ArchetypeId, ElementId, Pack, TeamId};
use crate::rng::Rng;
use crate::spatial::Grid;
use crate::stats::{ModOp, StatId};
use crate::vec2::Vec2;
use std::sync::Arc;

/// Circle-separation relaxation passes per tick.
pub const COLLISION_PASSES: u32 = 2;

#[derive(Clone, Copy, Debug)]
pub struct WorldConfig {
    pub width: f32,
    pub height: f32,
    pub seed: u32,
    /// Spatial grid cell size; roughly the typical interaction radius.
    pub cell_size: f32,
    /// Manipulate source selection model (M5 comparison): 0 = S1 ray then point,
    /// 1 = S2 point then point. A world setting, part of the state hash.
    pub manipulate_select: u8,
    /// Holding a slot with a hold upgrade (M6 comparison): 0 = upgrade to heavy,
    /// 1 = repeat the combo. A world setting, part of the state hash.
    pub strike_hold: u8,
}

impl Default for WorldConfig {
    fn default() -> Self {
        Self {
            width: 1366.0,
            height: 1024.0,
            seed: 1,
            cell_size: 32.0,
            manipulate_select: 0,
            strike_hold: 0,
        }
    }
}

/// Diagnostics for benchmarks and telemetry; never affects simulation.
#[derive(Clone, Copy, Debug, Default)]
pub struct Diagnostics {
    pub nav_rebuilds: u64,
    pub nav_rebuild_us_last: f32,
    pub nav_rebuild_us_max: f32,
    pub nav_rebuild_us_total: f64,
    /// Swap commands that changed an actor's active element (refused or no-op ones don't).
    pub swaps: u64,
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
    /// `element` is the element bound at wind-up start (None = unarmed/no loadout).
    ActionStarted {
        actor: EntityId,
        action: ActionId,
        slot: SlotId,
        element: Option<ElementId>,
        /// This instance's identity (`ActionInstance::serial`).
        serial: u32,
    },
    /// A phenomenon (field) appeared (M5).
    /// `action`: the action instance (`ActionInstance::serial`) whose outputs or Manipulate
    /// spawned it directly, if any; `parent`: the field it replaced when settling.
    FieldSpawned {
        field: crate::field::FieldId,
        def: crate::phenomena::PhenomenonId,
        action: Option<u32>,
        parent: Option<crate::field::FieldId>,
    },
    /// A field ended: expired, or consumed by a reaction or manipulation.
    /// `reason` says why (`consumed` is the coarse v5 flag); `pos` is where it was.
    FieldEnded {
        field: crate::field::FieldId,
        def: crate::phenomena::PhenomenonId,
        consumed: bool,
        reason: crate::field::FieldEnd,
        pos: Vec2,
    },
    /// A reaction rule fired between two fields; `pos` is the contact midpoint.
    Reaction {
        rule: u16,
        a: crate::field::FieldId,
        b: crate::field::FieldId,
        pos: Vec2,
    },
    /// A Manipulate executed: `source` is the selected field (None = standalone effect);
    /// `pos` is the source position (or the destination for a standalone effect).
    Manipulate {
        actor: EntityId,
        verb: u8,
        source: Option<crate::field::FieldId>,
        pos: Vec2,
    },
    /// A special enemy died and left an element orb (M6).
    OfferDropped {
        serial: u32,
        element: ElementId,
        pos: Vec2,
    },
    /// An orb left the world. `actor` and `replaced` are set only when it was taken.
    OfferEnded {
        serial: u32,
        element: ElementId,
        reason: crate::offer::OfferEnd,
        actor: EntityId,
        replaced: Option<ElementId>,
    },
    /// A status started or ended on an actor.
    StatusChanged {
        actor: EntityId,
        status: crate::phenomena::StatusId,
        on: bool,
    },
    /// `interrupted`: cancelled into another action (or a hold upgrade) before finishing.
    ActionEnded {
        actor: EntityId,
        action: ActionId,
        interrupted: bool,
        serial: u32,
    },
}

/// An action start decided in phase A of the action update.
struct StartRequest {
    idx: u32,
    actor: EntityId,
    slot: SlotId,
    /// The action to start (an element variant of `base`, or `base` itself).
    action: ActionId,
    base: ActionId,
    raw_aim: Vec2,
    continuity: Option<EntityId>,
}

/// Result of aim resolution: unit direction, point-mode distance, and the entity it
/// resolved onto (if any).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ResolvedAim {
    pub aim: Vec2,
    pub reach: f32,
    pub target: Option<EntityId>,
}

#[derive(Clone, Copy)]
struct Nearest {
    id: EntityId,
    dir: Vec2,
    dist: f32,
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
    /// Whether the damage charges `credited`'s Ultimate meter (R51-C02).
    pub meter: bool,
}

pub struct World {
    pub(crate) cfg: WorldConfig,
    pub(crate) pack: Arc<Pack>,
    pub(crate) tick: u64,
    pub(crate) entities: Entities,
    pub(crate) grid: Grid,
    pub(crate) grid_dirty: bool,
    pub(crate) max_radius: f32,
    pub(crate) commands: CommandQueue,
    pub(crate) cmd_buf: Vec<Command>,
    pub(crate) corrections: Vec<Vec2>,
    pub(crate) events: Vec<Event>,
    pub(crate) rng: Rng,
    /// Map the world was built from (index into the pack's maps), if any.
    pub(crate) map: Option<usize>,
    /// Per map collider: currently blocking. Runtime changes trigger nav rebuilds.
    pub(crate) obstacles: Vec<bool>,
    /// Reused by `query_radius` (no per-call allocation).
    pub(crate) query_scratch: Vec<u32>,
    /// Active pressure profile (index into the pack); None = unbounded.
    pub(crate) pressure: Option<usize>,
    pub(crate) encounter: Option<crate::spawner::EncounterState>,
    /// Per target: tick of the last admitted attack start (attack gap). Slot order.
    pub(crate) last_admit: Vec<(EntityId, u64)>,
    /// Derived navigation caches: one flow field per (attacking team, nav class).
    pub(crate) nav: Vec<(TeamId, u8, crate::nav::FlowField)>,
    /// Bumped whenever obstacles change (nav cache key; obstacles themselves are hashed).
    pub(crate) obstacle_epoch: u64,
    /// Live solid fields at the last check (derived from fields, not hashed).
    pub(crate) solid_signature: u64,
    pub(crate) ai_cmds: Vec<Command>,
    /// Timing and counters for benchmarks. Not gameplay state, not hashed.
    pub diagnostics: Diagnostics,
    /// Phenomena (fields), M5.
    pub(crate) fields: crate::field::Fields,
    /// Field spawns refused at the store limit (`field_cap`) (hashed).
    pub(crate) refused_fields: u64,
    pub(crate) reactions: crate::reaction::ReactionState,
    /// Environment sources already spawned in this world (hashed).
    pub(crate) sources_spawned: bool,
    /// Element orbs in serial order, and the next serial (M6, hashed).
    pub(crate) offers: Vec<crate::offer::Offer>,
    pub(crate) next_offer: u32,
    /// Next `ActionInstance::serial`. Presentation identity: not gameplay state, not hashed.
    pub(crate) next_action_serial: u32,
    /// While an action's outputs or Manipulate spawn fields: its serial, for `FieldSpawned`.
    /// Presentation provenance only: never read by a rule, not hashed.
    pub(crate) spawning_action: Option<u32>,
    /// While a settling field spawns its replacement: the settling field, for `FieldSpawned`.
    pub(crate) spawning_parent: Option<crate::field::FieldId>,
}

impl World {
    /// World sized and shaped by a pack map. None if the pack has no such map.
    pub fn from_map(pack: Arc<Pack>, map: &str, seed: u32) -> Option<Self> {
        let mi = pack.map(map)?;
        let m = &pack.maps()[mi];
        let cfg = WorldConfig {
            width: m.width,
            height: m.height,
            seed,
            ..Default::default()
        };
        let n = m.colliders.len();
        let mut w = World::new(cfg, pack);
        w.map = Some(mi);
        w.obstacles = vec![true; n];
        Some(w)
    }

    pub fn new(cfg: WorldConfig, pack: Arc<Pack>) -> Self {
        let pack_has_no_pressure = pack.pressures().is_empty();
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
            map: None,
            obstacles: Vec::new(),
            query_scratch: Vec::new(),
            pressure: (!pack_has_no_pressure).then_some(0),
            encounter: None,
            last_admit: Vec::new(),
            nav: Vec::new(),
            obstacle_epoch: 0,
            solid_signature: 0,
            ai_cmds: Vec::new(),
            diagnostics: Diagnostics::default(),
            fields: crate::field::Fields::default(),
            refused_fields: 0,
            reactions: crate::reaction::ReactionState::default(),
            sources_spawned: false,
            offers: Vec::new(),
            next_offer: 0,
            next_action_serial: 0,
            spawning_action: None,
            spawning_parent: None,
        }
    }

    /// Set the Manipulate selection model (0 = S1, 1 = S2) on a fresh world, before its
    /// first tick. It is part of the configuration and the state hash.
    pub fn with_manipulate_select(mut self, mode: u8) -> Self {
        debug_assert_eq!(self.tick, 0, "configuration is fixed once the world runs");
        self.cfg.manipulate_select = mode.min(1);
        self
    }

    /// Set the hold mode (0 = heavy, 1 = repeat) on a fresh world, before its first
    /// tick. It is part of the configuration and the state hash.
    pub fn with_strike_hold(mut self, mode: u8) -> Self {
        debug_assert_eq!(self.tick, 0, "configuration is fixed once the world runs");
        self.cfg.strike_hold = mode.min(1);
        self
    }

    /// Replace an actor's carried elements on a fresh world (setup only, before the
    /// first tick; e.g. a sandbox pair choice). Capacity still applies; the first is
    /// active. During play the loadout changes only by swap commands and orb claims.
    pub fn set_loadout(&mut self, actor: EntityId, elements: &[ElementId]) {
        debug_assert_eq!(self.tick, 0, "loadout setup happens before the world runs");
        if let Some(l) = self
            .entities
            .get_mut(actor)
            .and_then(|e| e.loadout.as_mut())
        {
            let mut fresh = crate::loadout::Loadout::new(l.capacity());
            for &el in elements {
                if (el.0 as usize) < self.pack.elements().len() {
                    fresh.grant(el);
                }
            }
            *l = fresh;
        }
    }

    /// Bind `action` to `actor`'s spell slot (control, manipulate or ultimate; M6.5a).
    /// Other slots and unknown actions are ignored; false then. Play goes through
    /// `CommandKind::EquipSpell`; tests may call this directly at setup.
    pub fn equip(&mut self, actor: EntityId, slot: SlotId, action: ActionId) -> bool {
        let spell_slot = ["control", "manipulate", "ultimate"]
            .iter()
            .any(|n| self.pack.slot(n) == Some(slot));
        let known = (action.0 as usize) < self.pack.actions().len();
        let Some(st) = self
            .entities
            .get_mut(actor)
            .and_then(|e| e.actions.as_mut())
            .filter(|_| spell_slot && known)
        else {
            return false;
        };
        st.slots[slot.0 as usize] = Some(action);
        if st.combo.is_some_and(|cb| cb.slot == slot) {
            st.combo = None;
        }
        true
    }

    /// The action a press on `slot` starts for the active element: the slot's base action,
    /// or its element variant (combo links aside). UI previews and cooldowns read this.
    pub fn slot_variant(&self, actor: EntityId, slot: SlotId) -> Option<ActionId> {
        let e = self.entities.get(actor)?;
        let base = e
            .actions
            .as_ref()?
            .slots
            .get(slot.0 as usize)
            .copied()
            .flatten()?;
        let element = e.loadout.as_ref().and_then(|l| l.active());
        Some(self.pack.action_def(base)?.variant_for(base, element))
    }

    /// Whether holding `slot` can repeat it: its base action has a hold upgrade, or it is
    /// the ranged slot of a simple rule.
    fn slot_can_repeat(&self, actor: EntityId, slot: SlotId) -> bool {
        self.entities
            .get(actor)
            .and_then(|e| Some((self.pack.archetype_def(e.archetype)?, e.actions.as_ref()?)))
            .is_some_and(|(a, st)| {
                has_hold(&self.pack, &st.slots, slot)
                    || a.simple.is_some_and(|r| slot == r.slot || slot == r.far)
            })
    }

    /// Ticks until `slot_variant` is off cooldown (0 = ready or no such slot).
    pub fn slot_cooldown(&self, actor: EntityId, slot: SlotId) -> u64 {
        let action = self.slot_variant(actor, slot);
        let st = self.entities.get(actor).and_then(|e| e.actions.as_ref());
        match (action, st) {
            (Some(a), Some(st)) => st.ready_at(a).saturating_sub(self.tick),
            _ => 0,
        }
    }

    /// The map this world was built from.
    pub fn map(&self) -> Option<&crate::map::Map> {
        self.map.map(|i| &self.pack.maps()[i])
    }

    /// Per collider of the map: whether it currently blocks.
    pub fn obstacles(&self) -> &[bool] {
        &self.obstacles
    }

    /// Enabled map colliders only (no solid phenomena).
    pub(crate) fn map_colliders(&self) -> Vec<Collider> {
        let cs = self.map().map_or(&[][..], |m| &m.colliders[..]);
        cs.iter()
            .zip(&self.obstacles)
            .filter(|(_, on)| **on)
            .map(|(c, _)| *c)
            .collect()
    }

    /// Enabled map colliders, then one capsule per live solid field (store order).
    pub(crate) fn active_colliders(&self) -> Vec<Collider> {
        let mut out = self.map_colliders();
        out.extend(self.solid_colliders());
        out
    }

    /// Enabled map colliders split into the authored ones and the boundary capsules: the
    /// per-body loops test the 180 boundary capsules only near the rim.
    pub(crate) fn map_colliders_and_band(&self) -> (Vec<Collider>, Vec<Collider>) {
        let start = self.map().map_or(usize::MAX, |m| m.band_start);
        let (mut rest, mut band) = (Vec::new(), Vec::new());
        if let Some(m) = self.map() {
            for (i, (c, on)) in m.colliders.iter().zip(&self.obstacles).enumerate() {
                if *on {
                    if i >= start {
                        band.push(*c);
                    } else {
                        rest.push(*c);
                    }
                }
            }
        }
        (rest, band)
    }

    /// `active_colliders` without the boundary capsules, and those capsules apart.
    pub(crate) fn colliders_and_band(&self) -> (Vec<Collider>, Vec<Collider>) {
        let (mut rest, band) = self.map_colliders_and_band();
        rest.extend(self.solid_colliders());
        (rest, band)
    }

    /// One capsule per live solid field (store order).
    pub(crate) fn solid_colliders(&self) -> Vec<Collider> {
        let mut out = Vec::new();
        for (_, f) in self.fields.iter() {
            let Some(d) = self.pack.phenomenon_def(f.def).filter(|d| d.solid) else {
                continue;
            };
            let (a, b, radius) = d.shape.core(f.pos, f.angle);
            out.push(Collider::Capsule {
                a: [a.x, a.y],
                b: [b.x, b.y],
                radius,
            });
        }
        out
    }

    /// Solid fields are obstacles: a changed set invalidates the navigation cache.
    fn refresh_solid_obstacles(&mut self) {
        let sig = self
            .fields
            .iter()
            .filter(|(_, f)| self.pack.phenomenon_def(f.def).is_some_and(|d| d.solid))
            .fold(0xcbf2_9ce4_8422_2325u64, |h, (_, f)| {
                (h ^ f.serial).wrapping_mul(0x100_0000_01b3)
            });
        if sig != self.solid_signature {
            self.solid_signature = sig;
            self.obstacle_epoch += 1;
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
        // On an island map nobody starts beyond the rim (or past the band, where nothing would
        // push them back): the nearest playable point stands in.
        let pos = self.map().map_or(pos, |m| m.nearest_playable(pos));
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
        let pack = &self.pack;
        let invulnerable = t
            .actions
            .as_ref()
            .and_then(|a| a.current.as_ref())
            .is_some_and(|c| {
                pack.action_def(c.action)
                    .is_some_and(|d| d.invulnerable_at(c.t))
            });
        if invulnerable {
            return false;
        }
        let amount = hit.amount.min(t.health);
        t.health -= amount;
        let dead = t.health == 0;
        let orb = pack
            .archetype_def(t.archetype)
            .and_then(|a| a.offers_element)
            .filter(|_| dead)
            .map(|element| (element, t.pos));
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
        if let Some((element, pos)) = orb {
            self.drop_offer(element, pos);
        }
        // Ultimate meter: the credited actor gains per point of damage actually dealt.
        let (rate, cap) = (
            self.pack.rules().meter_per_damage,
            self.pack.rules().meter_max,
        );
        if let Some(st) = self
            .entities
            .get_mut(hit.credited)
            .and_then(|e| e.actions.as_mut())
        {
            if hit.meter {
                st.meter = (st.meter + amount as f32 * rate).min(cap);
            }
        }
        true
    }

    /// Live entities whose centre lies within `r` of `p`, in stable slot order.
    pub fn query_radius(&mut self, p: Vec2, r: f32, out: &mut Vec<EntityId>) {
        self.ensure_grid();
        out.clear();
        let ents = &self.entities;
        let hits = &mut self.query_scratch;
        hits.clear();
        self.grid.query(p, r, |i| {
            if ents
                .by_index(i)
                .is_some_and(|e| (e.pos - p).length_squared() <= r * r)
            {
                hits.push(i);
            }
        });
        hits.sort_unstable();
        out.extend(hits.iter().filter_map(|&i| ents.id_at(i)));
    }

    pub fn step(&mut self) {
        let mut cmds = std::mem::take(&mut self.cmd_buf);
        self.commands.drain_due(self.tick, &mut cmds);
        for c in &cmds {
            self.apply(*c);
        }
        self.cmd_buf = cmds;
        // After commands (a claim on an orb's last tick succeeds) and before systems drop
        // new ones. Only a command-applied kill (debug) drops one early enough to age now.
        self.age_offers();

        self.run_spawner();
        self.think();
        // Fields age before actions run, so a field spawned this tick starts next tick.
        self.update_fields();
        self.update_actions();
        self.react();
        self.refresh_solid_obstacles();

        let (w, h) = (self.cfg.width, self.cfg.height);
        let pack = Arc::clone(&self.pack);
        let (colliders, band) = self.colliders_and_band();
        let map = self.map.map(|mi| &pack.maps()[mi]);
        for e in self.entities.iter_mut() {
            e.prev_pos = e.pos;
            if e.hitstop > 0 {
                continue; // frozen: velocity (incl. pending knockback) is kept for after
            }
            // Current action's movement policy (speed scale, lunge) for this tick.
            let (acting, mul, lunge, passing, landing) = match e
                .actions
                .as_ref()
                .and_then(|a| a.current.as_ref())
                .and_then(|c| pack.action_def(c.action).map(|d| (c, d)))
            {
                Some((c, d)) => (
                    true,
                    d.movement.speed_mul,
                    d.lunging_at(c.t).then(|| c.aim * d.lunge_speed_at(c.t)),
                    d.passing_at(c.t),
                    d.movement.pass_through && d.lunging_at(c.t) && !d.lunging_at(c.t + 1),
                ),
                None => (false, 1.0, None, false, false),
            };
            match e.motion {
                Motion::Steered => {
                    let desired = e.move_intent * e.stats.get(StatId::MaxSpeed) * mul;
                    e.vel = e.vel.move_toward(desired, e.stats.get(StatId::Accel) * DT);
                    if let Some(v) = lunge {
                        e.vel = v;
                    }
                }
                Motion::Ballistic => {}
                Motion::Static => e.vel = Vec2::ZERO,
            }
            e.pos += e.vel * DT;
            keep_in_bounds(e, w, h, true);
            if !passing {
                if landing {
                    land_clear(e, &[&colliders[..], &band[..]].concat(), (w, h), map);
                } else {
                    push_out_of(e, &colliders, map, &band, true);
                }
            }
            // While acting, facing stays on the action's aim.
            if !acting && e.vel.length_squared() > 1.0 {
                e.facing = e.vel.y.atan2(e.vel.x);
            }
        }
        // Two relaxation passes: one pass leaves dense crowds visibly interpenetrating
        // (M4 concentrated-crowd case); each pass is order-independent.
        for _ in 0..COLLISION_PASSES {
            self.resolve_collisions();
        }
        if !colliders.is_empty() || !band.is_empty() {
            for e in self.entities.iter_mut() {
                if collision_mode(&pack, e) != Collide::Pass {
                    push_out_of(e, &colliders, map, &band, false);
                    keep_in_bounds(e, w, h, false);
                    slide_out_along_edge(e, &colliders, (w, h));
                } else {
                    keep_in_bounds(e, w, h, false);
                }
            }
        }
        for e in self.entities.iter_mut() {
            if e.hitstop > 0 {
                e.hitstop -= 1;
                continue;
            }
            if let Some(c) = e.actions.as_mut().and_then(|a| a.current.as_mut()) {
                // A held channel stays on its channel tick.
                let def = pack.action_def(c.action).expect("pack action");
                if c.held && def.channel_tick() == Some(c.t) {
                    c.ct += 1;
                    // Re-arm here, once per channel tick: never again after a hitstop pause.
                    if let Some(ch) = def.channel {
                        if ch.rehit_every > 0 && c.ct.is_multiple_of(ch.rehit_every) {
                            c.hit.clear();
                        }
                        if ch.emit_every > 0 && c.ct.is_multiple_of(ch.emit_every) {
                            c.outputs_done = false;
                        }
                    }
                } else {
                    c.t += 1;
                    if c.t == def.windup + def.active && def.outputs.iter().any(|o| o.after_active)
                    {
                        c.outputs_done = false;
                    }
                }
            }
        }
        self.sync_attached();
        self.tick += 1;
    }

    /// Attached fields follow their caster's active action, along its current aim; any
    /// whose action has left its active phase (released, cancelled, finished, or the
    /// caster gone) ends. While attached, a field never expires by lifetime.
    pub(crate) fn sync_attached(&mut self) {
        if !self.fields.iter().any(|(_, f)| f.attached) {
            return;
        }
        let (w, h) = (self.cfg.width, self.cfg.height);
        let mut live: Vec<(crate::field::FieldId, Vec2, f32)> = Vec::new();
        for (_, e) in self.entities.iter() {
            let Some(c) = e.actions.as_ref().and_then(|a| a.current.as_ref()) else {
                continue;
            };
            let active = self
                .pack
                .action_def(c.action)
                .is_some_and(|d| d.phase_at(c.t) == Some(Phase::Active));
            if active {
                for &(id, offset, turn) in &c.attached {
                    let p = e.pos + c.aim * offset;
                    live.push((
                        id,
                        Vec2::new(p.x.clamp(0.0, w), p.y.clamp(0.0, h)),
                        c.aim.y.atan2(c.aim.x) + turn,
                    ));
                }
            }
        }
        let mut ended = Vec::new();
        let ids: Vec<crate::field::FieldId> = self
            .fields
            .iter()
            .filter(|(_, f)| f.attached)
            .map(|(id, _)| id)
            .collect();
        for id in ids {
            let f = self.fields.get_mut(id).expect("live");
            match live.iter().find(|l| l.0 == id) {
                Some(&(_, pos, angle)) => {
                    f.prev_pos = f.pos;
                    f.pos = pos;
                    f.angle = angle;
                    f.remaining = f.remaining.max(2);
                }
                None => ended.push(id),
            }
        }
        for id in ended {
            self.end_field_as(id, crate::field::FieldEnd::Detached);
        }
    }

    /// Action update, in phases so no actor reads another's half-updated state:
    /// A) per actor: finish/expire, hold upgrade, buffered press -> start requests;
    /// B) resolve aims (read-only); C) start actions; D) collect active-hitbox targets
    /// (read-only); E) apply hits. Actors and targets are processed in slot order.
    fn update_actions(&mut self) {
        let tick = self.tick;
        let pack = Arc::clone(&self.pack);
        let mut events = Vec::new();
        let mut starts: Vec<StartRequest> = Vec::new();
        let repeat = self.cfg.strike_hold == 1;

        // Channel ticks (M6.1b): steer toward the held drag or move intent. Rehit and
        // re-emission re-arm where `ct` advances, at the end of the step.
        for e in self.entities.iter_mut() {
            if e.hitstop > 0 {
                continue;
            }
            let intent = e.move_intent;
            let Some(st) = e.actions.as_mut() else {
                continue;
            };
            let Some(cur) = st.current.as_mut() else {
                continue;
            };
            let def = pack.action_def(cur.action).expect("pack action");
            let Some(ch) = def.channel else {
                continue;
            };
            if def.phase_at(cur.t) != Some(Phase::Active) {
                continue;
            }
            let want = match def.aim {
                AimMode::Movement => intent,
                _ => cur.steer,
            };
            if ch.turn_deg > 0.0 && want.length_squared() > 1e-12 {
                cur.aim = turn_toward(cur.aim, want, ch.turn_deg.to_radians());
                e.facing = cur.aim.y.atan2(cur.aim.x);
            }
        }

        // Melee or ranged for each simple press (M6.4e), from start-of-tick positions.
        let mut far_picks: Vec<(u32, bool)> = Vec::new();
        for (id, e) in self.entities.iter() {
            let Some(st) = e.actions.as_ref().filter(|_| e.hitstop == 0) else {
                continue;
            };
            let (slot, raw) = match st.buffer {
                Some(b) => (b.slot, b.aim),
                None => {
                    let arch = pack.archetype_def(e.archetype).expect("pack archetype");
                    match held_repeat(st, &pack, arch, repeat) {
                        Some(press) => press,
                        None => continue,
                    }
                }
            };
            if let Some(far) = self.picks_far(id, slot, raw) {
                far_picks.push((id.index, far));
            }
        }

        // A) own-state transitions only.
        for idx in 0..self.entities.capacity() as u32 {
            let Some(actor) = self.entities.id_at(idx) else {
                continue;
            };
            let e = self.entities.by_index_mut(idx).expect("live slot");
            let archetype = pack.archetype_def(e.archetype).expect("pack archetype");
            let element = e.loadout.as_ref().and_then(|l| l.active());
            let variant = |base: ActionId| {
                pack.action_def(base)
                    .map_or(base, |d| d.variant_for(base, element))
            };
            // Frozen in hitstop: keep everything (including the buffered press) as is.
            if e.hitstop > 0 {
                continue;
            }
            let Some(st) = e.actions.as_mut() else {
                continue;
            };
            if let Some(cur) = &st.current {
                let def = pack.action_def(cur.action).expect("pack action");
                if cur.t >= def.total() && def.charge.is_none() {
                    let cur = st.current.take().expect("checked");
                    // The chain continues from the base action (element-agnostic combos).
                    // Next stage and window both come from the base: a variant (e.g. an
                    // element strike) doesn't carry its own combo window.
                    let base = pack.action_def(cur.base);
                    if let Some(next) = base.and_then(|b| b.combo_next) {
                        st.combo = Some(Combo {
                            slot: cur.slot,
                            next,
                            target: cur.target,
                            until: tick + base.map_or(0, |b| b.combo_window) as u64,
                        });
                    }
                    events.push(Event::ActionEnded {
                        actor,
                        action: cur.action,
                        interrupted: false,
                        serial: cur.serial,
                    });
                }
            }
            if st.combo.is_some_and(|c| tick > c.until) {
                st.combo = None;
            }
            // A charge (M6.5a) casts the level reached once its slot is let go; its
            // cooldown starts now, not at the press.
            if let Some(cur) = &st.current {
                let def = pack.action_def(cur.action).expect("pack action");
                if let Some(ch) = def.charge.as_ref().filter(|_| !cur.held) {
                    let level = ch.level_at(cur.t);
                    let (charge, slot, raw_aim, continuity) =
                        (cur.action, cur.slot, cur.steer, cur.target);
                    if def.cooldown > 0 {
                        st.set_ready_at(charge, tick + def.cooldown as u64);
                    }
                    starts.push(StartRequest {
                        idx,
                        actor,
                        slot,
                        action: level,
                        base: level,
                        raw_aim,
                        continuity,
                    });
                    continue;
                }
            }
            // Hold upgrade: still holding the slot that started the action.
            if let Some(cur) = &st.current {
                // From the base: element variants don't carry their own hold upgrade.
                let def = pack.action_def(cur.base).expect("pack action");
                // A press that went ranged keeps its slot's own upgrade (M6.4e).
                let went_far = archetype
                    .simple
                    .filter(|r| r.slot == cur.slot && st.slots[r.far.0 as usize] == Some(cur.base));
                let hold = match went_far {
                    _ if split_rule(st, archetype).is_some() => None, // its own button
                    Some(r) => st.slots[r.slot.0 as usize]
                        .and_then(|a| pack.action_def(a))
                        .and_then(|d| d.hold),
                    None => def.hold,
                };
                if let Some(h) = hold.filter(|h| !repeat && cur.held && cur.t >= h.ticks) {
                    let action = variant(h.into);
                    if ready(st, &pack, action, tick) {
                        starts.push(StartRequest {
                            idx,
                            actor,
                            slot: cur.slot,
                            action,
                            base: h.into,
                            raw_aim: cur.aim,
                            continuity: cur.target,
                        });
                        continue;
                    }
                }
            }
            // Repeat mode: a held slot presses again as soon as a tap could. One tick of
            // buffer, so it never displaces or outlives a real press.
            if st.buffer.is_none() {
                st.buffer = held_repeat(st, &pack, archetype, repeat).map(|(slot, aim)| Buffered {
                    slot,
                    aim,
                    ticks_left: 1,
                });
            }
            if let Some(b) = st.buffer {
                let far = far_picks.iter().find(|p| p.0 == idx).map(|p| p.1);
                let next = press_action(st, &pack, archetype, b.slot, tick, far);
                let can_cancel = st.current.as_ref().is_none_or(|c| {
                    pack.action_def(c.action).is_some_and(|d| {
                        // A charge stays cancellable as on its last tick, however long it runs.
                        let t = if d.charge.is_some() {
                            c.t.min(d.total().saturating_sub(1))
                        } else {
                            c.t
                        };
                        d.can_cancel_into(t, b.slot)
                    })
                });
                match next
                    .map(|(base, continuity)| (base, variant(base), continuity))
                    .filter(|&(_, a, _)| can_cancel && ready(st, &pack, a, tick))
                {
                    Some((base, action, continuity)) => {
                        st.buffer = None;
                        starts.push(StartRequest {
                            idx,
                            actor,
                            slot: b.slot,
                            action,
                            base,
                            raw_aim: b.aim,
                            continuity,
                        });
                    }
                    None if b.ticks_left <= 1 => st.buffer = None,
                    None => {
                        st.buffer = Some(Buffered {
                            ticks_left: b.ticks_left - 1,
                            ..b
                        })
                    }
                }
            }
        }

        // B) aims from start-of-tick positions.
        let aims: Vec<ResolvedAim> = starts
            .iter()
            .map(|r| self.resolve_aim(r.actor, r.action, r.raw_aim, r.continuity))
            .collect();

        // C) start.
        for (r, aim) in starts.iter().zip(aims) {
            let def = pack.action_def(r.action).expect("pack action");
            let e = self.entities.by_index_mut(r.idx).expect("live slot");
            let element = e.loadout.as_ref().and_then(|l| l.active());
            let st = e.actions.as_mut().expect("actor has actions");
            if let Some(old) = st.current.take() {
                events.push(Event::ActionEnded {
                    actor: r.actor,
                    action: old.action,
                    interrupted: true,
                    serial: old.serial,
                });
            }
            st.meter = (st.meter - def.meter_cost).max(0.0);
            if def.cooldown > 0 && def.charge.is_none() {
                st.set_ready_at(r.action, tick + def.cooldown as u64);
            }
            st.combo = None;
            let held = st.is_held(r.slot);
            st.current = Some(ActionInstance {
                action: r.action,
                slot: r.slot,
                t: 0,
                aim: aim.aim,
                reach: aim.reach,
                target: aim.target,
                element,
                held,
                base: r.base,
                outputs_done: false,
                ct: 0,
                // A charge keeps the press's raw aim for its cast; drags replace it.
                steer: if def.charge.is_some() {
                    r.raw_aim
                } else {
                    Vec2::ZERO
                },
                attached: Vec::new(),
                hit: Vec::new(),
                first_hit_tick: None,
                serial: self.next_action_serial,
            });
            let serial = self.next_action_serial;
            self.next_action_serial = self.next_action_serial.wrapping_add(1);
            e.facing = aim.aim.y.atan2(aim.aim.x);
            events.push(Event::ActionStarted {
                actor: r.actor,
                action: r.action,
                slot: r.slot,
                element,
                serial,
            });
        }

        // C2) outputs: spawn phenomena once, when the action reaches its active phase.
        // (phenomenon, position, origin, aim, launch speed, turn)
        // (phenomenon, caster position, spawn position, origin, aim, speed, turn, attach)
        #[allow(clippy::type_complexity)]
        let mut spawns: Vec<(
            crate::phenomena::PhenomenonId,
            Vec2,
            Vec2,
            crate::field::Origin,
            Vec2,
            f32,
            f32,
            Option<f32>,
            u32,
        )> = Vec::new();
        let mut manips: Vec<(EntityId, ActionId, ResolvedAim, u32)> = Vec::new();
        for idx in 0..self.entities.capacity() as u32 {
            let Some(actor) = self.entities.id_at(idx) else {
                continue;
            };
            let e = self.entities.by_index_mut(idx).expect("live slot");
            if e.hitstop > 0 {
                continue;
            }
            let (pos, team) = (e.pos, e.team);
            let Some(c) = e.actions.as_mut().and_then(|a| a.current.as_mut()) else {
                continue;
            };
            let def = pack.action_def(c.action).expect("pack action");
            if c.outputs_done
                || (def.outputs.is_empty() && def.manipulate.is_none())
                || c.t < def.windup
            {
                continue;
            }
            c.outputs_done = true;
            let again = c.ct > 0; // channel re-emission: attached outputs fire once only
                                  // re-armed on leaving active; an action with no active phase has none to leave
            let after = def.active > 0 && c.t >= def.windup + def.active;
            if def.manipulate.is_some() && !after {
                manips.push((
                    actor,
                    c.action,
                    ResolvedAim {
                        aim: c.aim,
                        reach: c.reach,
                        target: c.target,
                    },
                    c.serial,
                ));
            }
            let origin = crate::field::Origin {
                owner: actor,
                owner_team: Some(team),
                credited: actor,
                lineage: 0,
            };
            for o in def
                .outputs
                .iter()
                .filter(|o| o.after_active == after && !(again && o.attach))
            {
                let base = match o.at {
                    crate::action::OutputWhere::AimPoint => pos + c.aim * c.reach,
                    crate::action::OutputWhere::Actor => pos,
                } + c.aim * o.offset;
                for k in 0..o.count {
                    spawns.push((
                        o.phenomenon,
                        pos,
                        base + c.aim * (o.spacing * k as f32),
                        origin,
                        c.aim,
                        o.speed,
                        o.turn,
                        o.attach.then_some(o.offset),
                        c.serial,
                    ));
                }
            }
        }
        for (def, from, pos, origin, aim, speed, turn, attach, serial) in spawns {
            let angle = aim.y.atan2(aim.x) + turn;
            let pos = if speed > 0.0 {
                match self.short_of_walls(def, from, pos, angle, origin.owner) {
                    Some(p) => p,
                    None => continue, // no clear spot: the shot breaks on the wall
                }
            } else {
                pos
            };
            self.spawning_action = Some(serial);
            let spawned = self.spawn_field_oriented(def, pos, angle, origin);
            self.spawning_action = None;
            if let Some(id) = spawned {
                if speed > 0.0 {
                    if let Some(f) = self.fields.get_mut(id) {
                        f.vel = aim * speed;
                    }
                }
                if let Some(offset) = attach {
                    if let Some(f) = self.fields.get_mut(id) {
                        f.attached = true;
                    }
                    if let Some(c) = self
                        .entities
                        .get_mut(origin.owner)
                        .and_then(|e| e.actions.as_mut())
                        .and_then(|a| a.current.as_mut())
                    {
                        c.attached.push((id, offset, turn));
                    }
                }
            }
        }
        for (actor, action, aim, serial) in manips {
            self.spawning_action = Some(serial);
            self.execute_manipulate(actor, action, aim);
            self.spawning_action = None;
        }

        // D) active hitboxes -> (attacker slot, attacker, team, target, damage).
        // (attacker, attacker team, attacker pos, target, damage, on-hit response)
        let mut pending: Vec<(EntityId, TeamId, Vec2, EntityId, i32, crate::action::OnHit)> =
            Vec::new();
        let any_active = self.entities.iter().any(|(_, e)| {
            e.actions
                .as_ref()
                .and_then(|a| a.current.as_ref())
                .is_some_and(|c| {
                    pack.action_def(c.action).is_some_and(|d| {
                        d.hitbox.is_some() && d.phase_at(c.t) == Some(Phase::Active)
                    })
                })
        });
        if any_active {
            self.ensure_grid();
            let ff = pack.rules().friendly_fire;
            let max_r = self.max_radius;
            let ents = &self.entities;
            let mut cands: Vec<(u32, EntityId)> = Vec::new();
            for (aid, e) in ents.iter() {
                // Held by a field: its swing is paused, so its hitbox is too.
                let Some(c) = e
                    .actions
                    .as_ref()
                    .and_then(|a| a.current.as_ref())
                    .filter(|_| tick >= e.held_until)
                else {
                    continue;
                };
                let def = pack.action_def(c.action).expect("pack action");
                let Some(hb) = def
                    .hitbox
                    .filter(|_| def.phase_at(c.t) == Some(Phase::Active))
                else {
                    continue;
                };
                cands.clear();
                let p = crate::action::Hitbox::progress(c.t - def.windup, def.active);
                let origin = e.pos + c.aim * c.reach; // point-mode actions hit at their target
                self.grid.query(origin, hb.reach() + max_r, |j| {
                    if j == aid.index {
                        return;
                    }
                    let (Some(o), Some(tid)) = (ents.by_index(j), ents.id_at(j)) else {
                        return;
                    };
                    if (!ff && o.team == e.team) || c.hit.contains(&tid) {
                        return;
                    }
                    if hb.hits_at(p, origin, c.aim, o.pos, o.radius()) {
                        cands.push((j, tid));
                    }
                });
                cands.sort_unstable_by_key(|&(j, _)| j);
                for &(_, tid) in &cands {
                    pending.push((aid, e.team, e.pos, tid, hb.damage(), def.on_hit));
                }
            }
        }
        self.events.append(&mut events);

        // E) apply in order; record each landed hit on the attacker's instance.
        for (aid, team, apos, target, damage, on_hit) in pending {
            let landed = self.deal_damage(Hit {
                target,
                amount: damage,
                owner: aid,
                owner_team: Some(team),
                credited: aid,
                meter: true,
            });
            if landed {
                // Core-owned impact response: hitstop on both, knockback on the target.
                if let Some(t) = self.entities.get_mut(target) {
                    t.hitstop = t.hitstop.max(on_hit.hitstop);
                    if t.motion != Motion::Static && on_hit.knockback > 0.0 {
                        let dir = (t.pos - apos).normalize_or(Vec2::new(1.0, 0.0));
                        // Heavier targets move less (M5 mass stat; default 1 = unchanged).
                        t.vel += dir * (on_hit.knockback / t.stats.get(StatId::Mass));
                    }
                }
                // The attacker freezes once per action instance (its first landed hit; hits on
                // the same tick share it). Otherwise a stream of new targets entering a long
                // active hitbox refreshes the attacker's hitstop forever (ADR 0008 amendment).
                if let Some(a) = self.entities.get_mut(aid) {
                    let first = a
                        .actions
                        .as_ref()
                        .and_then(|st| st.current.as_ref())
                        .is_none_or(|c| c.first_hit_tick.is_none_or(|t| t == tick));
                    if first {
                        a.hitstop = a.hitstop.max(on_hit.hitstop);
                    }
                }
                if let Some(c) = self
                    .entities
                    .get_mut(aid)
                    .and_then(|e| e.actions.as_mut())
                    .and_then(|a| a.current.as_mut())
                {
                    c.first_hit_tick.get_or_insert(tick);
                    c.hit.push(target);
                }
            }
        }
    }

    /// Resolved aim for `actor` using `action`'s aim mode (ADR 0007, hybrid aiming:
    /// "assist execution, not decisions"). Read-only, so the targeting indicator
    /// (`preview_aim`) and real starts share one implementation.
    ///
    /// Intent direction = current move intent if moving, else facing.
    /// - `Movement`: manual direction, else intent direction. Never assisted.
    /// - **Manual** (`raw` non-zero) always overrides: `Point` is never assisted (direction
    ///   and distance are exactly the drag); `Enemy` is pulled toward an enemy inside the
    ///   narrow assist cone only if `rules.aim_assist_strength > 0` (default 0 = pure manual).
    /// - **Tap** (`raw` zero) assists only *within the player's intent*: the previous combo
    ///   target if it is still inside the auto-aim cone around the intent direction, else the
    ///   nearest enemy inside that cone, else the intent direction itself (point reach = half
    ///   range). Enemies outside the cone (e.g. behind) never redirect a tap.
    ///
    /// Ties break on lower slot index. Never moves the actor.
    pub fn resolve_aim(
        &self,
        actor: EntityId,
        action: ActionId,
        raw: Vec2,
        continuity: Option<EntityId>,
    ) -> ResolvedAim {
        let fallback = ResolvedAim {
            aim: Vec2::new(1.0, 0.0),
            reach: 0.0,
            target: None,
        };
        let (Some(e), Some(def)) = (self.entities.get(actor), self.pack.action_def(action)) else {
            return fallback;
        };
        let facing = Vec2::from_angle(e.facing);
        let intent = e.move_intent.normalize_or(facing);
        let rules = self.pack.rules();
        let manual = raw.length_squared() > 1e-12;
        let point = def.aim == AimMode::Point;
        let range = if point {
            def.point_range
        } else {
            def.aim_range.unwrap_or(rules.auto_aim_range)
        };
        if def.aim == AimMode::Movement {
            return ResolvedAim {
                aim: if manual {
                    raw.normalize_or(intent)
                } else {
                    intent
                },
                reach: 0.0,
                target: None,
            };
        }
        if manual {
            let dir = raw.normalize_or(intent);
            if point {
                return ResolvedAim {
                    aim: dir,
                    reach: raw.length().min(1.0) * def.point_range,
                    target: None,
                };
            }
            let assisted = (rules.aim_assist_strength > 0.0)
                .then(|| self.nearest_enemy(actor, dir, range, rules.aim_assist_cone_deg))
                .flatten();
            return ResolvedAim {
                aim: assisted.map_or(dir, |t| {
                    dir.lerp(t.dir, rules.aim_assist_strength).normalize_or(dir)
                }),
                reach: 0.0,
                target: assisted.map(|t| t.id),
            };
        }
        let half_cos = (rules.auto_aim_cone_deg * 0.5).to_radians().cos();
        let kept = continuity.and_then(|id| {
            let t = self.entities.get(id)?;
            let d = t.pos - e.pos;
            let dist = d.length();
            let dir = d * (1.0 / dist.max(1e-6));
            let valid = t.team != e.team
                && dist <= range
                && dist > 1e-6
                && intent.dot(dir) >= half_cos - 1e-6;
            valid.then_some(Nearest { id, dir, dist })
        });
        match kept.or_else(|| self.nearest_enemy(actor, intent, range, rules.auto_aim_cone_deg)) {
            Some(t) => ResolvedAim {
                aim: t.dir,
                reach: if point {
                    t.dist.min(def.point_range)
                } else {
                    0.0
                },
                target: Some(t.id),
            },
            None => ResolvedAim {
                aim: intent,
                reach: if point { def.point_range * 0.5 } else { 0.0 },
                target: None,
            },
        }
    }

    /// What a tap on `slot` would aim at right now (targeting indicator). None if the
    /// actor has no action for the slot.
    pub fn preview_aim(&self, actor: EntityId, slot: SlotId) -> Option<ResolvedAim> {
        let e = self.entities.get(actor)?;
        let st = e.actions.as_ref()?;
        let arch = self.pack.archetype_def(e.archetype)?;
        let far = self.picks_far(actor, slot, Vec2::ZERO);
        let (base, continuity) = press_action(st, &self.pack, arch, slot, self.tick, far)?;
        let element = e.loadout.as_ref().and_then(|l| l.active());
        let action = self.pack.action_def(base)?.variant_for(base, element);
        Some(self.resolve_aim(actor, action, Vec2::ZERO, continuity))
    }

    /// Whether a press of `slot` aimed at `raw` goes ranged (M6.4e): the nearest enemy that
    /// way is beyond the melee reach. None when the simple rule doesn't apply to the press.
    fn picks_far(&self, actor: EntityId, slot: SlotId, raw: Vec2) -> Option<bool> {
        let e = self.entities.get(actor)?;
        let st = e.actions.as_ref()?;
        let arch = self.pack.archetype_def(e.archetype)?;
        let rule = arch.simple.filter(|r| r.slot == slot)?;
        if !st.simple_attack {
            return Some(false);
        }
        let element = e.loadout.as_ref().and_then(|l| l.active());
        let first = |s: SlotId| {
            let base = st.slots[s.0 as usize]?;
            let def = self.pack.action_def(base)?;
            Some((base, self.pack.action_def(def.variant_for(base, element))?))
        };
        let (near_base, near) = first(rule.slot)?;
        let (_, far) = first(rule.far)?;
        let rules = self.pack.rules();
        let (around, cone) = if raw.length_squared() > 1e-12 {
            (raw.normalize_or(Vec2::ZERO), rules.aim_assist_cone_deg)
        } else {
            let facing = Vec2::from_angle(e.facing);
            (e.move_intent.normalize_or(facing), rules.auto_aim_cone_deg)
        };
        let range = far.aim_range.unwrap_or(rules.auto_aim_range);
        let Some(t) = self.nearest_enemy(actor, around, range, cone) else {
            return Some(false);
        };
        let gap = t.dist - self.entities.get(t.id).map_or(0.0, |o| o.radius());
        // Knockback must not break a melee combo off: it needs more distance to switch.
        let in_melee =
            running_base(st, slot, self.tick).is_some_and(|b| in_combo(&self.pack, near_base, b));
        let reach = near.hitbox.map_or(0.0, |h| h.reach());
        Some(gap > reach + if in_melee { rule.margin } else { 0.0 })
    }

    /// A drag on the simple slot while its first hit winds up: the press went out before the
    /// drag, so melee or ranged is chosen again with its aim. When the choice changes, the
    /// first hit is dropped and the press buffered anew; true then.
    fn drag_rechooses(&mut self, actor: EntityId, slot: SlotId, raw: Vec2) -> bool {
        let buffer_ticks = self.pack.rules().input_buffer_ticks.max(1);
        let Some(e) = self.entities.get_mut(actor) else {
            return false;
        };
        let slots = e.actions.as_ref().map_or(&[][..], |st| &st.slots[..]);
        let rule = self.pack.archetype_def(e.archetype).and_then(|a| {
            a.simple
                .map(|r| (slots[slot.0 as usize], slots[r.far.0 as usize], r))
        });
        let Some((near, far, _)) = rule.filter(|(_, _, r)| r.slot == slot) else {
            return false;
        };
        let Some(st) = e.actions.as_mut().filter(|st| st.simple_attack) else {
            return false;
        };
        let pack = &self.pack;
        let Some(cur) = st.current.take_if(|c| {
            c.slot == slot
                && (Some(c.base) == near || Some(c.base) == far)
                && pack.action_def(c.action).and_then(|d| d.phase_at(c.t)) == Some(Phase::Windup)
        }) else {
            return false;
        };
        // Without the running hit, so a swing gets no margin for being "in a combo".
        let goes_far = self.picks_far(actor, slot, raw);
        let changed = goes_far.is_some_and(|f| f != (Some(cur.base) == far));
        let st = self
            .entities
            .get_mut(actor)
            .and_then(|e| e.actions.as_mut());
        let st = st.expect("checked");
        if !changed {
            st.current = Some(cur);
            return false;
        }
        st.buffer = Some(Buffered {
            slot,
            aim: raw,
            ticks_left: buffer_ticks,
        });
        self.events.push(Event::ActionEnded {
            actor,
            action: cur.action,
            interrupted: true,
            serial: cur.serial,
        });
        true
    }

    /// Nearest enemy-team entity within `range` inside a cone of `cone_deg` around `around`.
    /// Linear scan: only called on action starts and once per frame for the preview.
    fn nearest_enemy(
        &self,
        actor: EntityId,
        around: Vec2,
        range: f32,
        cone_deg: f32,
    ) -> Option<Nearest> {
        let e = self.entities.get(actor)?;
        let half_cos = (cone_deg * 0.5).to_radians().cos();
        let mut best: Option<Nearest> = None;
        for (id, o) in self.entities.iter() {
            if o.team == e.team {
                continue;
            }
            let d = o.pos - e.pos;
            let dist = d.length();
            if dist > range || dist < 1e-6 {
                continue;
            }
            let dir = d * (1.0 / dist);
            // Slot-order iteration with strict `<` keeps the lower index on ties.
            if around.dot(dir) >= half_cos - 1e-6 && best.is_none_or(|b| dist < b.dist) {
                best = Some(Nearest { id, dir, dist });
            }
        }
        best
    }

    /// Commands from untrusted sources (bridge) are validated here; invalid ones are ignored.
    pub(crate) fn apply(&mut self, c: Command) {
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
                    meter: true,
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
            CommandKind::SlotPress { slot, aim_x, aim_y } => {
                let valid = (slot.0 as usize) < self.pack.slots().len()
                    && aim_x.is_finite()
                    && aim_y.is_finite();
                let buffer_ticks = self.pack.rules().input_buffer_ticks.max(1);
                let holds = valid && self.slot_can_repeat(c.actor, slot);
                if let Some(st) = self
                    .entities
                    .get_mut(c.actor)
                    .and_then(|e| e.actions.as_mut())
                    .filter(|_| valid)
                {
                    st.held |= 1 << slot.0;
                    if holds {
                        st.held_aim = Vec2::new(aim_x, aim_y);
                        st.held_aim_slot = Some(slot);
                    }
                    st.buffer = Some(Buffered {
                        slot,
                        aim: Vec2::new(aim_x, aim_y),
                        ticks_left: buffer_ticks,
                    });
                }
            }
            CommandKind::SlotRelease { slot } => {
                let valid = (slot.0 as usize) < self.pack.slots().len();
                if let Some(st) = self
                    .entities
                    .get_mut(c.actor)
                    .and_then(|e| e.actions.as_mut())
                    .filter(|_| valid)
                {
                    st.held &= !(1 << slot.0);
                    if let Some(cur) = st.current.as_mut().filter(|c| c.slot == slot) {
                        cur.held = false;
                    }
                }
            }
            CommandKind::SlotAim { slot, aim_x, aim_y } => {
                let raw = Vec2::new(aim_x, aim_y);
                if !(aim_x.is_finite() && aim_y.is_finite()) || raw.length_squared() <= 1e-12 {
                    return;
                }
                if self.drag_rechooses(c.actor, slot, raw) {
                    return;
                }
                let channel = self
                    .entities
                    .get(c.actor)
                    .and_then(|e| e.actions.as_ref())
                    .and_then(|a| a.current.as_ref())
                    .filter(|cur| cur.slot == slot)
                    .and_then(|cur| self.pack.action_def(cur.action))
                    .is_some_and(|d| d.channel.is_some() || d.charge.is_some());
                let holds = self.slot_can_repeat(c.actor, slot);
                if let Some(st) = self
                    .entities
                    .get_mut(c.actor)
                    .and_then(|e| e.actions.as_mut())
                {
                    // The held aim belongs to the slot that repeats; a channel keeps its own.
                    let other = st.held_aim_slot.is_some_and(|s| s != slot && st.is_held(s));
                    if holds && !other {
                        st.held_aim = raw;
                        st.held_aim_slot = Some(slot);
                    }
                    if let Some(cur) = st.current.as_mut().filter(|_| channel) {
                        cur.steer = raw;
                    }
                }
                let windup = self
                    .entities
                    .get(c.actor)
                    .and_then(|e| e.actions.as_ref())
                    .and_then(|a| a.current.as_ref())
                    .filter(|cur| cur.slot == slot)
                    .and_then(|cur| {
                        let d = self.pack.action_def(cur.action)?;
                        // A lunge is never steered by a drag (it would bend a dodge mid-flight).
                        (d.phase_at(cur.t) == Some(Phase::Windup) && !d.lunging_at(cur.t))
                            .then_some(cur.action)
                    });
                let resolved = windup.map(|a| self.resolve_aim(c.actor, a, raw, None));
                if let Some(e) = self.entities.get_mut(c.actor) {
                    if let Some(r) = resolved {
                        e.facing = r.aim.y.atan2(r.aim.x);
                    }
                    if let Some(st) = e.actions.as_mut() {
                        if let (Some(cur), Some(r)) = (st.current.as_mut(), resolved) {
                            cur.aim = r.aim;
                            cur.reach = r.reach;
                            cur.target = r.target;
                        }
                        if let Some(b) = st.buffer.as_mut().filter(|b| b.slot == slot) {
                            b.aim = raw;
                        }
                    }
                }
            }
            CommandKind::SelectElement { index } => {
                self.swap(c.actor, |l| l.select(index as usize));
            }
            CommandKind::CycleElement => self.swap(c.actor, Loadout::cycle),
            CommandKind::AcceptOffer { serial, replace } => {
                self.take_offer(c.actor, serial, replace as usize);
            }
            CommandKind::ClearInput => {
                if let Some(e) = self.entities.get_mut(c.actor) {
                    e.move_intent = Vec2::ZERO;
                    if let Some(st) = e.actions.as_mut() {
                        st.drop_held_input();
                        // A pause never casts: a running charge ends without its cooldown.
                        let pack = &self.pack;
                        if let Some(cur) = st.current.take_if(|c| {
                            pack.action_def(c.action)
                                .is_some_and(|d| d.charge.is_some())
                        }) {
                            self.events.push(Event::ActionEnded {
                                actor: c.actor,
                                action: cur.action,
                                interrupted: true,
                                serial: cur.serial,
                            });
                        }
                    }
                }
            }
            CommandKind::SetSimpleAttack { on } => {
                let st = self
                    .entities
                    .get_mut(c.actor)
                    .and_then(|e| e.actions.as_mut());
                if let Some(st) = st.filter(|st| st.simple_attack != on) {
                    st.simple_attack = on;
                    st.drop_held_input();
                    st.combo = None;
                }
            }
            CommandKind::EquipSpell { slot, action } => {
                self.equip(c.actor, slot, action);
            }
            CommandKind::SetObstacle { index, enabled } => {
                if let Some(o) = self.obstacles.get_mut(index as usize) {
                    if *o != enabled {
                        *o = enabled;
                        self.obstacle_epoch += 1;
                    }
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

    /// Apply a swap to `actor`'s loadout, counting it only if the active element moved.
    fn swap(&mut self, actor: EntityId, change: impl FnOnce(&mut Loadout) -> bool) {
        let Some(l) = self
            .entities
            .get_mut(actor)
            .and_then(|e| e.loadout.as_mut())
        else {
            return;
        };
        let before = l.active_index();
        change(l);
        if l.active_index() != before {
            self.diagnostics.swaps += 1;
        }
    }

    pub(crate) fn ensure_grid(&mut self) {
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
        let pack = &self.pack;
        let weight = |e: &Entity| if e.motion == Motion::Static { 0.0 } else { 1.0 };
        for (id, e) in ents.iter() {
            let i = id.index;
            let (er, em) = (e.radius(), collision_mode(pack, e));
            if em == Collide::Pass {
                continue;
            }
            self.grid.query(e.pos, er + max_r, |j| {
                if j <= i {
                    return;
                }
                let Some(o) = ents.by_index(j) else { return };
                let om = collision_mode(pack, o);
                if om == Collide::Pass {
                    return;
                }
                // A yielding body takes the whole correction (unless both yield).
                let (mut ew, mut ow) = (weight(e), weight(o));
                match (em, om) {
                    (Collide::Yield, Collide::Normal) if ew > 0.0 => ow = 0.0,
                    (Collide::Normal, Collide::Yield) if ow > 0.0 => ew = 0.0,
                    _ => {}
                }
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
        mix(c.manipulate_select as u64);
        mix(c.strike_hold as u64);
        mix(self.pack.fingerprint());
        mix(self.map.map_or(u64::MAX, |m| m as u64));
        mix(self.obstacles.len() as u64);
        for &on in &self.obstacles {
            mix(on as u64);
        }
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
        mix(self.pressure.map_or(u64::MAX, |p| p as u64));
        mix(self.last_admit.len() as u64);
        for &(t, at) in &self.last_admit {
            mix(((t.index as u64) << 32) | t.generation as u64);
            mix(at);
        }
        match &self.encounter {
            None => mix(u64::MAX),
            Some(enc) => enc.hash_into(&mut mix),
        }
        mix(self.refused_fields);
        self.fields.hash_into(&mut mix);
        self.reactions.hash_into(&mut mix);
        mix(self.sources_spawned as u64);
        mix(self.next_offer as u64);
        mix(self.offers.len() as u64);
        for o in &self.offers {
            mix(o.serial as u64);
            mix(o.element.0 as u64);
            mix(o.pos.x.to_bits() as u64);
            mix(o.pos.y.to_bits() as u64);
            mix(o.remaining as u64);
        }
        mix(self.entities.len() as u64);
        for (id, e) in self.entities.iter() {
            mix(((id.index as u64) << 32) | id.generation as u64);
            mix(e.archetype.0 as u64);
            mix(e.team.0 as u64);
            mix(e.motion as u64);
            mix(e.health as u32 as u64);
            mix(e.hitstop as u64);
            mix(e.held_until);
            mix(e.group.map_or(u64::MAX, |g| g as u64));
            mix(e.statuses.len() as u64);
            for s in &e.statuses {
                mix(s.id.0 as u64);
                mix(s.remaining as u64);
                mix(s.age as u64);
                mix(s.owner_team.map_or(u64::MAX, |t| t.0 as u64));
                mix(((s.credited.index as u64) << 32) | s.credited.generation as u64);
            }
            match e.brain {
                None => mix(u64::MAX),
                Some(b) => {
                    mix(b
                        .target
                        .map_or(u64::MAX, |t| ((t.index as u64) << 32) | t.generation as u64));
                    mix(b.retarget_at);
                    mix(b
                        .attack_target
                        .map_or(u64::MAX, |t| ((t.index as u64) << 32) | t.generation as u64));
                }
            }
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
            match &e.actions {
                None => mix(u64::MAX - 1),
                Some(a) => {
                    mix(a.held as u64);
                    mix(a.held_aim.x.to_bits() as u64);
                    mix(a.held_aim.y.to_bits() as u64);
                    mix(a.held_aim_slot.map_or(u64::MAX, |s| s.0 as u64));
                    mix(a.meter.to_bits() as u64);
                    mix(a.simple_attack as u64);
                    match &a.current {
                        None => mix(u64::MAX),
                        Some(c) => {
                            mix(c.action.0 as u64);
                            mix(c.slot.0 as u64);
                            mix(c.t as u64);
                            mix(c.aim.x.to_bits() as u64);
                            mix(c.aim.y.to_bits() as u64);
                            mix(c.reach.to_bits() as u64);
                            mix(c.target.map_or(u64::MAX, |t| {
                                ((t.index as u64) << 32) | t.generation as u64
                            }));
                            mix(c.element.map_or(u64::MAX, |el| el.0 as u64));
                            mix(c.held as u64);
                            mix(c.first_hit_tick.unwrap_or(u64::MAX));
                            mix(c.base.0 as u64);
                            mix(c.outputs_done as u64);
                            mix(c.ct as u64);
                            mix(c.steer.x.to_bits() as u64);
                            mix(c.steer.y.to_bits() as u64);
                            mix(c.attached.len() as u64);
                            for (f, off, turn) in &c.attached {
                                mix(((f.index as u64) << 32) | f.generation as u64);
                                mix(off.to_bits() as u64);
                                mix(turn.to_bits() as u64);
                            }
                            mix(c.hit.len() as u64);
                            for h in &c.hit {
                                mix(((h.index as u64) << 32) | h.generation as u64);
                            }
                        }
                    }
                    match a.buffer {
                        None => mix(u64::MAX),
                        Some(b) => {
                            mix(b.slot.0 as u64);
                            mix(b.aim.x.to_bits() as u64);
                            mix(b.aim.y.to_bits() as u64);
                            mix(b.ticks_left as u64);
                        }
                    }
                    mix(a.slots.len() as u64);
                    for s in &a.slots {
                        mix(s.map_or(u64::MAX, |a| a.0 as u64));
                    }
                    mix(a.cooldowns.len() as u64);
                    for &(act, t) in &a.cooldowns {
                        mix(act.0 as u64);
                        mix(t);
                    }
                    match a.combo {
                        None => mix(u64::MAX),
                        Some(cb) => {
                            mix(cb.slot.0 as u64);
                            mix(cb.next.0 as u64);
                            mix(cb.until);
                            mix(cb.target.map_or(u64::MAX, |t| {
                                ((t.index as u64) << 32) | t.generation as u64
                            }));
                        }
                    }
                }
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

/// Action a slot press would start now: combo continuation (from the running action or the
/// post-action window), else the archetype's base action for the slot.
fn slot_action(
    st: &crate::action::ActionState,
    pack: &Pack,
    slots: &[Option<ActionId>],
    slot: SlotId,
    tick: u64,
) -> Option<ActionId> {
    if let Some(c) = st.current.as_ref().filter(|c| c.slot == slot) {
        if let Some(next) = pack.action_def(c.base).and_then(|d| d.combo_next) {
            return Some(next);
        }
    }
    if let Some(cb) = st.combo.filter(|cb| cb.slot == slot && tick <= cb.until) {
        return Some(cb.next);
    }
    slots.get(slot.0 as usize).copied().flatten()
}

/// The archetype's `simple` rule while it is switched off: its slots are separate buttons.
fn split_rule(
    st: &crate::action::ActionState,
    arch: &Archetype,
) -> Option<crate::pack::SimpleRule> {
    arch.simple.filter(|_| !st.simple_attack)
}

/// The press a held slot repeats: the last pressed one with its aim, else another held one
/// with an assisted aim. `repeat`: the world's hold mode (`WorldConfig::strike_hold` 1).
fn held_repeat(
    st: &crate::action::ActionState,
    pack: &Pack,
    arch: &Archetype,
    repeat: bool,
) -> Option<(SlotId, Vec2)> {
    if st.held == 0 {
        return None;
    }
    let split = split_rule(st, arch);
    let repeats = |s: SlotId| {
        st.is_held(s)
            && (split.is_some_and(|r| s == r.slot || s == r.far)
                || repeat && has_hold(pack, &st.slots, s))
    };
    if let Some(s) = st.held_aim_slot.filter(|&s| repeats(s)) {
        return Some((s, st.held_aim));
    }
    (0..st.slots.len() as u8)
        .map(SlotId)
        .find(|&s| repeats(s))
        .map(|s| (s, Vec2::ZERO))
}

/// The combo step `slot` is on: its running action, or the next one inside the window.
fn running_base(st: &crate::action::ActionState, slot: SlotId, tick: u64) -> Option<ActionId> {
    let current = st.current.as_ref().filter(|c| c.slot == slot);
    let pending = st.combo.filter(|cb| cb.slot == slot && tick <= cb.until);
    current.map(|c| c.base).or(pending.map(|cb| cb.next))
}

/// Whether `action` is in the combo that starts at `first`.
fn in_combo(pack: &Pack, first: ActionId, action: ActionId) -> bool {
    let next = |a: &ActionId| pack.action_def(*a).and_then(|d| d.combo_next);
    std::iter::successors(Some(first), next)
        .take(pack.actions().len()) // a combo may loop
        .any(|a| a == action)
}

/// The base action a press of `slot` starts and the target it should prefer. `far`
/// (`World::picks_far`) chooses the combo; the other one's progress is dropped.
fn press_action(
    st: &crate::action::ActionState,
    pack: &Pack,
    arch: &Archetype,
    slot: SlotId,
    tick: u64,
    far: Option<bool>,
) -> Option<(ActionId, Option<EntityId>)> {
    let next = slot_action(st, pack, &st.slots, slot, tick)?;
    let first = match (far, arch.simple) {
        (Some(true), Some(r)) => st.slots[r.far.0 as usize]?,
        (Some(false), _) => st.slots[slot.0 as usize]?,
        _ => return Some((next, continuity_target(st, slot, tick))),
    };
    Some(if in_combo(pack, first, next) {
        (next, continuity_target(st, slot, tick))
    } else {
        (first, None)
    })
}

/// Target a combo continuation should prefer: the running action's target when the press
/// continues it, else the finished action's target inside the combo window.
fn continuity_target(st: &crate::action::ActionState, slot: SlotId, tick: u64) -> Option<EntityId> {
    st.current
        .as_ref()
        .filter(|c| c.slot == slot)
        .and_then(|c| c.target)
        .or_else(|| {
            st.combo
                .filter(|cb| cb.slot == slot && tick <= cb.until)
                .and_then(|cb| cb.target)
        })
}

fn has_hold(pack: &Pack, slots: &[Option<ActionId>], slot: SlotId) -> bool {
    slots
        .get(slot.0 as usize)
        .copied()
        .flatten()
        .and_then(|a| pack.action_def(a))
        .is_some_and(|d| d.hold.is_some())
}

/// Off cooldown and affordable.
fn ready(st: &crate::action::ActionState, pack: &Pack, action: ActionId, tick: u64) -> bool {
    pack.action_def(action)
        .is_some_and(|d| st.ready_at(action) <= tick && st.meter >= d.meter_cost)
}

/// Re-establish invariants after any stat change: health clamped to the new max (never
/// refilled), and return the new radius so the caller keeps the collision
/// broad-phase bound (`max_radius`) >= every live radius.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Collide {
    Normal,
    /// `movement.yields`: takes the whole body-collision correction.
    Yield,
    /// A pass-through lunge before its last tick: no bodies, colliders or solids.
    Pass,
}

fn collision_mode(pack: &Pack, e: &Entity) -> Collide {
    let Some((c, d)) = e
        .actions
        .as_ref()
        .and_then(|a| a.current.as_ref())
        .and_then(|c| pack.action_def(c.action).map(|d| (c, d)))
    else {
        return Collide::Normal;
    };
    if d.passing_at(c.t) {
        Collide::Pass
    } else if d.movement.yields {
        Collide::Yield
    } else {
        Collide::Normal
    }
}

/// `from` rotated toward `to`'s direction by at most `max` radians (both non-zero).
fn turn_toward(from: Vec2, to: Vec2, max: f32) -> Vec2 {
    let (a, b) = (from.y.atan2(from.x), to.y.atan2(to.x));
    let mut d = b - a;
    if d > std::f32::consts::PI {
        d -= std::f32::consts::TAU;
    } else if d < -std::f32::consts::PI {
        d += std::f32::consts::TAU;
    }
    Vec2::from_angle(a + d.clamp(-max, max))
}

fn after_stats_change(e: &mut Entity) -> f32 {
    e.health = e.health.min(e.max_health());
    e.radius()
}

/// A leap lands among whatever it crossed and must not end inside any of it: push out until
/// clear (walls meeting each other or the edge take several passes), and if that cannot
/// settle, take the nearest clear spot on widening rings.
fn land_clear(
    e: &mut Entity,
    colliders: &[Collider],
    (w, h): (f32, f32),
    map: Option<&crate::map::Map>,
) {
    let r = e.radius();
    let clear = |p: Vec2| {
        map.is_none_or(|m| m.playable(p)) // beyond the band is free of colliders but not playable
            && (r..=w - r).contains(&p.x)
            && (r..=h - r).contains(&p.y)
            && colliders
                .iter()
                .all(|c| c.push_out(p, r).is_none_or(|d| d.length_squared() < 0.25))
    };
    for _ in 0..32 {
        for c in colliders {
            if let Some(d) = c.push_out_within(e.pos, r, w, h) {
                e.pos += d;
                let n = d.normalize_or(Vec2::ZERO);
                e.vel -= n * e.vel.dot(n).min(0.0);
            }
        }
        keep_in_bounds(e, w, h, false);
        if clear(e.pos) {
            return;
        }
    }
    let from = e.pos;
    let spot = (1..=50).find_map(|ring| {
        (0..32)
            .map(|k| {
                from + Vec2::from_angle(k as f32 * std::f32::consts::TAU / 32.0)
                    * (ring as f32 * 6.0)
            })
            .find(|&p| clear(p))
    });
    if let Some(p) = spot {
        e.pos = p;
        e.vel = Vec2::ZERO;
    }
}

/// Push a non-static actor out of static colliders. With `react`, steered actors lose
/// the velocity component into the surface and ballistic ones reflect it.
fn push_out_of(
    e: &mut Entity,
    colliders: &[Collider],
    map: Option<&crate::map::Map>,
    band: &[Collider],
    react: bool,
) {
    if e.motion == Motion::Static {
        return;
    }
    let r = e.radius();
    // The boundary capsules only matter near the rim: most bodies skip all 180 of them.
    let near_rim = !band.is_empty() && !map.is_some_and(|m| m.far_from_rim(e.pos, r));
    let band = if near_rim { band } else { &[] };
    for c in colliders.iter().chain(band) {
        if let Some(d) = c.push_out(e.pos, r) {
            e.pos += d;
            let n = d.normalize_or(Vec2::ZERO);
            let into = e.vel.dot(n);
            if react && into < 0.0 {
                let k = if e.motion == Motion::Ballistic {
                    2.0
                } else {
                    1.0
                };
                e.vel -= n * (into * k);
            }
        }
    }
}

/// A wall whose end sits near the arena edge: the edge clamp can put a body pressed into the gap
/// back inside the wall after its push-out (a crowd then sinks it in). Move it along the edge,
/// round the wall's end, instead. Only bodies still overlapping a collider pay for this.
fn slide_out_along_edge(e: &mut Entity, colliders: &[Collider], (w, h): (f32, f32)) {
    let r = e.radius();
    for c in colliders {
        if let Some(d) = c.slide_along_edge(e.pos, r, w, h) {
            e.pos += d;
        }
    }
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
            meter: true,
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

    #[test]
    fn element_binds_at_windup_and_survives_swap() {
        let mut w = test_world();
        let p = spawn(&mut w, "player", 500.0, 500.0);
        spawn(&mut w, "dummy", 545.0, 500.0);
        let (fire, water) = (ElementId(0), ElementId(1));
        let strike = w.pack().slot("strike").unwrap();
        let press = |w: &mut World| {
            let c = cmd(
                w,
                p,
                CommandKind::SlotPress {
                    slot: strike,
                    aim_x: 0.0,
                    aim_y: 0.0,
                },
            );
            w.submit(c);
        };
        for element in [fire, water] {
            let c = cmd(&w, p, CommandKind::GrantElement { element });
            w.submit(c);
        }
        press(&mut w);
        w.step();
        w.step();
        let bound = |w: &World| {
            w.entity(p)
                .unwrap()
                .actions
                .as_ref()
                .unwrap()
                .current
                .as_ref()
                .unwrap()
                .element
        };
        assert_eq!(bound(&w), Some(fire));
        // Swap mid-action, written directly to the loadout.
        w.entities
            .get_mut(p)
            .unwrap()
            .loadout
            .as_mut()
            .unwrap()
            .select(1);
        for _ in 0..6 {
            w.step();
        }
        assert_eq!(bound(&w), Some(fire), "committed action keeps its element");
        press(&mut w); // combo continues across the swap
        w.step();
        let cur = w
            .entity(p)
            .unwrap()
            .actions
            .as_ref()
            .unwrap()
            .current
            .as_ref()
            .unwrap();
        assert_eq!(w.pack().action_def(cur.action).unwrap().name, "strike_2");
        assert_eq!(bound(&w), Some(water), "next action binds the new element");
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
