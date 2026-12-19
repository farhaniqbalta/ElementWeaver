//! Phenomenon (field) and status definitions, pack schema v4 (M5). Data only; the
//! runtime store lives in `field.rs`.
//!
//! Properties are a bounded tag registry (≤ 32, a bitmask). Tags decide eligibility for
//! reactions and Manipulate verbs (R51-D01); per-phenomenon consequence blocks
//! (`on_vent`, `on_draw`) decide what happens, through shared primitives.

use crate::vec2::Vec2;
use serde::Deserialize;

pub const MAX_TAGS: usize = 32;
pub const MAX_LIFETIME: u32 = 36_000;

/// Bitmask over the pack's tag registry.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash)]
pub struct Tags(pub u32);

impl Tags {
    pub fn contains_all(self, other: Tags) -> bool {
        self.0 & other.0 == other.0
    }
    pub fn intersects(self, other: Tags) -> bool {
        self.0 & other.0 != 0
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PhenomenonId(pub u16);
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StatusId(pub u16);

/// A status effect on actors: slow (via the stat-modifier system) and periodic damage.
#[derive(Clone, Debug, PartialEq)]
pub struct StatusDef {
    pub name: String,
    /// Multiplier on max speed while active (1 = no slow).
    pub max_speed_mul: f32,
    /// Periodic damage every `every` ticks (0 damage = none).
    pub damage: i32,
    pub every: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(rename_all = "lowercase", deny_unknown_fields)]
pub enum Shape {
    Circle {
        radius: f32,
    },
    /// Oriented segment centred on the field position, along the field's angle (M5b).
    Line {
        length: f32,
        width: f32,
    },
}

impl Shape {
    /// Broad-phase reach from the field's position.
    pub fn reach(&self) -> f32 {
        match *self {
            Shape::Circle { radius } => radius,
            Shape::Line { length, width } => length * 0.5 + width * 0.5,
        }
    }

    /// Narrowest half-extent (circle radius, line half-width).
    pub fn min_half_extent(&self) -> f32 {
        match *self {
            Shape::Circle { radius } => radius,
            Shape::Line { width, .. } => width * 0.5,
        }
    }

    /// Projectiles are tested once per tick at their position: a speed that moves one
    /// further than its own width per tick could pass a body without touching it
    /// (P2.5). Target radius only adds margin, so the check is conservative.
    pub fn max_untunnelled_speed(&self) -> f32 {
        2.0 * self.min_half_extent() / crate::clock::DT
    }

    /// Core segment (circle: a point) and half-thickness, in world space.
    pub(crate) fn core(&self, center: Vec2, angle: f32) -> (Vec2, Vec2, f32) {
        match *self {
            Shape::Circle { radius } => (center, center, radius),
            Shape::Line { length, width } => {
                let d = Vec2::from_angle(angle) * (length * 0.5);
                (center - d, center + d, width * 0.5)
            }
        }
    }

    /// Whether a circle at `p` with radius `r` touches this shape.
    pub fn touches(&self, center: Vec2, angle: f32, p: Vec2, r: f32) -> bool {
        let (a, b, t) = self.core(center, angle);
        dist_point_segment(p, a, b) <= t + r
    }

    /// Whether two shapes overlap.
    pub fn overlaps(&self, center: Vec2, angle: f32, other: &Shape, oc: Vec2, oa: f32) -> bool {
        let (a1, b1, t1) = self.core(center, angle);
        let (a2, b2, t2) = other.core(oc, oa);
        dist_segment_segment(a1, b1, a2, b2) <= t1 + t2
    }

    /// Signed side of `p` relative to the shape's axis (lines), else the direction from
    /// the centre; returns the unit push direction away from the shape.
    pub fn away(&self, center: Vec2, angle: f32, p: Vec2) -> Vec2 {
        match *self {
            Shape::Circle { .. } => (p - center).normalize_or(Vec2::new(1.0, 0.0)),
            Shape::Line { .. } => {
                let n = Vec2::new(-angle.sin(), angle.cos());
                if (p - center).dot(n) >= 0.0 {
                    n
                } else {
                    n * -1.0
                }
            }
        }
    }
}

pub fn dist_point_segment(p: Vec2, a: Vec2, b: Vec2) -> f32 {
    let ab = b - a;
    let l2 = ab.length_squared();
    let t = if l2 > 1e-12 {
        ((p - a).dot(ab) / l2).clamp(0.0, 1.0)
    } else {
        0.0
    };
    (a + ab * t - p).length()
}

/// Minimum distance between segments ab and cd (zero when they cross).
pub fn dist_segment_segment(a: Vec2, b: Vec2, c: Vec2, d: Vec2) -> f32 {
    let cross = |o: Vec2, p: Vec2, q: Vec2| (p.x - o.x) * (q.y - o.y) - (p.y - o.y) * (q.x - o.x);
    let (d1, d2, d3, d4) = (
        cross(c, d, a),
        cross(c, d, b),
        cross(a, b, c),
        cross(a, b, d),
    );
    if ((d1 > 0.0) != (d2 > 0.0)) && ((d3 > 0.0) != (d4 > 0.0)) {
        return 0.0;
    }
    dist_point_segment(a, c, d)
        .min(dist_point_segment(b, c, d))
        .min(dist_point_segment(c, a, b))
        .min(dist_point_segment(d, a, b))
}

/// Effect on actors inside the field every `every` ticks.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Tick {
    pub every: u32,
    pub damage: i32,
    pub status: Option<StatusId>,
    pub status_ticks: u32,
}

/// Fire Vent consequence: the field is consumed into a radial burst.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct OnVent {
    pub damage: i32,
    pub impulse: f32,
    pub radius: f32,
    /// Phenomenon left behind where the field burst (e.g. wet ground after Steam).
    pub residue: Option<PhenomenonId>,
}

