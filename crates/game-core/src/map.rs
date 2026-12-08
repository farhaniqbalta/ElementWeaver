//! Arena maps (pack schema v3): world size, static colliders, spawn points and source
//! placements. Validated at pack load; walkability is derived per movement class (nav.rs).

use crate::vec2::Vec2;
use serde::Deserialize;

/// Upper bound on world size per axis (keeps nav grids and spatial grids bounded).
pub const MAX_WORLD: f32 = 16_384.0;
/// Upper bound on nav cells per map (cols * rows).
pub const MAX_NAV_CELLS: usize = 1 << 16;

#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(tag = "shape", rename_all = "lowercase", deny_unknown_fields)]
pub enum Collider {
    /// Axis-aligned box from `min` to `max`.
    Aabb {
        min: [f32; 2],
        max: [f32; 2],
    },
    Circle {
        center: [f32; 2],
        radius: f32,
    },
    /// Segment `a`–`b` grown by `radius`: a solid line field (E04 wall). Runtime only;
    /// map validation rejects it.
    Capsule {
        a: [f32; 2],
        b: [f32; 2],
        radius: f32,
    },
}

impl Collider {
    /// `push_out` for a leap landing in a `w` x `h` arena: when a wall's near side lies
    /// outside the arena, leave by its far side instead (otherwise the edge clamp puts the
    /// body back inside the wall). Landings only, and only beside the wall (never past its
    /// ends): for a walking body it would be a way through.
    pub fn push_out_within(&self, p: Vec2, r: f32, w: f32, h: f32) -> Option<Vec2> {
        let d = self.push_out(p, r)?;
        let Collider::Capsule { a, b, radius } = *self else {
            return Some(d);
        };
        let (a, b) = (Vec2::new(a[0], a[1]), Vec2::new(b[0], b[1]));
        let along = (p - a).dot(b - a);
        if along <= 0.0 || along >= (b - a).length_squared() {
            return Some(d);
        }
        let to = p + d;
        if to.x >= r && to.x <= w - r && to.y >= r && to.y <= h - r {
            return Some(d);
        }
        Some(d - d.normalize_or(Vec2::ZERO) * (2.0 * (radius + r)))
    }

    /// Minimum translation that moves a circle at `p` with radius `r` out of this
    /// collider, or None when they do not overlap. Deterministic for centres inside.
    pub fn push_out(&self, p: Vec2, r: f32) -> Option<Vec2> {
        match *self {
            Collider::Circle { center, radius } => {
                let c = Vec2::new(center[0], center[1]);
                let d = p - c;
                let min = radius + r;
                let d2 = d.length_squared();
                if d2 >= min * min {
                    return None;
                }
                let dist = d2.sqrt();
                let n = if dist > 1e-6 {
                    d * (1.0 / dist)
                } else {
                    Vec2::new(1.0, 0.0)
                };
                Some(n * (min - dist))
            }
            Collider::Aabb { min, max } => {
                let q = Vec2::new(p.x.clamp(min[0], max[0]), p.y.clamp(min[1], max[1]));
                let d = p - q;
                let d2 = d.length_squared();
                if d2 > 1e-12 {
                    if d2 >= r * r {
                        return None;
                    }
                    let dist = d2.sqrt();
                    return Some(d * ((r - dist) / dist));
                }
                // Centre inside the box: leave through the nearest face (fixed order on ties).
                let faces = [
                    (p.x - min[0] + r, Vec2::new(-1.0, 0.0)),
                    (max[0] - p.x + r, Vec2::new(1.0, 0.0)),
                    (p.y - min[1] + r, Vec2::new(0.0, -1.0)),
                    (max[1] - p.y + r, Vec2::new(0.0, 1.0)),
                ];
                let (depth, n) = faces
                    .into_iter()
                    .fold(faces[0], |b, f| if f.0 < b.0 { f } else { b });
                Some(n * depth)
            }
            Collider::Capsule { a, b, radius } => {
                let (a, b) = (Vec2::new(a[0], a[1]), Vec2::new(b[0], b[1]));
                let ab = b - a;
                let l2 = ab.length_squared();
                let t = if l2 > 1e-12 {
                    ((p - a).dot(ab) / l2).clamp(0.0, 1.0)
                } else {
                    0.0
                };
                let d = p - (a + ab * t);
                let min = radius + r;
                let d2 = d.length_squared();
                if d2 >= min * min {
                    return None;
                }
                let dist = d2.sqrt();
                let n = if dist > 1e-6 {
                    d * (1.0 / dist)
                } else {
                    // On the axis: the +normal side, fixed for determinism.
                    let u = ab.normalize_or(Vec2::new(1.0, 0.0));
                    Vec2::new(-u.y, u.x)
                };
                Some(n * (min - dist))
            }
        }
    }

