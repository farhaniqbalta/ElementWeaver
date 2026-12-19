//! Godot integration layer (GDExtension). Thin, batched wrapper over game-core.
//! Snapshot layout: docs/contracts/snapshot-v9.md. Pack schema: docs/contracts/gameplay-pack-v4.md.

mod multimesh;

use game_core::map::Collider;
use game_core::snapshot;
use game_core::workload::{self, Workload};
use game_core::{
    ArchetypeId, Clock, Command, CommandKind, EntityId, Event, Pack, SlotId, TeamId, Vec2, World,
    WorldConfig,
};
use godot::prelude::*;
use std::sync::Arc;
use std::time::Instant;

/// shortcut: pack embedded at compile time; load from res:// when content needs to change
/// without a Rust rebuild (likely M5, when element/reaction tuning starts).
const PACK_JSON: &str = include_str!("../../../packs/gameplay/elemental/pack.json");

struct ElementWeaver;

#[gdextension]
unsafe impl ExtensionLibrary for ElementWeaver {}

/// Simulation handle exposed to GDScript. Per-entity data crosses the boundary
/// only as packed buffers; all gameplay changes go through core commands.
#[derive(GodotClass)]
#[class(base = RefCounted)]
struct Sim {
    pack: Arc<Pack>,
    world: World,
    clock: Clock,
    /// The actor touch input drives. Nothing in the core treats it specially.
    player: EntityId,
    bouncers: Vec<EntityId>,
    /// Reused across frames; returned by value (copy-on-write, no per-frame copy in Rust).
    transforms: PackedFloat32Array,
    ints: Vec<i32>,
    floats: Vec<f32>,
    events: Vec<Event>,
    event_ints: Vec<i32>,
    last_step_usec: f64,
    /// Per-archetype instance colours from the presentation (visual data only).
    colors: Vec<[f32; 4]>,
    /// Benchmark workload replayed into the player's commands each tick.
    workload: Option<Workload>,
    workload_cmds: Vec<Command>,
    /// Individual `World::step` durations (µs) since the last `reset_tick_stats`, bounded.
    /// Diagnostics only: never read by the simulation, never hashed.
    tick_us: Vec<f32>,
    /// Per-tick maxima for playtest telemetry since the world started: (enemies within
    /// 60 units of the player, blocked directions of 8, committed enemy attacks). Sampled
    /// every tick outside benchmark workloads.
    run_max: [u32; 3],
    /// Manipulate selection model applied at the next world start (0 = S1, 1 = S2).
    manipulate_select: u8,
    /// Hold mode for the next world start (M6): 0 heavy, 1 repeat.
    strike_hold: u8,
    /// Simple attack setting (M6.4e): applied at once, and to every player spawned later.
    simple_attack: bool,
    offer_floats: Vec<f32>,
    field_floats: Vec<f32>,
    field_styles: Vec<multimesh::FieldStyle>,
    field_transforms: PackedFloat32Array,
    /// Player element pair applied at the next world start (empty = archetype default).
    player_elements: Vec<game_core::ElementId>,
    /// Spells the player chose (M6.5a): equipped now and again in every new world.
    player_spells: Vec<(SlotId, game_core::ActionId)>,
}

/// Bound on stored tick samples (~68 s at 60 Hz); later samples are not recorded.
const MAX_TICK_SAMPLES: usize = 4096;

#[godot_api]
impl IRefCounted for Sim {
    fn init(_base: Base<RefCounted>) -> Self {
        let pack = Arc::new(Pack::from_json(PACK_JSON).expect("embedded pack validated by tests"));
        let world = World::new(WorldConfig::default(), pack.clone());
        let mut sim = Self {
            pack,
            world,
            clock: Clock::default(),
            player: EntityId::NONE,
            bouncers: Vec::new(),
            transforms: PackedFloat32Array::new(),
            ints: Vec::new(),
            floats: Vec::new(),
            events: Vec::new(),
            event_ints: Vec::new(),
            last_step_usec: 0.0,
            colors: Vec::new(),
            workload: None,
            workload_cmds: Vec::new(),
            tick_us: Vec::with_capacity(MAX_TICK_SAMPLES),
            run_max: [0; 3],
            manipulate_select: 0,
            strike_hold: 0,
            simple_attack: true,
            offer_floats: Vec::new(),
            field_floats: Vec::new(),
            field_styles: Vec::new(),
            field_transforms: PackedFloat32Array::new(),
            player_elements: Vec::new(),
            player_spells: Vec::new(),
        };
        sim.spawn_player();
        sim
    }
}

impl Sim {
    /// Player at the map's start (or the arena centre without a map).
    fn spawn_player(&mut self) {
        let c = self.world.config();
        let start = self
            .world
            .map()
            .map_or(Vec2::new(c.width / 2.0, c.height / 2.0), |m| m.player_start);
        let player = self.pack.archetype("player").expect("pack defines player");
        self.player = self.world.spawn_actor(player, start);
        if !self.player_elements.is_empty() {
            let els = self.player_elements.clone();
            self.world.set_loadout(self.player, &els);
        }
        self.set_simple_attack(self.simple_attack);
        // Setup before the first tick, like the element pair: previews read them at once.
        for (slot, action) in self.player_spells.clone() {
            self.world.equip(self.player, slot, action);
        }
    }

