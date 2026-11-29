//! Godot integration layer (GDExtension). Thin, batched wrapper over game-core.
//! Snapshot layout: docs/contracts/snapshot-v4.md. Pack schema: docs/contracts/gameplay-pack-v2.md.

mod multimesh;

use game_core::snapshot;
use game_core::{
    Clock, Command, CommandKind, EntityId, Event, Pack, SlotId, Vec2, World, WorldConfig,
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
}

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
        };
        sim.spawn_player();
        sim
    }
}

impl Sim {
    fn spawn_player(&mut self) {
        let c = self.world.config();
        let center = Vec2::new(c.width / 2.0, c.height / 2.0);
        let player = self.pack.archetype("player").expect("pack defines player");
        self.player = self.world.spawn_actor(player, center);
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

    /// shortcut: arena = viewport size; map data defines the arena from M4.
    #[func]
    fn setup(&mut self, size: Vector2, seed: i64) {
        self.world = World::new(
            WorldConfig {
                width: size.x,
                height: size.y,
                seed: seed as u32,
                ..Default::default()
            },
            self.pack.clone(),
        );
        self.clock = Clock::default();
        self.bouncers.clear();
        self.spawn_player();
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

    /// Prototype element switch for touch ergonomics (M6 adds swap rules and costs).
    #[func]
    fn submit_select_element(&mut self, index: i64) {
        let Ok(index) = u8::try_from(index) else {
            return;
        };
        self.submit(self.player, CommandKind::SelectElement { index });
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

    /// The player's base action id for `slot` (-1 = none), for slot-level indicators.
    #[func]
    fn player_slot_action(&self, slot: i64) -> i64 {
        self.world
            .entity(self.player)
            .and_then(|e| self.pack.archetype_def(e.archetype))
            .and_then(|a| a.slots.get(slot as usize).copied().flatten())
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
    /// offset?, radius?, range?, angle_deg?, hitstop, knockback}. Empty if unknown.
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
        d.set("hitstop", def.on_hit.hitstop as i64);
        d.set("knockback", def.on_hit.knockback);
        let hb = def.hitbox;
        if let Some(h) = hb {
            d.set("damage", h.damage() as i64);
        }
        match hb {
            Some(game_core::action::Hitbox::Circle { offset, radius, .. }) => {
                d.set("shape", "circle");
                d.set("offset", offset);
                d.set("radius", radius);
            }
            Some(game_core::action::Hitbox::Arc {
                range, angle_deg, ..
            }) => {
                d.set("shape", "arc");
                d.set("range", range);
                d.set("angle_deg", angle_deg);
            }
            None => {}
        }
        d
    }

    /// UI: ticks until the player's base action for `slot` is off cooldown (0 = ready).
    #[func]
    fn player_slot_cooldown(&self, slot: i64) -> i64 {
        let Some(e) = self.world.entity(self.player) else {
            return 0;
        };
        let base = self
            .pack
            .archetype_def(e.archetype)
            .and_then(|a| a.slots.get(slot as usize).copied().flatten());
        match (base, e.actions.as_ref()) {
            (Some(a), Some(st)) => st.ready_at(a).saturating_sub(self.world.tick()) as i64,
            _ => 0,
        }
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
            self.world.step();
        }
        self.last_step_usec = t.elapsed().as_secs_f64() * 1e6;
        n as i64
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
            self.transforms.as_mut_slice(),
        );
        self.transforms.clone()
    }

    /// Contract v4 int record per entity (12 ints); see docs/contracts/snapshot-v4.md.
    #[func]
    fn entity_ints(&mut self) -> PackedInt32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedInt32Array::from(self.ints.as_slice())
    }

    /// Contract v4 float record per entity (11 floats); see docs/contracts/snapshot-v4.md.
    #[func]
    fn entity_floats(&mut self) -> PackedFloat32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedFloat32Array::from(self.floats.as_slice())
    }

    /// Events since the last call, contract v4: 8 ints per event.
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
        for a in ["player", "bouncer", "dummy"] {
            assert!(pack.archetype(a).is_some(), "shipped pack lacks {a}");
        }
    }
}
