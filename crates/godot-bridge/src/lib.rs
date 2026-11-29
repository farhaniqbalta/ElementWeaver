//! Godot integration layer (GDExtension). Thin, batched wrapper over game-core.
//! Snapshot layout: docs/contracts/snapshot-v2.md. Pack schema: docs/contracts/gameplay-pack-v1.md.

mod multimesh;

use game_core::snapshot;
use game_core::{Clock, Command, CommandKind, EntityId, Event, Pack, Vec2, World, WorldConfig};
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
        let len = self.world.entities().len() * multimesh::STRIDE;
        self.transforms.resize(len);
        multimesh::write_transforms(
            &self.world,
            self.clock.alpha(),
            self.transforms.as_mut_slice(),
        );
        self.transforms.clone()
    }

    /// Contract v2 int record per entity: [index, generation, archetype, team, health, max_health].
    #[func]
    fn entity_ints(&mut self) -> PackedInt32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedInt32Array::from(self.ints.as_slice())
    }

    /// Contract v2 float record per entity: [x, y, prev_x, prev_y, vx, vy, facing, radius].
    #[func]
    fn entity_floats(&mut self) -> PackedFloat32Array {
        snapshot::write_entities(&self.world, &mut self.ints, &mut self.floats);
        PackedFloat32Array::from(self.floats.as_slice())
    }

    /// Events since the last call, contract v2: 8 ints per event.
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