    /// Replace the world (fresh clock, no workload).
    fn reset_world(&mut self, world: World) {
        self.world = world
            .with_manipulate_select(self.manipulate_select)
            .with_strike_hold(self.strike_hold);
        self.clock = Clock::default();
        self.bouncers.clear();
        self.workload = None;
        self.tick_us.clear();
        self.run_max = [0; 3];
    }

    fn submit(&mut self, actor: EntityId, kind: CommandKind) {
        let tick = self.world.tick();
        self.world.submit(Command { tick, actor, kind });
    }
}

#[godot_api]
impl Sim {
    #[constant]
    const CONTRACT_VERSION: i32 = snapshot::CONTRACT_VERSION as i32;

    /// True when this build includes the dev-cheat functions (`debug-commands` feature).
    #[func]
    fn has_debug_commands(&self) -> bool {
        cfg!(feature = "debug-commands")
    }

    /// Free sandbox on a pack map: player at the map start, no encounter running.
    #[func]
    fn start_sandbox(&mut self, map: GString, seed: i64) -> bool {
        let Some(w) = World::from_map(self.pack.clone(), &map.to_string(), seed as u32) else {
            return false;
        };
        self.reset_world(w);
        self.spawn_player();
        self.world.spawn_sources(); // the sandbox shows the map's environment sources
        true
    }

    /// Start an encounter fixture on its map under a pressure profile ("" = unbounded).
    /// Returns false (world unchanged) for unknown names.
    #[func]
    fn start_encounter(&mut self, encounter: GString, pressure: GString, seed: i64) -> bool {
        let Some(enc) = self.pack.encounter(&encounter.to_string()) else {
            return false;
        };
        let p = pressure.to_string();
        let pressure = if p.is_empty() {
            None
        } else {
            self.pack.pressure(&p)
        };
        if !p.is_empty() && pressure.is_none() {
            return false;
        }
        let map = self.pack.maps()[self.pack.encounters()[enc].map]
            .name
            .clone();
        let Some(w) = World::from_map(self.pack.clone(), &map, seed as u32) else {
            return false;
        };
        self.reset_world(w);
        self.spawn_player();
        self.world.start_encounter(enc, pressure)
    }

    /// Benchmark workload (docs/bench/horde-workload.md): its encounter plus scripted
    /// player inputs replayed every tick. Returns false for unknown workloads.
    #[func]
    fn start_workload(&mut self, name: GString, seed: i64) -> bool {
        let Some(wl) = workload::workload(&name.to_string()) else {
            return false;
        };
        let Some((w, p)) = workload::setup(self.pack.clone(), wl, seed as u32) else {
            return false;
        };
        self.reset_world(w);
        self.player = p;
        self.workload = Some(wl);
        true
    }

    /// Historical bouncer benchmark world (M1-M3b baseline): 1366x1024, no map.
    #[func]
    fn start_bouncer_world(&mut self, seed: i64) {
        let cfg = WorldConfig {
            seed: seed as u32,
            ..Default::default()
        };
        self.reset_world(World::new(cfg, self.pack.clone()));
        self.spawn_player();
    }

    /// Non-benchmark encounter fixtures in pack order.
    #[func]
    fn encounter_names(&self) -> PackedStringArray {
        let mut out = PackedStringArray::new();
        for e in self
            .pack
            .encounters()
            .iter()
            .filter(|e| !e.name.starts_with("bench_"))
        {
            out.push(e.name.as_str());
        }
        out
    }

    #[func]
    fn pressure_names(&self) -> PackedStringArray {
        let mut out = PackedStringArray::new();
        for p in self.pack.pressures() {
            out.push(p.name.as_str());
        }
        out
    }

    /// {running, encounter, pressure, live, pending, spawned, dropped, rejected, waves_done,
    /// cleared}.
    #[func]
    fn encounter_status(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        let st = self.world.encounter_status();
        d.set("running", st.is_some());
        let name = |i: Option<usize>, names: Vec<&str>| {
            i.and_then(|i| names.get(i).copied())
                .unwrap_or("")
                .to_string()
        };
        d.set(
            "encounter",
            name(
                self.world.encounter_index(),
                self.pack
                    .encounters()
                    .iter()
                    .map(|e| e.name.as_str())
                    .collect(),
            ),
        );
        d.set(
            "pressure",
            name(
                self.world.pressure_index(),
                self.pack
                    .pressures()
                    .iter()
                    .map(|p| p.name.as_str())
                    .collect(),
            ),
        );
        if let Some(st) = st {
            d.set("live", st.live as i64);
            d.set("pending", st.pending as i64);
            d.set("spawned", st.spawned as i64);
            d.set("dropped", st.dropped as i64);
            d.set("rejected", st.rejected as i64);
            d.set("waves_done", st.waves_done);
            d.set("cleared", st.cleared);
        }
        d
    }

    /// The running map's id ("" in a world without a map). Presentation keys off this, never off
    /// the world's size.
    #[func]
    fn map_name(&self) -> GString {
        self.world
            .map()
            .map_or(GString::new(), |m| m.name.as_str().into())
    }

    /// The playable region's outline in world px (empty: the whole rectangle).
    #[func]
    fn map_boundary(&self) -> PackedVector2Array {
        let pts: Vec<Vector2> = self.world.map().map_or(Vec::new(), |m| {
            m.boundary.iter().map(|p| Vector2::new(p.x, p.y)).collect()
        });
        PackedVector2Array::from(pts.as_slice())
    }

