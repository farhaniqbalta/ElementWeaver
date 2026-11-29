//! Snapshot/event contract v1: flat, batched buffers for presentation consumers.
//! Layout is documented in docs/contracts/snapshot-v1.md; bump CONTRACT_VERSION on change.
//! All buffers list live entities in the same stable slot order.
//! Renderer-independent: renderer-specific layouts (e.g. Godot MultiMesh) live in the bridge.

use crate::entity::Kind;
use crate::world::{Event, World};

pub const CONTRACT_VERSION: u32 = 1;
/// [index, generation, kind, flags(reserved=0)]
pub const INT_STRIDE: usize = 4;
/// [x, y, prev_x, prev_y, vx, vy, facing, radius]
pub const FLOAT_STRIDE: usize = 8;
/// [type(0=spawned,1=despawned), index, generation, kind]
pub const EVENT_STRIDE: usize = 4;

pub fn write_entities(world: &World, ints: &mut Vec<i32>, floats: &mut Vec<f32>) {
    ints.clear();
    floats.clear();
    for (id, e) in world.entities().iter() {
        ints.extend_from_slice(&[id.index as i32, id.generation as i32, e.kind as i32, 0]);
        floats.extend_from_slice(&[
            e.pos.x,
            e.pos.y,
            e.prev_pos.x,
            e.prev_pos.y,
            e.vel.x,
            e.vel.y,
            e.facing,
            e.radius,
        ]);
    }
}

pub fn encode_events(events: &[Event], out: &mut Vec<i32>) {
    out.clear();
    for ev in events {
        let (t, id, kind): (i32, _, Kind) = match *ev {
            Event::Spawned { id, kind } => (0, id, kind),
            Event::Despawned { id, kind } => (1, id, kind),
        };
        out.extend_from_slice(&[t, id.index as i32, id.generation as i32, kind as i32]);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::world::WorldConfig;

    #[test]
    fn buffers_align() {
        let mut w = World::new(WorldConfig::default());
        for _ in 0..5 {
            w.spawn_random_bouncer();
        }
        w.step();
        let (mut ints, mut floats) = (Vec::new(), Vec::new());
        write_entities(&w, &mut ints, &mut floats);
        let n = w.entities().len();
        assert_eq!(ints.len(), n * INT_STRIDE);
        assert_eq!(floats.len(), n * FLOAT_STRIDE);
        let (_, e) = w.entities().iter().nth(1).unwrap();
        assert_eq!(&floats[8..10], &[e.pos.x, e.pos.y]);
        assert_eq!(&ints[4..8], &[1, 0, Kind::Bouncer as i32, 0]);
    }

    #[test]
    fn events_encode() {
        let mut w = World::new(WorldConfig::default());
        let id = w.spawn_random_bouncer();
        w.despawn(id);
        let mut ev = Vec::new();
        w.drain_events(&mut ev);
        let mut out = Vec::new();
        encode_events(&ev, &mut out);
        assert_eq!(out.len(), 3 * EVENT_STRIDE);
        assert_eq!(
            &out[8..12],
            &[
                1,
                id.index as i32,
                id.generation as i32,
                Kind::Bouncer as i32
            ]
        );
    }
}
