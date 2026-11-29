//! Godot-specific presentation adapter: core entity state -> MultiMesh 2D transform buffer.
//! Kept out of game-core so the core contract stays renderer-independent.

use game_core::World;

/// Godot MultiMesh TRANSFORM_2D + colors layout: [xx, yx, 0, ox, xy, yy, 0, oy, r, g, b, a].
pub const STRIDE: usize = 12;

/// Interpolated transforms in stable slot order (matches contract buffers), rotated by
/// facing and scaled so a 1x1 quad spans the entity diameter, plus a per-archetype colour
/// from the presentation's table (white when missing). `out.len()` must be live * STRIDE.
pub fn write_transforms(world: &World, alpha: f32, colors: &[[f32; 4]], out: &mut [f32]) {
    assert_eq!(out.len(), world.entities().len() * STRIDE);
    let (chunks, _) = out.as_chunks_mut::<STRIDE>();
    for (chunk, (_, e)) in chunks.iter_mut().zip(world.entities().iter()) {
        let p = e.render_pos(alpha);
        let s = e.radius() * 2.0;
        let (sin, cos) = e.facing.sin_cos();
        let [r, g, b, a] = colors
            .get(e.archetype.0 as usize)
            .copied()
            .unwrap_or([1.0; 4]);
        *chunk = [
            cos * s,
            -sin * s,
            0.0,
            p.x,
            sin * s,
            cos * s,
            0.0,
            p.y,
            r,
            g,
            b,
            a,
        ];
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use game_core::testing::{archetype, test_world};

    #[test]
    fn interpolates_rotates_and_scales() {
        let mut w = test_world();
        let b = archetype(&w, "bouncer");
        for _ in 0..5 {
            w.spawn_random(b);
        }
        w.step();
        let n = w.entities().len();
        let mut t = vec![0.0; n * STRIDE];
        let (_, e) = w.entities().iter().nth(2).unwrap();
        let o = 2 * STRIDE;

        write_transforms(&w, 0.0, &[], &mut t);
        assert_eq!((t[o + 3], t[o + 7]), (e.prev_pos.x, e.prev_pos.y));
        assert_eq!(&t[o + 8..o + 12], &[1.0; 4], "default colour");
        let colors = [[0.5, 0.25, 0.125, 1.0]; 8];
        write_transforms(&w, 1.0, &colors, &mut t);
        assert_eq!(t[o + 9], 0.25);
        assert_eq!((t[o + 3], t[o + 7]), (e.pos.x, e.pos.y));
        // Basis columns are the facing direction scaled to the diameter.
        let s = e.radius() * 2.0;
        assert!((t[o] - e.facing.cos() * s).abs() < 1e-4);
        assert!((t[o + 4] - e.facing.sin() * s).abs() < 1e-4);
    }
}