    /// World size (map dimensions; the camera maps onto this world).
    #[func]
    fn world_size(&self) -> Vector2 {
        let c = self.world.config();
        Vector2::new(c.width, c.height)
    }

    /// Map colliders for drawing: [{shape, enabled, min, max} | {shape, enabled, center, radius}].
    #[func]
    fn map_colliders(&self) -> VarArray {
        let mut out = VarArray::new();
        let Some(m) = self.world.map() else {
            return out;
        };
        for (c, &on) in m.colliders.iter().zip(self.world.obstacles()) {
            let mut d = VarDictionary::new();
            d.set("enabled", on);
            match *c {
                Collider::Aabb { min, max } => {
                    d.set("shape", "aabb");
                    d.set("min", Vector2::new(min[0], min[1]));
                    d.set("max", Vector2::new(max[0], max[1]));
                }
                Collider::Circle { center, radius } => {
                    d.set("shape", "circle");
                    d.set("center", Vector2::new(center[0], center[1]));
                    d.set("radius", radius);
                }
                Collider::Capsule { .. } => continue, // runtime walls only; maps reject them
            }
            out.push(&d.to_variant());
        }
        out
    }

    /// Spawn points and source placements for the spawn debug view: {name: Vector2}.
    #[func]
    fn map_spawn_points(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        if let Some(m) = self.world.map() {
            for s in &m.spawn_points {
                d.set(s.name.as_str(), Vector2::new(s.pos.x, s.pos.y));
            }
        }
        d
    }

    /// Navigation debug view for the enemy team's field of `nav_class`:
    /// [cols, rows, cell, then per cell: dir (0..7, 8 none, -1 unwalkable)]. Empty if absent.
    #[func]
    fn debug_flow_field(&self, nav_class: i64) -> PackedInt32Array {
        let mut out = PackedInt32Array::new();
        let enemy = self.pack.team("enemy").unwrap_or(TeamId(1));
        let Some(f) = u8::try_from(nav_class)
            .ok()
            .and_then(|c| self.world.flow_field(enemy, c))
        else {
            return out;
        };
        out.push(f.cols as i32);
        out.push(f.rows as i32);
        out.push(f.cell as i32);
        for (dir, _, walkable) in f.debug_cells() {
            out.push(if walkable { dir as i32 } else { -1 });
        }
        out
    }

    /// Realized pressure on the player: (enemies within `radius`, blocked directions of 8).
    #[func]
    fn player_pressure(&self, radius: f32) -> Vector2i {
        let (near, enc) = workload::pressure_metrics(&self.world, self.player, radius);
        Vector2i::new(near as i32, enc as i32)
    }

    /// Benchmark diagnostics: {nav_rebuilds, nav_rebuild_us_last, nav_rebuild_us_max, nav_rebuild_us_total}.
    #[func]
    fn diagnostics(&self) -> VarDictionary {
        let d = self.world.diagnostics;
        let mut out = VarDictionary::new();
        out.set("nav_rebuilds", d.nav_rebuilds as i64);
        out.set("nav_rebuild_us_last", d.nav_rebuild_us_last);
        out.set("nav_rebuild_us_max", d.nav_rebuild_us_max);
        out.set("nav_rebuild_us_total", d.nav_rebuild_us_total);
        out.set("swaps", d.swaps as i64);
        out
    }

    /// Per-phenomenon presentation styles (index = phenomenon def): colour and shader
    /// pattern kind. Presentation-only.
    #[func]
    fn set_field_styles(&mut self, colors: PackedColorArray, kinds: PackedFloat32Array) {
        self.field_styles = colors
            .as_slice()
            .iter()
            .zip(kinds.as_slice())
            .map(|(c, &k)| multimesh::FieldStyle {
                color: [c.r, c.g, c.b, c.a],
                kind: k,
            })
            .collect();
    }

    /// Interpolated phenomena MultiMesh buffer (transform + colour + custom, 16 floats per
    /// field, stable slot order): one instanced draw for all fields.
    #[func]
    fn field_transform_buffer(&mut self) -> PackedFloat32Array {
        let len = self.world.fields().len() * multimesh::FIELD_STRIDE;
        self.field_transforms.resize(len);
        multimesh::write_field_transforms(
            &self.world,
            self.clock.alpha(),
            &self.field_styles,
            self.field_transforms.as_mut_slice(),
        );
        self.field_transforms.clone()
    }

    /// Phenomena record per live field (FIELD_STRIDE floats each); see snapshot-v9.md.
    #[func]
    fn phenomena_buffer(&mut self) -> PackedFloat32Array {
        snapshot::write_fields(&self.world, &mut self.field_floats);
        PackedFloat32Array::from(self.field_floats.as_slice())
    }

