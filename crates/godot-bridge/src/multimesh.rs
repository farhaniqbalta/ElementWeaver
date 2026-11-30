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

/// Phenomena MultiMesh layout: 2D transform + colour + custom data
/// [xx, yx, 0, ox, xy, yy, 0, oy, r, g, b, a, kind, fade, drawing, 0].
pub const FIELD_STRIDE: usize = 16;

/// Per-phenomenon presentation style from the visual layer: colour and pattern kind
/// (shader-defined, e.g. 0 hot edge, 1 wet ripple, 2 steam puffs). Presentation-only.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct FieldStyle {
    pub color: [f32; 4],
    pub kind: f32,
}

/// Interpolated, unrotated field quads scaled to the field diameter, in stable slot
/// order. `fade` ramps down over the last 60 ticks of a field's life.
pub fn write_field_transforms(world: &World, alpha: f32, styles: &[FieldStyle], out: &mut [f32]) {
    assert_eq!(out.len(), world.fields().len() * FIELD_STRIDE);
    let pack = world.pack();
    let (chunks, _) = out.as_chunks_mut::<FIELD_STRIDE>();
    for (chunk, (_, f)) in chunks.iter_mut().zip(world.fields().iter()) {
        let p = f.prev_pos.lerp(f.pos, alpha);
        let def = pack.phenomenon_def(f.def);
        // Circle: a quad spanning the diameter. Line: length along the angle, width across.
        let (sx, sy) = match def.map(|d| d.shape) {
            Some(game_core::phenomena::Shape::Line { length, width }) => (length, width),
            Some(game_core::phenomena::Shape::Circle { radius }) => (radius * 2.0, radius * 2.0),
            None => (1.0, 1.0),
        };
        let (sin, cos) = f.angle.sin_cos();
        let life = def.map_or(1, |d| d.lifetime).clamp(1, 60) as f32;
        let fade = (f.remaining as f32 / life).clamp(0.25, 1.0);
        let st = styles.get(f.def.0 as usize).copied().unwrap_or(FieldStyle {
            color: [1.0; 4],
            kind: 0.0,
        });
        let [r, g, b, a] = st.color;
        let drawing = f.draw.is_some() as u8 as f32;
        *chunk = [
            cos * sx,
            -sin * sy,
            0.0,
            p.x,
            sin * sx,
            cos * sy,
            0.0,
            p.y,
            r,
            g,
            b,
            a,
            st.kind,
            fade,
            drawing,
            0.0,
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

    #[test]
    fn field_quads_scale_to_diameter_with_style_and_fade() {
        use game_core::field::Origin;
        let mut w = test_world();
        let def = w.pack().phenomenon("wake").unwrap();
        w.spawn_field(def, game_core::Vec2::new(100.0, 200.0), Origin::ENVIRONMENT);
        let mut styles = vec![FieldStyle::default(); 8];
        styles[def.0 as usize] = FieldStyle {
            color: [0.0, 0.5, 1.0, 1.0],
            kind: 1.0,
        };
        let mut out = vec![0.0; FIELD_STRIDE];
        write_field_transforms(&w, 1.0, &styles, &mut out);
        let r = w.pack().phenomenon_def(def).unwrap().shape.reach();
        assert_eq!(
            (out[0], out[5], out[3], out[7]),
            (2.0 * r, 2.0 * r, 100.0, 200.0)
        );
        assert_eq!((out[9], out[12], out[13], out[14]), (0.5, 1.0, 1.0, 0.0));
    }
}