/// Water Draw consequence: the field travels as a wave toward a destination at `speed`;
/// bodies inside it are carried along at least at `push / mass` (sustained flow).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct OnDraw {
    pub speed: f32,
    pub push: f32,
    /// Sources (e.g. a pool): Draw spawns this phenomenon from the source and moves it,
    /// leaving the source in place.
    pub spawn: Option<PhenomenonId>,
}

/// Air Carry consequence: launched along the aim at `speed`; momentum decays by `drag`
/// per second; bodies inside a moving carried field are pushed along at `push / mass`.
#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct OnCarry {
    pub speed: f32,
    #[serde(default)]
    pub drag: f32,
    #[serde(default)]
    pub push: f32,
}

/// A projectile phenomenon hits the first non-team actor it touches, then is consumed
/// (or, with `pierce`, hits each actor it passes once).
#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Projectile {
    pub damage: i32,
    #[serde(default)]
    pub impulse: f32,
    /// Travelling wave (R51-C01): passes through, hitting every non-team actor it
    /// touches once (bounded by `max_hits`), instead of being consumed.
    #[serde(default)]
    pub pierce: bool,
    /// Actors a piercing wave hits before it ends (default 16, 1–1024).
    #[serde(default = "default_max_hits")]
    pub max_hits: u32,
    /// The push turns away from the field's centre line by up to this angle (0–90),
    /// in proportion to the target's offset along the long axis (EH01).
    #[serde(default)]
    pub impulse_spread_deg: f32,
}

fn default_max_hits() -> u32 {
    crate::field::MAX_PIERCE_HITS as u32
}

/// A one-shot burst an emitter produces at each of its positions.
#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EmitBurst {
    pub radius: f32,
    #[serde(default)]
    pub damage: i32,
    #[serde(default)]
    pub impulse: f32,
    /// Each target at most once per field (M6.5d): overlapping points along a line hurt an
    /// enemy once. The field remembers whom it reached in its `hit` list.
    #[serde(default)]
    pub once: bool,
}

