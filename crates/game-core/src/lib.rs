//! Authoritative gameplay simulation. No Godot or asset dependencies.

pub mod action;
pub mod ai;
pub mod brain;
pub mod clock;
pub mod command;
pub mod encounter;
pub mod entity;
pub mod field;
pub mod loadout;
pub mod manipulate;
pub mod map;
pub mod nav;
pub mod offer;
pub mod pack;
pub mod phenomena;
pub mod reaction;
pub mod rng;
pub mod snapshot;
pub mod spatial;
pub mod spawner;
pub mod stats;
pub mod testing;
pub mod vec2;
pub mod workload;
pub mod world;

pub use action::{ActionId, Phase, SlotId};
pub use clock::{Clock, DT, TICK_HZ};
pub use command::{Command, CommandKind};
pub use entity::{Brain, Entity, EntityId, Motion};
pub use pack::{ArchetypeId, ElementId, Pack, PackError, TeamId};
pub use stats::{ModOp, Modifier, StatId};
pub use vec2::Vec2;
pub use world::{Event, Hit, ResolvedAim, World, WorldConfig};
