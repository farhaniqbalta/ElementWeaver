//! Authoritative gameplay simulation. No Godot or asset dependencies.

pub mod clock;
pub mod command;
pub mod entity;
pub mod rng;
pub mod snapshot;
pub mod spatial;
pub mod vec2;
pub mod world;

pub use clock::{Clock, DT, TICK_HZ};
pub use command::{Command, CommandKind};
pub use entity::{Entity, EntityId, Kind};
pub use vec2::Vec2;
pub use world::{Event, World, WorldConfig};