    /// Whether a circle of radius `r` at `p` overlaps this collider.
    pub fn overlaps(&self, p: Vec2, r: f32) -> bool {
        self.push_out(p, r).is_some()
    }

    /// Whether a circle of radius `r` swept from `a` to `b` touches this collider.
    /// Analytic: segment-to-centre distance for circles; slab test against the box grown
    /// by `r` for boxes (conservative at the rounded corners).
    pub fn blocks_segment(&self, a: Vec2, b: Vec2, r: f32) -> bool {
        let d = b - a;
        match *self {
            Collider::Circle { center, radius } => {
                let c = Vec2::new(center[0], center[1]);
                let l2 = d.length_squared();
                let t = if l2 > 1e-12 {
                    ((c - a).dot(d) / l2).clamp(0.0, 1.0)
                } else {
                    0.0
                };
                (a + d * t - c).length_squared() < (radius + r) * (radius + r)
            }
            Collider::Aabb { min, max } => {
                let (mut t0, mut t1) = (0.0f32, 1.0f32);
                for (o, v, lo, hi) in [
                    (a.x, d.x, min[0] - r, max[0] + r),
                    (a.y, d.y, min[1] - r, max[1] + r),
                ] {
                    if v.abs() < 1e-9 {
                        if o <= lo || o >= hi {
                            return false;
                        }
                    } else {
                        let (u0, u1) = ((lo - o) / v, (hi - o) / v);
                        t0 = t0.max(u0.min(u1));
                        t1 = t1.min(u0.max(u1));
                        if t0 > t1 {
                            return false;
                        }
                    }
                }
                true
            }
            Collider::Capsule {
                a: ca,
                b: cb,
                radius,
            } => {
                crate::phenomena::dist_segment_segment(
                    Vec2::new(ca[0], ca[1]),
                    Vec2::new(cb[0], cb[1]),
                    a,
                    b,
                ) < radius + r
            }
        }
    }

    /// Whether a capsule (segment `a`–`b`, radius `r`) overlaps this collider. Exact, also
    /// at box corners, where `blocks_segment` stays conservative (line of sight).
    pub fn overlaps_capsule(&self, a: Vec2, b: Vec2, r: f32) -> bool {
        match *self {
            Collider::Aabb { min, max } => {
                let c = [
                    Vec2::new(min[0], min[1]),
                    Vec2::new(max[0], min[1]),
                    Vec2::new(max[0], max[1]),
                    Vec2::new(min[0], max[1]),
                ];
                self.blocks_segment(a, b, 0.0)
                    || (0..4).any(|i| {
                        crate::phenomena::dist_segment_segment(a, b, c[i], c[(i + 1) % 4]) < r
                    })
            }
            _ => self.blocks_segment(a, b, r),
        }
    }