/// Repeating emitter rule (R51-C02): at field age `a >= start` with
/// `(a - start) % every == 0`, emission `k` takes `count` entries of `at` starting at
/// `k * count` (cyclically) and creates a child and/or a burst at each.
#[derive(Clone, Debug, PartialEq)]
pub struct Emit {
    pub every: u32,
    pub start: u32,
    pub count: u32,
    /// Positions in the field's own frame (x along its angle).
    pub at: Vec<Vec2>,
    pub spawn: Option<PhenomenonId>,
    /// Child orientation relative to the field, radians.
    pub turn: f32,
    pub burst: Option<EmitBurst>,
}

pub const MAX_EMIT_RULES: usize = 4;
pub const MAX_EMIT_POSITIONS: usize = 32;
/// Live children one rule can sustain: `ceil(child lifetime / every) * count`.
pub const MAX_EMIT_LIVE: u64 = 64;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawEmit {
    every: u32,
    #[serde(default = "one_u")]
    start: u32,
    #[serde(default = "one_u")]
    count: u32,
    at: Vec<[f32; 2]>,
    #[serde(default)]
    spawn: Option<String>,
    #[serde(default)]
    turn_deg: f32,
    #[serde(default)]
    burst: Option<EmitBurst>,
}

#[derive(Clone, Debug, PartialEq)]
pub struct PhenomenonDef {
    pub name: String,
    pub shape: Shape,
    pub lifetime: u32,
    pub tags: Tags,
    pub tick: Option<Tick>,
    pub on_vent: Option<OnVent>,
    pub on_draw: Option<OnDraw>,
    pub on_carry: Option<OnCarry>,
    pub projectile: Option<Projectile>,
    /// Constant push along the field's angle for bodies inside (e.g. a crosswind lane).
    pub flow: f32,
    /// Attraction toward the field centre: bodies inside move toward it at least at
    /// `pull / mass`; movable fields (those with `on_carry`) drift toward it at `pull`.
    pub pull: f32,
    /// Never expires (environment sources); `lifetime` is ignored for expiry.
    pub permanent: bool,
    /// M6.5d: holds the enemies inside it (Absolute Zero): see [`Hold`].
    pub hold: Option<Hold>,
    /// Whether this phenomenon's damage charges the credited actor's meter (default
    /// true). False for an Ultimate's source and the phenomena it creates (R51-C02).
    pub meter: bool,
    /// An Ultimate source: created only by action outputs, one live per (owner,
    /// definition), may use reserved slots, never consumed or transformed (R51-C02).
    pub source: bool,
    pub emit: Vec<Emit>,
    /// Tangential force: bodies inside (not on the field's team) circle its centre at
    /// least at `swirl / mass`. Fields are not swirled.
    pub swirl: f32,
    /// A projectile not on this field's team that is inside it changes to this team
    /// and credit and leaves along the tangent (hit history kept).
    pub turns_projectiles: bool,
    /// A wall while it lives: blocks bodies, navigation and projectile fields (E04,
    /// M61-D11). Never moves.
    pub solid: bool,
    /// `flow` also carries movable fields (those with `on_carry`; never projectiles or
    /// sources) at `flow` px/s (M6.1b, Air heavy). Off: flow moves bodies only.
    pub flow_fields: bool,
    /// Live fields of this definition per owner; a new one ends the owner's oldest
    /// (0 = no limit; environment fields are never limited).
    pub max_per_owner: u32,
    /// Launch velocity decays at this rate per second until rest (0–20; EH01 surge).
    pub drag: f32,
    /// A travelling field replaced by this one, at its position and angle, when it
    /// stops: at rest, in front of a wall, at the arena edge, at its lifetime's end or
    /// when its hit cap is spent (never when consumed). EH01.
    pub settle: Option<PhenomenonId>,
    /// A field this one leaves where it ends by itself: lifetime, spent hit cap or a wall
    /// (never when consumed, broken or replaced). M6.1d.
    pub leaves: Option<PhenomenonId>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawSettle {
    into: String,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawStatus {
    pub id: String,
    #[serde(default = "one")]
    pub max_speed_mul: f32,
    #[serde(default)]
    pub damage: i32,
    #[serde(default = "one_u")]
    pub every: u32,
}

fn one() -> f32 {
    1.0
}
fn yes() -> bool {
    true
}
fn one_u() -> u32 {
    1
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawTick {
    every: u32,
    #[serde(default)]
    damage: i32,
    #[serde(default)]
    status: Option<String>,
    #[serde(default)]
    status_ticks: u32,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawOnVent {
    #[serde(default)]
    damage: i32,
    #[serde(default)]
    impulse: f32,
    radius: f32,
    #[serde(default)]
    residue: Option<String>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawOnDraw {
    speed: f32,
    #[serde(default)]
    push: f32,
    #[serde(default)]
    spawn: Option<String>,
}

/// M6.5d: a field that holds the enemies inside it (Absolute Zero). Each tick while the field's age is
/// below `until`, every non-static body not of the owner's team within `radius x min(1, age / spread)` of
/// the field's centre has its hitstop raised to `until - age`: frozen (movement, actions, AI) until then,
/// still taking damage. Bodies that come in later are held too.
#[derive(Clone, Copy, Debug, PartialEq, serde::Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Hold {
    /// Ticks after spawn when the hold ends (<= lifetime).
    pub until: u32,
    /// Ticks for the radius to spread from 0 to `radius` (> 0).
    pub spread: u32,
    /// px, independent of the field's shape.
    pub radius: f32,
    /// The front's curve: radius x (age / spread)^power (Ice 01's front runs at 1.3; default 1, linear).
    #[serde(default = "linear")]
    pub power: f32,
}

fn linear() -> f32 {
    1.0
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawPhenomenon {
    pub id: String,
    shape: Shape,
    lifetime: u32,
    #[serde(default)]
    tags: Vec<String>,
    #[serde(default)]
    tick: Option<RawTick>,
    #[serde(default)]
    on_vent: Option<RawOnVent>,
    #[serde(default)]
    on_draw: Option<RawOnDraw>,
    #[serde(default)]
    on_carry: Option<OnCarry>,
    #[serde(default)]
    projectile: Option<Projectile>,
    #[serde(default)]
    flow: f32,
    #[serde(default)]
    pull: f32,
    #[serde(default)]
    permanent: bool,
    #[serde(default)]
    hold: Option<Hold>,
    #[serde(default = "yes")]
    meter: bool,
    #[serde(default)]
    source: bool,
    #[serde(default)]
    emit: Vec<RawEmit>,
    #[serde(default)]
    swirl: f32,
    #[serde(default)]
    turns_projectiles: bool,
    #[serde(default)]
    solid: bool,
    #[serde(default)]
    flow_fields: bool,
    #[serde(default)]
    max_per_owner: u32,
    #[serde(default)]
    drag: f32,
    #[serde(default)]
    settle: Option<RawSettle>,
    #[serde(default)]
    leaves: Option<String>,
}

/// Resolve tag names to a mask, reporting unknown names.
pub(crate) fn tag_mask(
    names: &[String],
    registry: &[String],
    at: &str,
    errors: &mut Vec<String>,
) -> Tags {
    let mut m = 0u32;
    for n in names {
        match registry.iter().position(|t| t == n) {
            Some(i) => m |= 1 << i,
            None => errors.push(format!("{at}: unknown tag {n:?}")),
        }
    }
    Tags(m)
}

pub(crate) fn build_statuses(raw: &[RawStatus], errors: &mut Vec<String>) -> Vec<StatusDef> {
    raw.iter()
        .enumerate()
        .map(|(i, s)| {
            if !(s.max_speed_mul > 0.0 && s.max_speed_mul <= 1.0)
                || !(0..=1_000_000).contains(&s.damage)
                || !(1..=600).contains(&s.every)
            {
                errors.push(format!(
                    "statuses[{i}] ({:?}): max_speed_mul in (0, 1], damage in [0, 1e6], every in [1, 600]",
                    s.id
                ));
            }
            StatusDef {
                name: s.id.clone(),
                max_speed_mul: s.max_speed_mul,
                damage: s.damage,
                every: s.every,
            }
        })
        .collect()
}

pub(crate) fn build_phenomena(
    raw: &[RawPhenomenon],
    tags: &[String],
    statuses: &[StatusDef],
    errors: &mut Vec<String>,
) -> Vec<PhenomenonDef> {
    let status_id = |n: &str| {
        statuses
            .iter()
            .position(|s| s.name == n)
            .map(|i| StatusId(i as u16))
    };
    let pheno_id = |n: &str| {
        raw.iter()
            .position(|p| p.id == n)
            .map(|i| PhenomenonId(i as u16))
    };
    raw.iter()
        .enumerate()
        .map(|(i, p)| {
            let at = format!("phenomena[{i}] ({:?})", p.id);
            let shape_ok = match p.shape {
                Shape::Circle { radius } => radius.is_finite() && radius > 0.0 && radius <= 512.0,
                Shape::Line { length, width } => {
                    length.is_finite() && width.is_finite() && length > 0.0 && length <= 2048.0 && width > 0.0 && width <= 512.0
                }
            };
            if !shape_ok {
                errors.push(format!("{at}: shape radius in (0, 512], or line length in (0, 2048] and width in (0, 512]"));
            }
            if !(1..=MAX_LIFETIME).contains(&p.lifetime) {
                errors.push(format!("{at}: lifetime in [1, {MAX_LIFETIME}] ticks"));
            }
            let tick = p.tick.as_ref().map(|t| {
                let status = t.status.as_deref().and_then(|n| {
                    let s = status_id(n);
                    if s.is_none() {
                        errors.push(format!("{at}: tick.status {n:?} unknown"));
                    }
                    s
                });
                if !(1..=600).contains(&t.every)
                    || !(0..=1_000_000).contains(&t.damage)
                    || t.status_ticks > MAX_LIFETIME
                    || (status.is_some() && t.status_ticks == 0)
                {
                    errors.push(format!(
                        "{at}: tick.every in [1, 600], damage in [0, 1e6], status_ticks in [1, {MAX_LIFETIME}] with a status"
                    ));
                }
                Tick {
                    every: t.every,
                    damage: t.damage,
                    status,
                    status_ticks: t.status_ticks,
                }
            });
            let on_vent = p.on_vent.as_ref().map(|v| {
                let residue = v.residue.as_deref().and_then(|n| {
                    let r = pheno_id(n);
                    if r.is_none() {
                        errors.push(format!("{at}: on_vent.residue {n:?} unknown"));
                    }
                    r
                });
                if !(0..=1_000_000).contains(&v.damage)
                    || !(0.0..=5000.0).contains(&v.impulse)
                    || !(v.radius > 0.0 && v.radius <= 1024.0)
                {
                    errors.push(format!(
                        "{at}: on_vent damage in [0, 1e6], impulse in [0, 5000], radius in (0, 1024]"
                    ));
                }
                OnVent {
                    damage: v.damage,
                    impulse: v.impulse,
                    radius: v.radius,
                    residue,
                }
            });
            let on_draw = p.on_draw.as_ref().map(|d| {
                if !(d.speed > 0.0 && d.speed <= 2000.0) || !(0.0..=5000.0).contains(&d.push) {
                    errors.push(format!("{at}: on_draw speed in (0, 2000], push in [0, 5000]"));
                }
                let spawn = d.spawn.as_deref().and_then(|n| {
                    let r = pheno_id(n);
                    if r.is_none() {
                        errors.push(format!("{at}: on_draw.spawn {n:?} unknown"));
                    }
                    r
                });
                OnDraw {
                    speed: d.speed,
                    push: d.push,
                    spawn,
                }
            });
            if let Some(c) = p.on_carry {
                if !(c.speed > 0.0 && c.speed <= 4000.0) || !(0.0..=50.0).contains(&c.drag) || !(0.0..=5000.0).contains(&c.push) {
                    errors.push(format!("{at}: on_carry speed in (0, 4000], drag in [0, 50], push in [0, 5000]"));
                }
            }
            if p.source
                && (!p.tags.is_empty()
                    || p.on_vent.is_some()
                    || p.on_draw.is_some()
                    || p.on_carry.is_some()
                    || p.permanent)
            {
                errors.push(format!(
                    "{at}: source: may not have tags, on_vent, on_draw, on_carry or permanent"
                ));
            }
            if p.solid && (p.on_draw.is_some() || p.on_carry.is_some() || p.projectile.is_some()) {
                errors.push(format!("{at}: solid may not have on_draw, on_carry or projectile"));
            }
            if !(0.0..=5000.0).contains(&p.swirl) {
                errors.push(format!("{at}: swirl in [0, 5000]"));
            }
            if p.emit.len() > MAX_EMIT_RULES {
                errors.push(format!("{at}: emit: at most {MAX_EMIT_RULES} rules"));
            }
            // A no-meter source must not recharge through a status either.
            let damaging = p.tick.as_ref().and_then(|t| t.status.as_deref()).is_some_and(|n| {
                statuses.iter().any(|d| d.name == n && d.damage > 0)
            });
            if !p.meter && damaging {
                errors.push(format!("{at}: meter false may not apply a damaging status"));
            }
            if let Some(pr) = p.projectile {
                if !(0..=1_000_000).contains(&pr.damage) || !(0.0..=5000.0).contains(&pr.impulse) {
                    errors.push(format!("{at}: projectile damage in [0, 1e6], impulse in [0, 5000]"));
                }
                if !(1..=1024).contains(&pr.max_hits) {
                    errors.push(format!("{at}: projectile max_hits in [1, 1024]"));
                }
                let fastest = p.on_carry.map_or(0.0, |c| c.speed).max(p.on_draw.as_ref().map_or(0.0, |d| d.speed));
                if fastest > p.shape.max_untunnelled_speed() {
                    errors.push(format!("{at}: projectile could tunnel: carry/draw speed {fastest} exceeds {} (2 x half-extent per tick)", p.shape.max_untunnelled_speed()));
                }
            }
            if !(0.0..=5000.0).contains(&p.flow) || !(0.0..=5000.0).contains(&p.pull) {
                errors.push(format!("{at}: flow and pull in [0, 5000]"));
            }
            let settle = p.settle.as_ref().and_then(|s| {
                let into = pheno_id(&s.into);
                match into {
                    None => errors.push(format!("{at}: settle.into {:?} unknown", s.into)),
                    Some(i) if raw[i.0 as usize].settle.is_some() => {
                        errors.push(format!("{at}: settle.into {:?} may not settle itself", s.into))
                    }
                    _ => {}
                }
                if p.projectile.is_none() || p.source || p.solid {
                    errors.push(format!("{at}: settle needs a projectile that is not a source or solid"));
                }
                into
            });
            let leaves = p.leaves.as_ref().and_then(|name| {
                let id = pheno_id(name);
                match id {
                    None => errors.push(format!("{at}: leaves {name:?} unknown")),
                    // no chains: what is left behind is a plain field
                    Some(i) if {
                        let child = &raw[i.0 as usize];
                        child.leaves.is_some() || child.source || !child.emit.is_empty()
                    } => errors.push(format!("{at}: leaves {name:?} may not leave, source or emit")),
                    _ => {}
                }
                id
            });
            if !(0.0..=20.0).contains(&p.drag) {
                errors.push(format!("{at}: drag in [0, 20]"));
            }
            if p.projectile.is_some_and(|pr| !(0.0..=90.0).contains(&pr.impulse_spread_deg)) {
                errors.push(format!("{at}: projectile impulse_spread_deg in [0, 90]"));
            }
            if p.hold.is_some_and(|h| h.spread == 0 || h.until > p.lifetime || !(0.0..=5000.0).contains(&h.radius) || !(0.25..=4.0).contains(&h.power)) {
                errors.push(format!("{at}: hold needs spread > 0, until <= lifetime, radius in [0, 5000] and power in [0.25, 4]"));
            }
            if (p.flow_fields && p.flow <= 0.0) || p.max_per_owner > 64 {
                errors.push(format!("{at}: flow_fields needs flow > 0; max_per_owner <= 64"));
            }
            PhenomenonDef {
                on_carry: p.on_carry,
                projectile: p.projectile,
                flow: p.flow,
                pull: p.pull,
                permanent: p.permanent,
                hold: p.hold,
                meter: p.meter,
                source: p.source,
                swirl: p.swirl,
                turns_projectiles: p.turns_projectiles,
                solid: p.solid,
                flow_fields: p.flow_fields,
                max_per_owner: p.max_per_owner,
                drag: p.drag,
                settle,
                leaves,
                emit: p
                    .emit
                    .iter()
                    .map(|e| {
                        let spawn = e.spawn.as_deref().and_then(|n| {
                            let r = pheno_id(n);
                            if r.is_none() {
                                errors.push(format!("{at}: emit: unknown phenomenon {n:?}"));
                            }
                            r
                        });
                        let burst_ok = e.burst.is_none_or(|b| {
                            b.radius > 0.0
                                && b.radius <= 1024.0
                                && (0..=1_000_000).contains(&b.damage)
                                && (0.0..=5000.0).contains(&b.impulse)
                        });
                        if (e.spawn.is_none() && e.burst.is_none())
                            || e.every == 0
                            || e.start == 0
                            || e.count == 0
                            || e.at.is_empty()
                            || e.at.len() > MAX_EMIT_POSITIONS
                            || e.count as usize > MAX_EMIT_POSITIONS
                            || !e.at.iter().flatten().all(|v| v.is_finite() && v.abs() <= 4096.0)
                            || !(-360.0..=360.0).contains(&e.turn_deg)
                            || !burst_ok
                        {
                            errors.push(format!(
                                "{at}: emit: needs spawn or burst, every/start/count >= 1, 1..={MAX_EMIT_POSITIONS} positions, |turn_deg| <= 360, burst radius (0, 1024], damage [0, 1e6], impulse [0, 5000]"
                            ));
                        }
                        Emit {
                            every: e.every,
                            start: e.start,
                            count: e.count,
                            at: e.at.iter().map(|&[x, y]| Vec2::new(x, y)).collect(),
                            spawn,
                            turn: e.turn_deg.to_radians(),
                            burst: e.burst,
                        }
                    })
                    .collect(),
                name: p.id.clone(),
                shape: p.shape,
                lifetime: p.lifetime,
                tags: tag_mask(&p.tags, tags, &at, errors),
                tick,
                on_vent,
                on_draw,
            }
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn line_geometry() {
        let line = Shape::Line {
            length: 200.0,
            width: 20.0,
        };
        let c = Vec2::new(100.0, 100.0);
        // Horizontal line from x 0..200 at y 100, half-thickness 10.
        assert!(line.touches(c, 0.0, Vec2::new(10.0, 112.0), 3.0));
        assert!(!line.touches(c, 0.0, Vec2::new(10.0, 120.0), 3.0));
        assert!(
            !line.touches(c, 0.0, Vec2::new(-20.0, 100.0), 3.0),
            "past the end"
        );
        // Rotated 90 degrees: now vertical through x 100.
        assert!(line.touches(c, std::f32::consts::FRAC_PI_2, Vec2::new(100.0, 10.0), 1.0));
        let circle = Shape::Circle { radius: 30.0 };
        assert!(line.overlaps(c, 0.0, &circle, Vec2::new(150.0, 135.0), 0.0));
        assert!(!line.overlaps(c, 0.0, &circle, Vec2::new(150.0, 145.0), 0.0));
        // Crossing lines overlap.
        assert!(line.overlaps(c, 0.0, &line, c, 1.0));
        assert_eq!(
            line.away(c, 0.0, Vec2::new(50.0, 140.0)),
            Vec2::new(0.0, 1.0)
        );
        assert_eq!(line.away(c, 0.0, Vec2::new(50.0, 60.0)).y, -1.0);
    }
}
