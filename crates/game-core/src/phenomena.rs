//! Phenomenon (field) and status definitions, pack schema v4 (M5). Data only; the
//! runtime store lives in `field.rs`.
//!
//! Properties are a bounded tag registry (≤ 32, a bitmask). Tags decide eligibility for
//! reactions and Manipulate verbs (R51-D01); per-phenomenon consequence blocks
//! (`on_vent`, `on_draw`) decide what happens, through shared primitives.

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
    Circle { radius: f32 },
}

impl Shape {
    /// Broad-phase reach from the field's position.
    pub fn reach(&self) -> f32 {
        match *self {
            Shape::Circle { radius } => radius,
        }
    }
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
            let Shape::Circle { radius } = p.shape;
            if !(radius.is_finite() && radius > 0.0 && radius <= 512.0) {
                errors.push(format!("{at}: shape radius in (0, 512]"));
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
                OnDraw {
                    speed: d.speed,
                    push: d.push,
                }
            });
            PhenomenonDef {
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
