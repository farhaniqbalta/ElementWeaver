//! Snapshot/event contract v1: flat, batched buffers for presentation consumers.
//! Layout is documented in docs/contracts/snapshot-v1.md; bump CONTRACT_VERSION on change.
//! All buffers list live entities in the same stable slot order.

use crate::entity::Kind;
use crate::world::{Event, World};

pub const CONTRACT_VERSION: u32 = 1;
/// [index, generation, kind, flags(reserved=0)]
pub const INT_STRIDE: usize = 4;
/// [x, y, prev_x, prev_y, vx, vy, facing, radius]
pub const FLOAT_STRIDE: usize = 8;
/// Godot MultiMesh 2D transform: [xx, yx, 0, ox, xy, yy, 0, oy]
pub const TRANSFORM_STRIDE: usize = 8;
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

/// Interpolated (prev -> current by `alpha`) transforms, rotated by facing and
/// scaled so a unit quad spans the entity diameter. `out.len()` must be live * stride.
pub fn write_transforms(world: &World, alpha: f32, out: &mut [f32]) {
    assert_eq!(out.len(), world.entities().len() * TRANSFORM_STRIDE);
    let (chunks, _) = out.as_chunks_mut::<TRANSFORM_STRIDE>();
    for (chunk, (_, e)) in chunks.iter_mut().zip(world.entities().iter()) {
        let p = e.prev_pos.lerp(e.pos, alpha);
        let s = e.radius * 2.0;
        let (sin, cos) = e.facing.sin_cos();
        chunk.copy_from_slice(&[cos * s, -sin * s, 0.0, p.x, sin * s, cos * s, 0.0, p.y]);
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
    fn buffers_align_and_interpolate() {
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

        let mut t = vec![0.0; n * TRANSFORM_STRIDE];
        write_transforms(&w, 0.0, &mut t);
        assert_eq!((t[3], t[7]), (floats[2], floats[3])); // alpha 0 = prev
        write_transforms(&w, 1.0, &mut t);
        assert_eq!((t[3], t[7]), (floats[0], floats[1])); // alpha 1 = current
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