    fn valid(&self, w: f32, h: f32) -> bool {
        let fin = |v: &[f32]| v.iter().all(|x| x.is_finite());
        match *self {
            Collider::Aabb { min, max } => {
                fin(&min)
                    && fin(&max)
                    && min[0] < max[0]
                    && min[1] < max[1]
                    && max[0] > 0.0
                    && max[1] > 0.0
                    && min[0] < w
                    && min[1] < h
            }
            Collider::Circle { center, radius } => {
                fin(&center)
                    && radius > 0.0
                    && radius <= MAX_WORLD
                    && center[0] >= 0.0
                    && center[0] <= w
                    && center[1] >= 0.0
                    && center[1] <= h
            }
            Collider::Capsule { .. } => false,
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Placement {
    pub name: String,
    pub pos: Vec2,
}

/// An authored environmental source placement. Prepared for later milestones (M5/M9);
/// M4 only validates and exposes it.
#[derive(Clone, Debug, PartialEq)]
pub struct Source {
    pub name: String,
    pub kind: String,
    pub pos: Vec2,
}

#[derive(Clone, Debug)]
pub struct Map {
    pub name: String,
    pub width: f32,
    pub height: f32,
    pub nav_cell: f32,
    pub player_start: Vec2,
    pub colliders: Vec<Collider>,
    pub spawn_points: Vec<Placement>,
    pub sources: Vec<Source>,
}

impl Map {
    pub fn spawn_point(&self, name: &str) -> Option<usize> {
        self.spawn_points.iter().position(|s| s.name == name)
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawMap {
    id: String,
    width: f32,
    height: f32,
    nav_cell: f32,
    player_start: [f32; 2],
    #[serde(default)]
    colliders: Vec<Collider>,
    #[serde(default)]
    spawn_points: Vec<RawPlacement>,
    #[serde(default)]
    sources: Vec<RawSource>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawPlacement {
    id: String,
    pos: [f32; 2],
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawSource {
    id: String,
    kind: String,
    pos: [f32; 2],
}

impl RawMap {
    pub(crate) fn id(&self) -> &str {
        &self.id
    }
}

pub(crate) fn build_map(m: &RawMap, errors: &mut Vec<String>) -> Map {
    let at = format!("maps ({:?})", m.id);
    let (w, h) = (m.width, m.height);
    let size_ok = w.is_finite()
        && h.is_finite()
        && w >= 64.0
        && h >= 64.0
        && w <= MAX_WORLD
        && h <= MAX_WORLD;
    if !size_ok {
        errors.push(format!("{at}: width/height must be in [64, {MAX_WORLD}]"));
    }
    let cells_ok = m.nav_cell.is_finite()
        && (8.0..=256.0).contains(&m.nav_cell)
        && size_ok
        && ((w / m.nav_cell).ceil() * (h / m.nav_cell).ceil()) as usize <= MAX_NAV_CELLS;
    if !cells_ok {
        errors.push(format!(
            "{at}: nav_cell must be in [8, 256] with at most {MAX_NAV_CELLS} cells"
        ));
    }
    for (i, c) in m.colliders.iter().enumerate() {
        if !c.valid(w, h) {
            errors.push(format!("{at}: colliders[{i}] invalid or outside the map"));
        }
    }
    let inside = |p: [f32; 2]| {
        p.iter().all(|v| v.is_finite()) && p[0] >= 0.0 && p[0] <= w && p[1] >= 0.0 && p[1] <= h
    };
    let free = |p: [f32; 2]| {
        !m.colliders
            .iter()
            .any(|c| c.overlaps(Vec2::new(p[0], p[1]), 0.0))
    };
    if !inside(m.player_start) || !free(m.player_start) {
        errors.push(format!(
            "{at}: player_start must be inside the map and outside colliders"
        ));
    }
    let mut names: Vec<&str> = Vec::new();
    for (i, s) in m.spawn_points.iter().enumerate() {
        if s.id.trim().is_empty() || names.contains(&s.id.as_str()) {
            errors.push(format!(
                "{at}: spawn_points[{i}] empty or duplicate id {:?}",
                s.id
            ));
        }
        names.push(&s.id);
        if !inside(s.pos) || !free(s.pos) {
            errors.push(format!(
                "{at}: spawn_points[{i}] ({:?}) must be inside the map and outside colliders",
                s.id
            ));
        }
    }
    for (i, s) in m.sources.iter().enumerate() {
        if s.id.trim().is_empty() || s.kind.trim().is_empty() || !inside(s.pos) {
            errors.push(format!(
                "{at}: sources[{i}] needs id, kind and a position inside the map"
            ));
        }
    }
    let v = |p: [f32; 2]| Vec2::new(p[0], p[1]);
    Map {
        name: m.id.clone(),
        width: w,
        height: h,
        nav_cell: m.nav_cell,
        player_start: v(m.player_start),
        colliders: m.colliders.clone(),
        spawn_points: m
            .spawn_points
            .iter()
            .map(|s| Placement {
                name: s.id.clone(),
                pos: v(s.pos),
            })
            .collect(),
        sources: m
            .sources
            .iter()
            .map(|s| Source {
                name: s.id.clone(),
                kind: s.kind.clone(),
                pos: v(s.pos),
            })
            .collect(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn circle_and_box_push_out() {
        let c = Collider::Circle {
            center: [100.0, 100.0],
            radius: 20.0,
        };
        assert!(c.push_out(Vec2::new(150.0, 100.0), 10.0).is_none());
        let p = Vec2::new(125.0, 100.0);
        let fixed = p + c.push_out(p, 10.0).unwrap();
        assert!((fixed.x - 130.0).abs() < 1e-4);

        let b = Collider::Aabb {
            min: [0.0, 0.0],
            max: [100.0, 50.0],
        };
        // Outside near the right face.
        let p = Vec2::new(105.0, 20.0);
        let fixed = p + b.push_out(p, 10.0).unwrap();
        assert!((fixed.x - 110.0).abs() < 1e-4 && (fixed.y - 20.0).abs() < 1e-4);
        // Centre inside: nearest face is the top (y = 0) at depth 5 + r.
        let p = Vec2::new(50.0, 5.0);
        let fixed = p + b.push_out(p, 10.0).unwrap();
        assert!((fixed.y + 10.0).abs() < 1e-4, "{fixed:?}");
        assert!(b.push_out(Vec2::new(200.0, 200.0), 10.0).is_none());
    }

    #[test]
    fn segment_blocking() {
        let b = Collider::Aabb {
            min: [90.0, 0.0],
            max: [110.0, 100.0],
        };
        assert!(b.blocks_segment(Vec2::new(0.0, 50.0), Vec2::new(200.0, 50.0), 10.0));
        assert!(!b.blocks_segment(Vec2::new(0.0, 150.0), Vec2::new(200.0, 150.0), 10.0));
        assert!(!b.blocks_segment(Vec2::new(0.0, 50.0), Vec2::new(70.0, 50.0), 10.0));
        let c = Collider::Circle {
            center: [50.0, 50.0],
            radius: 10.0,
        };
        assert!(c.blocks_segment(Vec2::new(0.0, 55.0), Vec2::new(100.0, 55.0), 2.0));
        assert!(!c.blocks_segment(Vec2::new(0.0, 70.0), Vec2::new(100.0, 70.0), 2.0));
    }

    #[test]
    fn capsule_overlap_is_exact_at_box_corners() {
        let b = Collider::Aabb {
            min: [0.0, 0.0],
            max: [100.0, 100.0],
        };
        // Corner (100,100) is sqrt(20² + 30²) ≈ 36.06 from the segment.
        let (a, e) = (Vec2::new(120.0, 130.0), Vec2::new(200.0, 130.0));
        assert!(b.overlaps_capsule(a, e, 37.0));
        assert!(!b.overlaps_capsule(a, e, 35.0));
        assert!(
            b.blocks_segment(a, e, 35.0),
            "the line-of-sight test stays conservative"
        );
        // Through the box with both ends outside; wholly inside.
        assert!(b.overlaps_capsule(Vec2::new(-50.0, 50.0), Vec2::new(150.0, 50.0), 1.0));
        assert!(b.overlaps_capsule(Vec2::new(40.0, 40.0), Vec2::new(60.0, 60.0), 1.0));
    }

    #[test]
    fn capsule_pushes_out_and_blocks_segments() {
        let c = Collider::Capsule {
            a: [100.0, 100.0],
            b: [300.0, 100.0],
            radius: 40.0,
        };
        // Below the axis, overlapping by 30: pushed straight down.
        let d = c.push_out(Vec2::new(200.0, 130.0), 20.0).unwrap();
        assert!(d.x.abs() < 1e-4 && (d.y - 30.0).abs() < 1e-4, "{d:?}");
        // Past the rounded tip: pushed along the axis.
        let d = c.push_out(Vec2::new(330.0, 100.0), 20.0).unwrap();
        assert!((d.x - 30.0).abs() < 1e-4, "{d:?}");
        assert!(c.push_out(Vec2::new(200.0, 170.0), 20.0).is_none());
        // Centre exactly on the axis: leaves on the +normal side (fixed, deterministic).
        let d = c.push_out(Vec2::new(200.0, 100.0), 10.0).unwrap();
        assert!(d.y > 0.0 && (d.length() - 50.0).abs() < 1e-4, "{d:?}");
        assert!(c.blocks_segment(Vec2::new(200.0, 0.0), Vec2::new(200.0, 200.0), 5.0));
        assert!(!c.blocks_segment(Vec2::new(0.0, 200.0), Vec2::new(400.0, 200.0), 5.0));
        assert!(!c.valid(2400.0, 1600.0), "maps cannot author capsules");
    }
}