    /// {name, tags (PackedStringArray), radius, lifetime} for a phenomenon def; empty if unknown.
    #[func]
    fn phenomenon_info(&self, def: i64) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(p) = u16::try_from(def).ok().and_then(|i| {
            self.pack
                .phenomenon_def(game_core::phenomena::PhenomenonId(i))
        }) else {
            return d;
        };
        d.set("name", p.name.as_str());
        let mut tags = PackedStringArray::new();
        for (i, t) in self.pack.tags().iter().enumerate() {
            if p.tags.0 & (1 << i) != 0 {
                tags.push(t.as_str());
            }
        }
        d.set("tags", &tags);
        d.set("radius", p.shape.reach());
        d.set("lifetime", p.lifetime as i64);
        d
    }

    /// What the player's Manipulate on `slot` would do now: tap (`aim` zero) or drag.
    /// Keys: verb ("vent"/"draw"), has_source, source_pos, dest. Empty if not a
    /// Manipulate action for the active element.
    #[func]
    fn player_preview_manipulate(&self, slot: i64, aim: Vector2) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(t) = u8::try_from(slot).ok().and_then(|s| {
            self.world
                .preview_manipulate(self.player, SlotId(s), Vec2::new(aim.x, aim.y))
        }) else {
            return d;
        };
        d.set(
            "verb",
            match t.verb {
                game_core::action::Verb::Vent => "vent",
                game_core::action::Verb::Draw => "draw",
                game_core::action::Verb::Fault => "fault",
                game_core::action::Verb::Carry => "carry",
            },
        );
        let src = t.source.and_then(|s| self.world.fields().get(s));
        d.set("has_source", src.is_some());
        if let Some(f) = src {
            d.set("source_pos", Vector2::new(f.pos.x, f.pos.y));
        }
        d.set("dest", Vector2::new(t.dest.x, t.dest.y));
        d
    }

    /// Manipulate selection model for the next world start: 0 = S1 ray then point,
    /// 1 = S2 point then point (M5a comparison setting).
    #[func]
    fn set_manipulate_select(&mut self, mode: i64) {
        self.manipulate_select = mode.clamp(0, 1) as u8;
    }

    /// Player element pair for the next world start (pack element ids, e.g. ["earth",
    /// "air"]); unknown names are skipped; empty restores the archetype default.
    #[func]
    fn set_player_elements(&mut self, names: PackedStringArray) {
        self.player_elements = names
            .as_slice()
            .iter()
            .filter_map(|n| self.pack.element(&n.to_string()))
            .collect();
    }

    /// Selection model of the running world.
    #[func]
    fn manipulate_select(&self) -> i64 {
        self.world.config().manipulate_select as i64
    }

    /// Reaction pass counters: {executed, truncated, dropped, cascade_limited, fields}.
    #[func]
    fn reaction_stats(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        let r = self.world.reaction_counters();
        d.set("executed", r.0 as i64);
        d.set("truncated", r.1 as i64);
        d.set("dropped", r.2 as i64);
        d.set("cascade_limited", r.3 as i64);
        d.set("fields", self.world.fields().len() as i64);
        d
    }

    /// Per-archetype instance colours (index = archetype). Presentation-only.
    #[func]
    fn set_archetype_colors(&mut self, colors: PackedColorArray) {
        self.colors = colors
            .as_slice()
            .iter()
            .map(|c| [c.r, c.g, c.b, c.a])
            .collect();
    }

    #[func]
    fn archetype_count(&self) -> i64 {
        self.pack.archetypes().len() as i64
    }

    /// Bench/test filler: grow or shrink the bouncer population to `n`.
    #[func]
    fn set_bouncer_count(&mut self, n: i64) {
        let n = n.max(0) as usize;
        let bouncer = self
            .pack
            .archetype("bouncer")
            .expect("pack defines bouncer");
        self.bouncers.retain(|&id| self.world.entity(id).is_some()); // drop killed ones
        while self.bouncers.len() > n {
            let id = self.bouncers.pop().unwrap();
            self.world.despawn(id);
        }
        while self.bouncers.len() < n {
            let id = self.world.spawn_random(bouncer);
            self.bouncers.push(id);
        }
    }

    /// Player move intent, applied at the next simulated tick.
    #[func]
    fn submit_move(&mut self, dir: Vector2) {
        self.submit(self.player, CommandKind::Move { x: dir.x, y: dir.y });
    }

    /// Press an action slot for the player. `aim` zero = contextual auto-aim; non-zero =
    /// manual direction (the core applies aim assist). Invalid slots are ignored by the core.
    #[func]
    fn submit_slot_press(&mut self, slot: i64, aim: Vector2) {
        let Ok(slot) = u8::try_from(slot) else {
            return;
        };
        self.submit(
            self.player,
            CommandKind::SlotPress {
                slot: SlotId(slot),
                aim_x: aim.x,
                aim_y: aim.y,
            },
        );
    }

    #[func]
    fn submit_slot_release(&mut self, slot: i64) {
        let Ok(slot) = u8::try_from(slot) else {
            return;
        };
        self.submit(self.player, CommandKind::SlotRelease { slot: SlotId(slot) });
    }

    /// Manual aim while a slot is held (drag). Re-aims that slot's action during windup.
    /// For point-aim actions the vector length (<= 1) is the fraction of the action's range.
    #[func]
    fn submit_slot_aim(&mut self, slot: i64, aim: Vector2) {
        let Ok(slot) = u8::try_from(slot) else {
            return;
        };
        self.submit(
            self.player,
            CommandKind::SlotAim {
                slot: SlotId(slot),
                aim_x: aim.x,
                aim_y: aim.y,
            },
        );
    }

    /// Swap to the next carried element.
    #[func]
    fn submit_cycle_element(&mut self) {
        self.submit(self.player, CommandKind::CycleElement);
    }

    /// Claim orb `serial`, giving up the element at loadout index `replace`. The core
    /// refuses anything the player may not do.
    #[func]
    fn submit_accept_offer(&mut self, serial: i64, replace: i64) {
        let (Ok(serial), Ok(replace)) = (u32::try_from(serial), u8::try_from(replace)) else {
            return;
        };
        self.submit(self.player, CommandKind::AcceptOffer { serial, replace });
    }

    /// Live element orbs, `OFFER_STRIDE` floats each; see docs/contracts/snapshot-v9.md.
    #[func]
    fn offers_buffer(&mut self) -> PackedFloat32Array {
        snapshot::write_offers(&self.world, &mut self.offer_floats);
        PackedFloat32Array::from(self.offer_floats.as_slice())
    }

    /// The orb the player may claim now: {serial, element}; empty if none.
    #[func]
    fn player_offer(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        if let Some(o) = self.world.eligible_offer(self.player) {
            d.set("serial", o.serial as i64);
            d.set("element", &self.element_name(o.element.0 as i64));
        }
        d
    }

    /// Element id (pack index) -> name; empty if unknown.
    #[func]
    fn element_name(&self, i: i64) -> GString {
        usize::try_from(i)
            .ok()
            .and_then(|i| self.pack.elements().get(i))
            .map_or_else(GString::new, |s| GString::from(s.as_str()))
    }

    /// The element a special enemy of this archetype drops; empty for everyone else.
    #[func]
    fn archetype_offer(&self, i: i64) -> GString {
        let element = u16::try_from(i)
            .ok()
            .and_then(|i| self.pack.archetype_def(ArchetypeId(i)))
            .and_then(|a| a.offers_element);
        element.map_or_else(GString::new, |e| self.element_name(e.0 as i64))
    }

    /// One button for melee, ranged and heavy (on), or a slot for each (off). Applies on the
    /// next tick and stays for later worlds.
    #[func]
    fn set_simple_attack(&mut self, on: bool) {
        self.simple_attack = on;
        self.submit(self.player, CommandKind::SetSimpleAttack { on });
    }

    /// The player's current setting; without a player, the one the next player gets.
    #[func]
    fn simple_attack(&self) -> bool {
        self.world
            .entity(self.player)
            .and_then(|e| e.actions.as_ref())
            .map_or(self.simple_attack, |a| a.simple_attack)
    }

    /// Hold mode for the next world start: 0 = heavy, 1 = repeat.
    #[func]
    fn set_strike_hold(&mut self, mode: i64) {
        self.strike_hold = mode.clamp(0, 1) as u8;
    }

    #[func]
    fn strike_hold(&self) -> i64 {
        self.world.config().strike_hold as i64
    }

    /// Targeting indicator: what a tap on `slot` would aim at now (same resolver as real
    /// starts). Keys: aim (Vector2), reach (float), has_target (bool), target_pos (Vector2).
    #[func]
    fn player_preview_aim(&self, slot: i64) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(r) = u8::try_from(slot)
            .ok()
            .and_then(|s| self.world.preview_aim(self.player, SlotId(s)))
        else {
            return d;
        };
        d.set("aim", Vector2::new(r.aim.x, r.aim.y));
        d.set("reach", r.reach);
        let target = r.target.and_then(|t| self.world.entity(t));
        d.set("has_target", target.is_some());
        if let Some(t) = target {
            d.set("target_pos", Vector2::new(t.pos.x, t.pos.y));
        }
        d
    }

    /// Equip spell `action` (an action name) on the player's spell slot `slot` (control,
    /// manipulate or ultimate), now and in every later world. False when either is unknown.
    #[func]
    fn set_player_spell(&mut self, slot: i64, action: GString) -> bool {
        let spell_slots = ["control", "manipulate", "ultimate"].map(|n| self.pack.slot(n));
        let slot = u8::try_from(slot)
            .ok()
            .map(SlotId)
            .filter(|s| spell_slots.contains(&Some(*s)));
        let (Some(slot), Some(action)) = (slot, self.pack.action(&action.to_string())) else {
            return false;
        };
        self.player_spells.retain(|(s, _)| *s != slot);
        self.player_spells.push((slot, action));
        self.submit(self.player, CommandKind::EquipSpell { slot, action });
        true
    }

    /// A spell's card in the dev Spell book (M6.5c): {aim: "point"|"enemy"|"movement",
    /// cooldown (ticks), charge (held, cast on release)}. Empty for an unknown action.
    #[func]
    fn spell_info(&self, name: GString) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(def) = self
            .pack
            .action(&name.to_string())
            .and_then(|id| self.pack.action_def(id))
        else {
            return d;
        };
        d.set(
            "aim",
            match def.aim {
                game_core::action::AimMode::Enemy => "enemy",
                game_core::action::AimMode::Point => "point",
                game_core::action::AimMode::Movement => "movement",
            },
        );
        d.set("cooldown", def.cooldown as i64);
        d.set("charge", def.charge.is_some());
        d
    }

    /// Whether the player's action on `slot` is a charge (held to power up, cast on
    /// release), so the pad can press on touch-down.
    #[func]
    fn player_slot_charges(&self, slot: i64) -> bool {
        u8::try_from(slot)
            .ok()
            .and_then(|s| self.world.slot_variant(self.player, SlotId(s)))
            .and_then(|a| self.pack.action_def(a))
            .is_some_and(|d| d.charge.is_some())
    }

    /// The player's action id for `slot` (-1 = none), for slot-level indicators.
    #[func]
    fn player_slot_action(&self, slot: i64) -> i64 {
        // The active element's variant, so aim previews match what a press would start.
        u8::try_from(slot)
            .ok()
            .and_then(|s| self.world.slot_variant(self.player, SlotId(s)))
            .map_or(-1, |a| a.0 as i64)
    }

    /// Player's carried element names (loadout order) and active index (-1 = none).
    #[func]
    fn player_elements(&self) -> PackedStringArray {
        let mut out = PackedStringArray::new();
        if let Some(l) = self
            .world
            .entity(self.player)
            .and_then(|e| e.loadout.as_ref())
        {
            for el in l.elements() {
                let name = self
                    .pack
                    .elements()
                    .get(el.0 as usize)
                    .map_or("", |s| s.as_str());
                out.push(name);
            }
        }
        out
    }

    #[func]
    fn player_active_element(&self) -> i64 {
        self.world
            .entity(self.player)
            .and_then(|e| e.loadout.as_ref())
            .filter(|l| !l.elements().is_empty())
            .map_or(-1, |l| l.active_index() as i64)
    }

    /// Drop held slots, the input buffer and move intent (app pause/resume, focus loss).
    #[func]
    fn submit_clear_input(&mut self) {
        self.submit(self.player, CommandKind::ClearInput);
    }

    #[func]
    fn slot_count(&self) -> i64 {
        self.pack.slots().len() as i64
    }

    #[func]
    fn slot_name(&self, slot: i64) -> GString {
        self.pack
            .slots()
            .get(slot as usize)
            .map_or(GString::new(), |s| GString::from(s.as_str()))
    }

    #[func]
    fn action_name(&self, action: i64) -> GString {
        self.pack
            .actions()
            .get(action as usize)
            .map_or(GString::new(), |a| GString::from(a.name.as_str()))
    }

    /// Presentation geometry for an action: {aim_mode, windup, active, damage?, shape?,
    /// offset?, radius?, range?, angle_deg?, hitstop, knockback, lunge_dist, lunge_from}.
    /// Empty if unknown.
    #[func]
    fn action_hitbox(&self, action: i64) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(def) = u16::try_from(action)
            .ok()
            .and_then(|a| self.pack.action_def(game_core::ActionId(a)))
        else {
            return d;
        };
        d.set(
            "aim_mode",
            match def.aim {
                game_core::action::AimMode::Enemy => "enemy",
                game_core::action::AimMode::Point => "point",
                game_core::action::AimMode::Movement => "movement",
            },
        );
        d.set("point_range", def.point_range);
        d.set("windup", def.windup as i64);
        d.set("active", def.active as i64);
        d.set("recovery", def.recovery as i64);
        d.set("lunge_ticks", def.movement.lunge_ticks as i64);
        d.set("channel", def.channel.is_some());
        d.set("hitstop", def.on_hit.hitstop as i64);
        d.set("knockback", def.on_hit.knockback);
        // Distance a lunge covers (directional telegraph for committed lunges).
        d.set(
            "lunge_dist",
            def.movement.lunge_speed * def.movement.lunge_ticks as f32 * game_core::DT,
        );
        d.set("lunge_from", def.movement.lunge_from as i64);
        d.set("ultimate", def.meter_cost > 0.0);
        // What the action's first output creates, for the drag preview (R51-C02).
        if let Some(o) = def.outputs.first() {
            if let Some(p) = self.pack.phenomenon_def(o.phenomenon) {
                d.set("preview_offset", o.offset);
                match p.shape {
                    game_core::phenomena::Shape::Circle { radius } => {
                        d.set("preview_radius", radius);
                    }
                    game_core::phenomena::Shape::Line { length, width } => {
                        d.set(
                            "preview_at_aim_point",
                            o.at == game_core::action::OutputWhere::AimPoint,
                        );
                        d.set("preview_length", length);
                        d.set("preview_width", width);
                        d.set("preview_turn", o.turn); // radians from the aim
                    }
                }
                // An emitter whose bursts march outward (eruptions): how far they go.
                let reach = p
                    .emit
                    .iter()
                    .filter_map(|e| e.burst.map(|b| (e, b)))
                    .flat_map(|(e, b)| e.at.iter().map(move |at| at.x + b.radius))
                    .fold(0.0f32, f32::max);
                if reach > 0.0 {
                    d.set("preview_reach", reach);
                }
            }
        }
        let hb = def.hitbox;
        if let Some(h) = hb {
            d.set("damage", h.damage() as i64);
        }
        match hb {
            // Progressive fields (R51-C01) default to the static value, so presentation can
            // always lerp: feedback.gd geometry_at mirrors Hitbox::at.
            Some(game_core::action::Hitbox::Circle {
                offset,
                radius,
                offset_to,
                radius_from,
                ..
            }) => {
                d.set("shape", "circle");
                d.set("offset", offset);
                d.set("radius", radius);
                d.set("offset_to", offset_to.unwrap_or(offset));
                d.set("radius_from", radius_from.unwrap_or(radius));
            }
            Some(game_core::action::Hitbox::Arc {
                range,
                angle_deg,
                range_from,
                band,
                sweep_deg,
                ..
            }) => {
                d.set("shape", "arc");
                d.set("range", range);
                d.set("angle_deg", angle_deg);
                d.set("range_from", range_from.unwrap_or(range));
                d.set("band", band);
                d.set("sweep_deg", sweep_deg);
            }
            None => {}
        }
        d
    }

    /// UI: ticks until the player's action for `slot` is off cooldown (0 = ready).
    #[func]
    fn player_slot_cooldown(&self, slot: i64) -> i64 {
        u8::try_from(slot).map_or(0, |s| {
            self.world.slot_cooldown(self.player, SlotId(s)) as i64
        })
    }

    /// Presentation: ticks the player's current action has spent held on its channel tick
    /// (the core's `ct`; the action tick stays pinned meanwhile). Frozen by hitstop and pause like
    /// the action tick; 0 with no action or no channel.
    #[func]
    fn player_channel_ticks(&self) -> i64 {
        self.world
            .entity(self.player)
            .and_then(|e| e.actions.as_ref())
            .and_then(|st| st.current.as_ref())
            .map_or(0, |c| c.ct as i64)
    }

    /// UI: player's ultimate meter fraction (0..1).
    #[func]
    fn player_meter_fraction(&self) -> f64 {
        let max = self.pack.rules().meter_max as f64;
        self.world
            .entity(self.player)
            .and_then(|e| e.actions.as_ref())
            .map_or(0.0, |st| st.meter as f64 / max)
    }

    /// Feed real frame time; runs 0..=max_catchup fixed ticks. Returns ticks run.
    #[func]
    fn advance(&mut self, delta: f64) -> i64 {
        let t = Instant::now();
        let n = self.clock.advance(delta);
        for _ in 0..n {
            if let Some(wl) = self.workload {
                workload::maintain(&mut self.world, wl);
                let tick = self.world.tick();
                workload::player_commands(
                    &self.pack,
                    wl,
                    tick,
                    self.player,
                    &mut self.workload_cmds,
                );
                for c in &self.workload_cmds {
                    self.world.submit(*c);
                }
            }
            let tick_start = Instant::now();
            self.world.step();
            if self.tick_us.len() < MAX_TICK_SAMPLES {
                self.tick_us.push(tick_start.elapsed().as_secs_f32() * 1e6);
            }
            if self.workload.is_none() {
                let (near, enc) = workload::pressure_metrics(&self.world, self.player, 60.0);
                let committed = workload::committed_attacks(&self.world);
                for (m, v) in self.run_max.iter_mut().zip([near, enc, committed]) {
                    *m = (*m).max(v);
                }
            }
        }
        self.last_step_usec = t.elapsed().as_secs_f64() * 1e6;
        n as i64
    }

    /// Individual simulation tick durations since `reset_tick_stats`:
    /// {samples, p50_us, p99_us, max_us, over_4ms, dropped_ticks (dropped by the clock's
    /// catch-up cap since this world started)}.
    #[func]
    fn tick_stats(&self) -> VarDictionary {
        let mut s = self.tick_us.clone();
        s.sort_by(f32::total_cmp);
        let pct = |q: f32| {
            s.get(((s.len().max(1) - 1) as f32 * q) as usize)
                .copied()
                .unwrap_or(0.0)
        };
        let mut d = VarDictionary::new();
        d.set("samples", s.len() as i64);
        d.set("p50_us", pct(0.5));
        d.set("p99_us", pct(0.99));
        d.set("max_us", pct(1.0));
        d.set("over_4ms", s.iter().filter(|&&t| t > 4000.0).count() as i64);
        d.set("dropped_ticks", self.clock.dropped_ticks() as i64);
        d
    }

    /// Tick-sampled run maxima since the world started: {max_near60, max_enclosure,
    /// max_committed}. Not sampled during benchmark workloads.
    #[func]
    fn run_stats(&self) -> VarDictionary {
        let mut d = VarDictionary::new();
        d.set("max_near60", self.run_max[0] as i64);
        d.set("max_enclosure", self.run_max[1] as i64);
        d.set("max_committed", self.run_max[2] as i64);
        d
    }

    #[func]
    fn reset_tick_stats(&mut self) {
        self.tick_us.clear();
    }

    /// Pausing or resuming also clears the player's transient input (held slots, input
    /// buffer, move intent) so nothing fires or keeps moving from before the pause.
    #[func]
    fn set_paused(&mut self, paused: bool) {
        self.clock.set_paused(paused);
        self.submit(self.player, CommandKind::ClearInput);
    }

    /// Interpolated MultiMesh 2D transforms for all live entities (stable slot order).
    #[func]
    fn transform_buffer(&mut self) -> PackedFloat32Array {
        let len = self.world.entities().len() * multimesh::STRIDE;
        self.transforms.resize(len);
        multimesh::write_transforms(
            &self.world,
            self.clock.alpha(),
            &self.colors,
            self.transforms.as_mut_slice(),
        );
        self.transforms.clone()
    }

    /// Int record per entity (12 ints); see docs/contracts/snapshot-v9.md.
    #[func]
    fn entity_ints(&mut self) -> PackedInt32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedInt32Array::from(self.ints.as_slice())
    }

    /// Float record per entity (11 floats); see docs/contracts/snapshot-v9.md.
    #[func]
    fn entity_floats(&mut self) -> PackedFloat32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedFloat32Array::from(self.floats.as_slice())
    }

    /// Events since the last call: 8 ints per event; see docs/contracts/snapshot-v9.md.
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

    /// The player's (index, generation), matching snapshot records and event ids.
    #[func]
    fn player_id(&self) -> Vector2i {
        Vector2i::new(self.player.index as i32, self.player.generation as i32)
    }

    #[func]
    fn player_alive(&self) -> bool {
        self.world.entity(self.player).is_some()
    }

    /// Interpolated player position, matching transform_buffer(); zero if the player is gone.
    #[func]
    fn player_position(&self) -> Vector2 {
        match self.world.entity(self.player) {
            Some(e) => {
                let p = e.render_pos(self.clock.alpha());
                Vector2::new(p.x, p.y)
            }
            None => Vector2::ZERO,
        }
    }

    /// Debug-view lookups (ids in snapshots/events -> pack names).
    #[func]
    fn archetype_name(&self, index: i64) -> GString {
        self.pack
            .archetypes()
            .get(index as usize)
            .map_or(GString::new(), |a| GString::from(a.name.as_str()))
    }

    #[func]
    fn team_name(&self, index: i64) -> GString {
        self.pack
            .teams()
            .get(index as usize)
            .map_or(GString::new(), |t| GString::from(t.as_str()))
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

/// Dev cheats, compiled only with the `debug-commands` feature: production builds contain
/// no spawn/damage/grant/modify entry points at all (requirements rule 9). Each call is
/// queued as a core command, so it is replayable and validated like any other input.
///
/// Return values report **submission acceptance only** (well-formed and queued), not
/// successful execution: when the command runs, the core may still reject or no-op it
/// (dead actor, full loadout, team filter, invalid modifier).
#[cfg(feature = "debug-commands")]
#[godot_api(secondary)]
impl Sim {
    /// Queue a spawn of an archetype (by pack id) for the next tick. False if the id is unknown.
    #[func]
    fn debug_spawn(&mut self, archetype: GString, pos: Vector2) -> bool {
        let Some(a) = self.pack.archetype(&archetype.to_string()) else {
            return false;
        };
        self.submit(
            EntityId::NONE,
            CommandKind::Spawn {
                archetype: a,
                x: pos.x,
                y: pos.y,
            },
        );
        true
    }

    /// Queue a Damage command from the player to every entity within `radius`.
    /// Returns how many commands were queued (the team filter applies when they execute).
    #[func]
    fn debug_pulse(&mut self, radius: f32, amount: i64) -> i64 {
        let Some(p) = self.world.entity(self.player).map(|e| e.pos) else {
            return 0;
        };
        let mut targets = Vec::new();
        self.world.query_radius(p, radius, &mut targets);
        for &t in &targets {
            self.submit(
                self.player,
                CommandKind::Damage {
                    target: t,
                    amount: amount.clamp(0, i32::MAX as i64) as i32,
                },
            );
        }
        targets.len() as i64
    }

    /// Queue granting an element (by pack id) to the player. False if the id is unknown.
    #[func]
    fn debug_grant_element(&mut self, element: GString) -> bool {
        let Some(e) = self.pack.element(&element.to_string()) else {
            return false;
        };
        self.submit(self.player, CommandKind::GrantElement { element: e });
        true
    }

    /// Queue a stat modifier for the player (`mul` false = additive). False if the stat name
    /// is unknown; bounds and finiteness are validated by the core when it executes.
    #[func]
    fn debug_add_modifier(&mut self, stat: GString, mul: bool, value: f32, source: i64) -> bool {
        use game_core::{ModOp, Modifier, StatId};
        let Some(stat) = StatId::from_name(&stat.to_string()) else {
            return false;
        };
        let op = if mul { ModOp::Mul } else { ModOp::Add };
        self.submit(
            self.player,
            CommandKind::AddModifier {
                modifier: Modifier {
                    stat,
                    op,
                    value,
                    source: source as u32,
                },
            },
        );
        true
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn shipped_pack_is_valid_and_has_bridge_archetypes() {
        let pack = Pack::from_json(PACK_JSON).unwrap_or_else(|e| panic!("{e}"));
        for a in [
            "player",
            "bouncer",
            "dummy",
            "bench_player",
            "swarm",
            "rusher",
        ] {
            assert!(pack.archetype(a).is_some(), "shipped pack lacks {a}");
        }
        for e in ["small_swarm", "swarm_rusher", "lanes", "dense"] {
            assert!(
                pack.encounter(e).is_some(),
                "shipped pack lacks fixture {e}"
            );
        }
        for p in ["default", "harder"] {
            assert!(
                pack.pressure(p).is_some(),
                "shipped pack lacks pressure {p}"
            );
        }
        for wl in workload::WORKLOADS {
            assert!(
                pack.encounter(wl.encounter).is_some(),
                "workload {} encounter",
                wl.name
            );
        }
        // M5a: the player starts with Fire (active) and Water in every build flavour;
        // the benchmark player carries none, keeping M4 workloads unchanged.
        let player = pack
            .archetype_def(pack.archetype("player").unwrap())
            .unwrap();
        let names: Vec<&str> = player
            .elements
            .iter()
            .map(|e| pack.elements()[e.0 as usize].as_str())
            .collect();
        assert_eq!(names, ["fire", "water"]);
        let bench = pack
            .archetype_def(pack.archetype("bench_player").unwrap())
            .unwrap();
        assert!(bench.elements.is_empty());
        assert!(pack.encounter("magic_lab").is_some() && pack.archetype("bulwark").is_some());
    }
}
