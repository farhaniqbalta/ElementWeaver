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

    /// For a body held against a `w` x `h` arena edge (its push-out would leave the arena and
    /// the clamp would put it back): the move along that edge that takes it clear of this
    /// capsule or circle, round its end. None when it does not overlap, sits in a corner, or
    /// no clear spot along the edge exists inside the arena. Deterministic.
    pub fn slide_along_edge(&self, p: Vec2, r: f32, w: f32, h: f32) -> Option<Vec2> {
        let (a, b, radius) = match *self {
            Collider::Capsule { a, b, radius } => {
                (Vec2::new(a[0], a[1]), Vec2::new(b[0], b[1]), radius)
            }
            Collider::Circle { center, radius } => {
                let c = Vec2::new(center[0], center[1]);
                (c, c, radius)
            }
            Collider::Aabb { .. } => return None,
        };
        let eps = 0.01;
        let on_x = p.x <= r + eps || p.x >= w - r - eps; // held on a left/right edge: slide in y
        let on_y = p.y <= r + eps || p.y >= h - r - eps;
        if on_x == on_y {
            return None;
        }
        let need = radius + r;
        let nearest = |p: Vec2| {
            let ab = b - a;
            let t = if ab.length_squared() > 1e-12 {
                ((p - a).dot(ab) / ab.length_squared()).clamp(0.0, 1.0)
            } else {
                0.0
            };
            a + ab * t
        };
        let q = nearest(p);
        if (p - q).length_squared() >= need * need {
            return None;
        }
        // Along the edge, toward the side the body already leans to; else the other way.
        let (fixed, free, q_fixed, q_free, hi) = if on_x {
            (p.x, p.y, q.x, q.y, h)
        } else {
            (p.y, p.x, q.y, q.x, w)
        };
        let lean = if free >= q_free { 1.0 } else { -1.0 };
        for dir in [lean, -lean] {
            // Exact for a fixed nearest point; a few rounds follow it along a slanted segment.
            let mut v = free;
            let mut qv = (q_fixed, q_free);
            for _ in 0..4 {
                let off = fixed - qv.0;
                let span = (need * need - off * off).max(0.0).sqrt() + eps;
                v = qv.1 + dir * span;
                let probe = if on_x {
                    Vec2::new(fixed, v)
                } else {
                    Vec2::new(v, fixed)
                };
                let nq = nearest(probe);
                qv = if on_x { (nq.x, nq.y) } else { (nq.y, nq.x) };
                if (probe - nq).length_squared() >= need * need {
                    break;
                }
            }
            let to = if on_x {
                Vec2::new(fixed, v)
            } else {
                Vec2::new(v, fixed)
            };
            if (r..=hi - r).contains(&v)
                && (to - nearest(to)).length_squared() >= (need - 0.02) * (need - 0.02)
            {
                return Some(to - p);
            }
        }
        None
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

    /// Axis-aligned bounds (lo, hi).
    pub fn bounds(&self) -> (Vec2, Vec2) {
        match *self {
            Collider::Aabb { min, max } => (Vec2::new(min[0], min[1]), Vec2::new(max[0], max[1])),
            Collider::Circle { center, radius } => (
                Vec2::new(center[0] - radius, center[1] - radius),
                Vec2::new(center[0] + radius, center[1] + radius),
            ),
            Collider::Capsule { a, b, radius } => (
                Vec2::new(a[0].min(b[0]) - radius, a[1].min(b[1]) - radius),
                Vec2::new(a[0].max(b[0]) + radius, a[1].max(b[1]) + radius),
            ),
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

/// Half-thickness of the boundary band (px). Deeper than any one-tick displacement and
/// any pass-through lunge (the Earth leap covers about 260 px), so a body that ends a
/// move inside the band is always nearer its inner face and leaves inward.
pub const BOUNDARY_BAND: f32 = 400.0;
const MAX_BOUNDARY_POINTS: usize = 1024;

#[derive(Clone, Debug)]
pub struct Map {
    pub name: String,
    pub width: f32,
    pub height: f32,
    pub nav_cell: f32,
    pub player_start: Vec2,
    /// Authored colliders, then (with a boundary) the capsules that make the boundary solid.
    pub colliders: Vec<Collider>,
    /// The playable region's outline (empty: the whole rectangle is playable). Its solid
    /// form is the trailing capsules of `colliders`, so every collision, spawn, navigation
    /// and wall rule that reads colliders respects it without a special case.
    pub boundary: Vec<Vec2>,
    /// Index of the first boundary capsule in `colliders` (== `colliders.len()` without one).
    pub band_start: usize,
    /// Distance from the centre of each `CLEAR_CELL` cell to the nearest boundary capsule's
    /// surface (negative inside one), so a body far from the rim can skip all of them. Built
    /// from the capsules themselves, so it holds for any boundary geometry.
    clear: Vec<f32>,
    clear_cols: usize,
    pub spawn_points: Vec<Placement>,
    pub sources: Vec<Source>,
}

/// Whether `p` is inside the closed polygon `poly` (even-odd rule).
pub fn polygon_contains(poly: &[Vec2], p: Vec2) -> bool {
    let mut inside = false;
    let mut j = poly.len().wrapping_sub(1);
    for i in 0..poly.len() {
        let (a, b) = (poly[i], poly[j]);
        if (a.y > p.y) != (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x {
            inside = !inside;
        }
        j = i;
    }
    inside
}

fn edge_distance(poly: &[Vec2], p: Vec2) -> f32 {
    (0..poly.len())
        .map(|i| {
            let (a, b) = (poly[i], poly[(i + 1) % poly.len()]);
            let ab = b - a;
            let t = ((p - a).dot(ab) / ab.length_squared().max(1e-12)).clamp(0.0, 1.0);
            (p - (a + ab * t)).length()
        })
        .fold(f32::MAX, f32::min)
}

/// Vertices at least `MIN_EDGE` apart, no two edges meeting except neighbours at their shared
/// vertex, and no neighbour pair folding back on itself.
fn polygon_is_simple(poly: &[Vec2]) -> bool {
    const MIN_EDGE: f32 = 2.0;
    let n = poly.len();
    let edge = |i: usize| (poly[i], poly[(i + 1) % n]);
    for i in 0..n {
        let (a, b) = edge(i);
        let c = poly[(i + 2) % n];
        let (d1, d2) = (b - a, c - b);
        if d1.length() < MIN_EDGE
            || (d1.x * d2.y - d1.y * d2.x).abs() < 1e-3 * d1.length() * d2.length()
                && d1.dot(d2) < 0.0
        {
            return false;
        }
        for j in i + 2..n {
            if i == 0 && j == n - 1 {
                continue; // neighbours across the wrap
            }
            let (c, d) = edge(j);
            if crate::phenomena::dist_segment_segment(a, b, c, d) < 0.5 {
                return false;
            }
        }
    }
    true
}

/// One capsule per outline edge, on its outward side: axis offset by `band` from the edge,
/// radius `band`, so its inner face lies on the edge and round caps close the convex
/// corners. Outward comes from the outline's winding, so the outline must be simple.
fn boundary_capsules(poly: &[Vec2], band: f32) -> Vec<Collider> {
    let area: f32 = (0..poly.len())
        .map(|i| {
            let (a, b) = (poly[i], poly[(i + 1) % poly.len()]);
            a.x * b.y - b.x * a.y
        })
        .sum();
    let side = if area > 0.0 { 1.0 } else { -1.0 };
    (0..poly.len())
        .map(|i| {
            let (a, b) = (poly[i], poly[(i + 1) % poly.len()]);
            let d = (b - a).normalize_or(Vec2::new(1.0, 0.0));
            let n = Vec2::new(d.y, -d.x) * side;
            let (a, b) = (a + n * band, b + n * band);
            Collider::Capsule {
                a: [a.x, a.y],
                b: [b.x, b.y],
                radius: band,
            }
        })
        .collect()
}

/// Grid cell (px) of the outline-distance table.
const CLEAR_CELL: f32 = 64.0;
/// Spacing of the samples along a chord (px).
const CHORD_STEP: f32 = 32.0;

fn clear_table(band: &[Collider], w: f32, h: f32) -> (Vec<f32>, usize) {
    let (cols, rows) = (
        (w / CLEAR_CELL).ceil() as usize,
        (h / CLEAR_CELL).ceil() as usize,
    );
    let mut out = Vec::with_capacity(cols * rows);
    for cy in 0..rows {
        for cx in 0..cols {
            let p = Vec2::new(
                (cx as f32 + 0.5) * CLEAR_CELL,
                (cy as f32 + 0.5) * CLEAR_CELL,
            );
            let d = band
                .iter()
                .map(|c| match *c {
                    Collider::Capsule { a, b, radius } => {
                        let (a, b) = (Vec2::new(a[0], a[1]), Vec2::new(b[0], b[1]));
                        let ab = b - a;
                        let t = ((p - a).dot(ab) / ab.length_squared().max(1e-12)).clamp(0.0, 1.0);
                        (p - (a + ab * t)).length() - radius
                    }
                    _ => f32::MAX,
                })
                .fold(f32::MAX, f32::min);
            out.push(d);
        }
    }
    (out, cols)
}

impl Map {
    /// True when a body of radius `r` at `p` cannot touch any boundary capsule: the table's
    /// distance to the nearest capsule, less the half-diagonal of a cell (the table is sampled
    /// at cell centres and a distance field changes by at most the distance moved), still
    /// exceeds `r`. Holds for any boundary geometry. False without a boundary.
    pub fn far_from_rim(&self, p: Vec2, r: f32) -> bool {
        if self.clear.is_empty() {
            return false;
        }
        let cols = self.clear_cols;
        let cx = ((p.x / CLEAR_CELL).max(0.0) as usize).min(cols - 1);
        let cy = ((p.y / CLEAR_CELL).max(0.0) as usize).min(self.clear.len() / cols - 1);
        self.clear[cy * cols + cx] - CLEAR_CELL * std::f32::consts::FRAC_1_SQRT_2 > r
    }

    /// `far_from_rim` for a whole segment of a body of radius `r`: samples at most `CHORD_STEP`
    /// apart, each checked with the half-step added, so no point of the segment is further than
    /// that from a checked sample.
    pub fn chord_far_from_rim(&self, a: Vec2, b: Vec2, r: f32) -> bool {
        let n = ((b - a).length() / CHORD_STEP).ceil().max(1.0) as usize;
        (0..=n)
            .all(|i| self.far_from_rim(a + (b - a) * (i as f32 / n as f32), r + CHORD_STEP * 0.5))
    }

    /// `p` itself when playable, else the last playable point on the way to it from the player
    /// start (bisection: deterministic). Only for maps with a boundary; others return `p`.
    pub fn nearest_playable(&self, p: Vec2) -> Vec2 {
        if self.boundary.is_empty() || self.playable(p) {
            return p;
        }
        let (mut ok, mut bad) = (self.player_start, p);
        for _ in 0..24 {
            let mid = (ok + bad) * 0.5;
            if self.playable(mid) {
                ok = mid;
            } else {
                bad = mid;
            }
        }
        ok
    }

    /// Whether `p` is inside the playable region (the boundary outline, else the rectangle).
    pub fn playable(&self, p: Vec2) -> bool {
        if self.boundary.is_empty() {
            (0.0..=self.width).contains(&p.x) && (0.0..=self.height).contains(&p.y)
        } else {
            polygon_contains(&self.boundary, p)
        }
    }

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
    /// The playable region's outline in world px (a simple, star-shaped polygon). See
    /// `Map::boundary`.
    #[serde(default)]
    boundary: Vec<[f32; 2]>,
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
    let poly: Vec<Vec2> = m.boundary.iter().map(|p| Vec2::new(p[0], p[1])).collect();
    if !poly.is_empty() {
        let rect_ok = m.boundary.iter().all(|p| {
            p.iter().all(|v| v.is_finite()) && p[0] > 0.0 && p[0] < w && p[1] > 0.0 && p[1] < h
        });
        let area: f32 = (0..poly.len())
            .map(|i| {
                let (a, b) = (poly[i], poly[(i + 1) % poly.len()]);
                a.x * b.y - b.x * a.y
            })
            .sum::<f32>()
            * 0.5;
        if poly.len() < 3 || poly.len() > MAX_BOUNDARY_POINTS || !rect_ok || area.abs() < 1.0 {
            errors.push(format!(
                "{at}: boundary needs 3..={MAX_BOUNDARY_POINTS} finite points strictly inside the map and a non-zero area"
            ));
        }
    }
    // A boundary must be a simple polygon: no repeated vertices, no edge crossing or touching a
    // non-neighbour, no edge folding back on its neighbour. The capsule band and the
    // outward side are only defined for those.
    let simple = poly.len() >= 3 && poly.len() <= MAX_BOUNDARY_POINTS && polygon_is_simple(&poly);
    if !poly.is_empty() && poly.len() >= 3 && poly.len() <= MAX_BOUNDARY_POINTS && !simple {
        errors.push(format!(
            "{at}: boundary must be a simple polygon (no repeated points, crossing, touching or folded edges)"
        ));
    }
    let boundary_ok = simple;
    let inside = |p: [f32; 2]| {
        p.iter().all(|v| v.is_finite())
            && p[0] >= 0.0
            && p[0] <= w
            && p[1] >= 0.0
            && p[1] <= h
            && (!boundary_ok || polygon_contains(&poly, Vec2::new(p[0], p[1])))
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
    let mut colliders = m.colliders.clone();
    let band_start = colliders.len();
    let (mut clear, mut clear_cols) = (Vec::new(), 0);
    if boundary_ok && size_ok {
        colliders.extend(boundary_capsules(&poly, BOUNDARY_BAND));
        // Built before the checks below, which read it.
        (clear, clear_cols) = clear_table(&colliders[band_start..], w, h);
        // The band reaches 800 px outward and, at sharp corners or narrow necks, a little into the
        // island: the start, spawns and sources must still be clear of it.
        let band = &colliders[band_start..];
        // A gap in the outline narrower than the band (a slot, a narrow neck) would put the band over
        // the island on its far side. Sampled on the grid, 100 px past what a corner's cap can reach.
        let rows = clear.len() / clear_cols.max(1);
        let intrudes = (0..clear.len()).any(|i| {
            let p = Vec2::new(
                ((i % clear_cols) as f32 + 0.5) * CLEAR_CELL,
                ((i / clear_cols).min(rows) as f32 + 0.5) * CLEAR_CELL,
            );
            clear[i] < 0.0 && polygon_contains(&poly, p) && edge_distance(&poly, p) > 100.0
        });
        if intrudes {
            errors.push(format!(
                "{at}: boundary has a gap narrower than {} px: the band would cover the island",
                2.0 * BOUNDARY_BAND
            ));
        }
        let in_band = |p: [f32; 2]| band.iter().any(|c| c.overlaps(v(p), 0.0));
        if in_band(m.player_start)
            || m.spawn_points.iter().any(|s| in_band(s.pos))
            || m.sources.iter().any(|s| in_band(s.pos))
        {
            errors.push(format!(
                "{at}: player_start, spawn points and sources must be clear of the boundary band"
            ));
        }
    }
    Map {
        name: m.id.clone(),
        width: w,
        height: h,
        nav_cell: m.nav_cell,
        player_start: v(m.player_start),
        colliders,
        boundary: if boundary_ok { poly } else { Vec::new() },
        band_start,
        clear,
        clear_cols,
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
