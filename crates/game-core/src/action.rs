//! Action system: data definitions (pack schema v2) and per-actor runtime state.
//! All durations are ticks. Semantics: docs/decisions/0007-input-action-semantics.md.

use crate::entity::EntityId;
use crate::pack::ElementId;
use crate::phenomena::PhenomenonId;
use crate::vec2::Vec2;
use serde::Deserialize;
use std::collections::BTreeMap;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ActionId(pub u16);
/// Index into the pack's slot list (strike, control, ... by default; data-defined).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SlotId(pub u8);

/// Slot sets are bitmasks, so at most 32 slots.
pub const MAX_SLOTS: usize = 32;
pub const MAX_PHASE_TICKS: u32 = 600;

#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(tag = "shape", rename_all = "lowercase", deny_unknown_fields)]
pub enum Hitbox {
    /// Circle centred `offset` along the aim. Progressive (R51-C01): with `offset_to` the
    /// circle travels from `offset` to `offset_to` across the active phase (a rolling
    /// front or remote eruption); with `radius_from` it grows to `radius`.
    Circle {
        offset: f32,
        radius: f32,
        damage: i32,
        #[serde(default)]
        offset_to: Option<f32>,
        #[serde(default)]
        radius_from: Option<f32>,
    },
    /// Sector of `range` and total `angle_deg`, centred on the aim. Progressive: with
    /// `range_from` the reach extends to `range` (stream, whip); `band` > 0 hits only the
    /// outer ring `range - band ..= range` (a travelling wave front); `sweep_deg` turns
    /// the sector's centre from -sweep/2 to +sweep/2 (a sweeping arc; negative reverses).
    Arc {
        range: f32,
        angle_deg: f32,
        damage: i32,
        #[serde(default)]
        range_from: Option<f32>,
        #[serde(default)]
        band: f32,
        #[serde(default)]
        sweep_deg: f32,
    },
}

impl Hitbox {
    pub fn damage(&self) -> i32 {
        match *self {
            Hitbox::Circle { damage, .. } | Hitbox::Arc { damage, .. } => damage,
        }
    }

    /// Distance from the actor beyond which nothing can be hit at any point of the
    /// active phase (before target radius).
    pub fn reach(&self) -> f32 {
        match *self {
            Hitbox::Circle {
                offset,
                radius,
                offset_to,
                radius_from,
                ..
            } => {
                offset.abs().max(offset_to.unwrap_or(0.0).abs())
                    + radius.max(radius_from.unwrap_or(0.0))
            }
            Hitbox::Arc {
                range, range_from, ..
            } => range.max(range_from.unwrap_or(0.0)),
        }
    }

    /// Active-phase progress for active tick `k` (0-based) of `active`: 0 on the first
    /// tick, 1 on the last (1 for a single-tick active phase).
    pub fn progress(k: u32, active: u32) -> f32 {
        if active <= 1 {
            1.0
        } else {
            (k as f32 / (active - 1) as f32).min(1.0)
        }
    }

    /// The static geometry at progress `p` plus the aim rotation in radians (sweep).
    /// Non-progressive hitboxes return themselves and 0 for every `p`.
    pub fn at(&self, p: f32) -> (Hitbox, f32) {
        let lerp = |a: f32, b: f32| a + (b - a) * p;
        match *self {
            Hitbox::Circle {
                offset,
                radius,
                damage,
                offset_to,
                radius_from,
            } => (
                Hitbox::Circle {
                    offset: offset_to.map_or(offset, |to| lerp(offset, to)),
                    radius: radius_from.map_or(radius, |from| lerp(from, radius)),
                    damage,
                    offset_to: None,
                    radius_from: None,
                },
                0.0,
            ),
            Hitbox::Arc {
                range,
                angle_deg,
                damage,
                range_from,
                band,
                sweep_deg,
            } => (
                Hitbox::Arc {
                    range: range_from.map_or(range, |from| lerp(from, range)),
                    angle_deg,
                    damage,
                    range_from: None,
                    band,
                    sweep_deg: 0.0,
                },
                (sweep_deg * (p - 0.5)).to_radians(),
            ),
        }
    }

    /// Progressive hit test: `hits` on the geometry at progress `p`, aim rotated by the sweep.
    pub fn hits_at(&self, p: f32, origin: Vec2, aim: Vec2, target: Vec2, target_r: f32) -> bool {
        let (h, rot) = self.at(p);
        let aim = if rot == 0.0 {
            aim
        } else {
            Vec2::from_angle(aim.y.atan2(aim.x) + rot)
        };
        h.hits(origin, aim, target, target_r)
    }

    /// `aim` must be a unit vector.
    pub fn hits(&self, origin: Vec2, aim: Vec2, target: Vec2, target_r: f32) -> bool {
        match *self {
            Hitbox::Circle { offset, radius, .. } => {
                let c = origin + aim * offset;
                (target - c).length_squared() <= (radius + target_r) * (radius + target_r)
            }
            Hitbox::Arc {
                range,
                angle_deg,
                band,
                ..
            } => {
                let d = target - origin;
                let dist = d.length();
                if dist > range + target_r || (band > 0.0 && dist < range - band - target_r) {
                    return false;
                }
                if dist < 1e-6 {
                    return true;
                }
                let half = (angle_deg * 0.5).to_radians();
                aim.dot(d) / dist >= half.cos() - 1e-6
            }
        }
    }
}

/// Movement while the action runs. `speed_mul` scales steering (0 = rooted, 1 = full);
/// a lunge overrides velocity along the aim for `lunge_ticks` from `lunge_from`.
#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Movement {
    pub speed_mul: f32,
    pub lunge_speed: f32,
    pub lunge_from: u32,
    pub lunge_ticks: u32,
    /// Ticks the lunge speed ramps up over at its start and down over at its end (M6.1b).
    pub lunge_ease_in: u32,
    pub lunge_ease_out: u32,
    /// While lunging, ignore map colliders, solid fields and other bodies, except on the
    /// last lunge tick, which resolves the landing normally. Arena bounds still apply.
    pub pass_through: bool,
    /// While this action runs, body collisions move only this body, never the other.
    pub yields: bool,
}

impl Default for Movement {
    fn default() -> Self {
        Self {
            speed_mul: 1.0,
            lunge_speed: 0.0,
            lunge_from: 0,
            lunge_ticks: 0,
            lunge_ease_in: 0,
            lunge_ease_out: 0,
            pass_through: false,
            yields: false,
        }
    }
}

/// What an action's aim means (ADR 0007: assist must respect the action's purpose).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default, Deserialize)]
#[serde(rename_all = "lowercase")]
#[repr(u8)]
pub enum AimMode {
    /// Direction toward enemies (Strike): tap = assisted auto-aim, manual = assisted override.
    #[default]
    Enemy = 0,
    /// A world position up to `point_range` away (Control/Manipulate): the aim vector's
    /// length (<= 1) is the fraction of range; tap targets the nearest enemy's position.
    Point = 1,
    /// Movement direction (Dodge): tap = current move intent, else facing. No assist.
    Movement = 2,
}

/// Core-owned impact response on a landed hit (deterministic; affects gameplay timing).
#[derive(Clone, Copy, Debug, PartialEq, Default, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct OnHit {
    /// Attacker and target freeze (no movement, no action progress) for this many ticks.
    pub hitstop: u32,
    /// Speed added to the target away from the attacker (static targets ignore it).
    pub knockback: f32,
}

/// During action-local ticks `from..=to`, pressing a slot in `into` may cancel into it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Cancel {
    pub from: u32,
    pub to: u32,
    pub into: u32,
}

/// Still holding the slot `ticks` after the press cancels into `into` (heavy/charged).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Hold {
    pub ticks: u32,
    pub into: ActionId,
}

/// Charged spell (M6.5a): the action lasts while the slot that started it is held, never
/// ending by time; on release it starts the last level whose `at` (ticks held) was reached.
/// Its own `cooldown` starts at that cast, so a dodge out of a charge costs nothing.
#[derive(Clone, Debug, PartialEq)]
pub struct Charge {
    /// (ticks held, level action), `at` strictly increasing from 0.
    pub levels: Vec<(u32, ActionId)>,
}

impl Charge {
    /// The level reached after `t` ticks held.
    pub fn level_at(&self, t: u32) -> ActionId {
        self.levels
            .iter()
            .rev()
            .find(|l| l.0 <= t)
            .unwrap_or(&self.levels[0])
            .1
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawCharge {
    levels: Vec<RawLevel>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawLevel {
    at: u32,
    into: String,
}

/// Held channel (M6.1b): while the slot that started the action is held, the action
/// stays on its last active tick (`Action::channel_tick`); releasing it moves on to
/// recovery. On channel ticks the aim steers toward the held drag (or, for movement-aim
/// actions, the move intent), targets can be hit again and outputs can fire again.
#[derive(Clone, Copy, Debug, PartialEq, Default, Deserialize)]
#[serde(default, deny_unknown_fields)]
pub struct Channel {
    /// Most the aim turns per tick while active, degrees (0 = fixed aim).
    pub turn_deg: f32,
    /// Every N channel ticks the hit list clears, so targets inside are hit again (0 = once).
    pub rehit_every: u32,
    /// Every N channel ticks non-attached outputs fire again along the current aim (0 = once).
    pub emit_every: u32,
}

/// Manipulate verb (R51-D01). Each verb reads its own consequence block on the selected
/// phenomenon. Earth Fault and Air Carry/Turn arrive in M5b.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
#[repr(u8)]
pub enum Verb {
    /// Consume an eligible field into a radial burst (Fire).
    Vent = 0,
    /// Move an eligible field as a wave toward a destination (Water).
    Draw = 1,
    /// Rupture the ground along the aim line (Earth): no source to select.
    Fault = 2,
    /// Capture eligible mobile phenomena in a sector and launch them along the aim (Air);
    /// hostile projectiles change team.
    Carry = 3,
}

impl Verb {
    /// Whether `def` defines this verb's consequence.
    pub fn consequence_of(self, def: &crate::phenomena::PhenomenonDef) -> bool {
        match self {
            Verb::Vent => def.on_vent.is_some(),
            Verb::Draw => def.on_draw.is_some(),
            Verb::Fault => false,
            Verb::Carry => def.on_carry.is_some(),
        }
    }
}

/// Modest effect when a Manipulate finds no eligible source.
#[derive(Clone, Copy, Debug, PartialEq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Burst {
    pub radius: f32,
    #[serde(default)]
    pub damage: i32,
    #[serde(default)]
    pub impulse: f32,
}

/// Earth Fault rupture: a segment from `offset` to `offset + length` along the aim.
/// Actors touching it (within `width / 2`) are shoved away from its axis by
/// `impulse / mass` and damaged; `spawn` (a line phenomenon) marks the rupture.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Rupture {
    pub length: f32,
    pub width: f32,
    pub offset: f32,
    pub damage: i32,
    pub impulse: f32,
    pub spawn: Option<PhenomenonId>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawRupture {
    length: f32,
    width: f32,
    #[serde(default = "rupture_offset")]
    offset: f32,
    #[serde(default)]
    damage: i32,
    #[serde(default)]
    impulse: f32,
    #[serde(default)]
    spawn: Option<String>,
}

fn rupture_offset() -> f32 {
    20.0
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Manipulate {
    pub verb: Verb,
    /// Tags that make a phenomenon eligible (any of them).
    pub eligible: crate::phenomena::Tags,
    pub select_range: f32,
    pub standalone: Option<Burst>,
    /// Fault only.
    pub rupture: Option<Rupture>,
}

/// Where an action output is placed.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum OutputWhere {
    /// The action's aim point (point aim: the resolved target spot; otherwise the actor).
    AimPoint,
    /// The actor's position.
    Actor,
}

/// Spawn `count` phenomena at the start of the active phase (M5): the first at `where` +
/// aim * `offset`, then each `spacing` further along the aim (a lane of fields).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Output {
    pub phenomenon: PhenomenonId,
    pub at: OutputWhere,
    pub offset: f32,
    pub count: u32,
    pub spacing: f32,
    /// Initial speed along the aim (projectiles); 0 = stationary.
    pub speed: f32,
    /// Orientation relative to the aim, radians (velocity still follows the aim).
    pub turn: f32,
    /// The field follows the caster at `offset` along the current aim and ends when the
    /// action leaves its active phase (M6.1b). Fires once, never on re-emission.
    pub attach: bool,
    /// Fires when the action leaves its active phase (a held channel: on release), not
    /// at its start; an interrupted action never fires it. M6.1d.
    pub after_active: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum Phase {
    Windup = 1,
    Active = 2,
    Recovery = 3,
}

#[derive(Clone, Debug)]
pub struct Action {
    pub name: String,
    pub windup: u32,
    pub active: u32,
    pub recovery: u32,
    pub hitbox: Option<Hitbox>,
    pub movement: Movement,
    pub cancels: Vec<Cancel>,
    pub combo_next: Option<ActionId>,
    /// Ticks after the action ends during which the same slot continues the combo.
    pub combo_window: u32,
    pub hold: Option<Hold>,
    pub invulnerable: Option<(u32, u32)>,
    pub cooldown: u32,
    pub meter_cost: f32,
    pub aim: AimMode,
    /// Max target distance for `AimMode::Point`.
    pub point_range: f32,
    /// Target search distance for `AimMode::Enemy` in place of `rules.auto_aim_range` (M6.4e).
    pub aim_range: Option<f32>,
    pub on_hit: OnHit,
    /// Element-specific versions of this action (element -> action). Starting this action
    /// with that element active starts the variant instead; combos keep following the base.
    pub variants: Vec<(ElementId, ActionId)>,
    pub outputs: Vec<Output>,
    /// Present for Manipulate actions: executes once at the start of the active phase.
    pub manipulate: Option<Manipulate>,
    pub channel: Option<Channel>,
    pub charge: Option<Charge>,
}

impl Action {
    /// The action to start for `element`: its variant if one exists, else itself.
    pub fn variant_for(&self, me: ActionId, element: Option<ElementId>) -> ActionId {
        element
            .and_then(|el| self.variants.iter().find(|(e, _)| *e == el))
            .map_or(me, |&(_, a)| a)
    }

    pub fn total(&self) -> u32 {
        self.windup + self.active + self.recovery
    }

    pub fn phase_at(&self, t: u32) -> Option<Phase> {
        if t < self.windup {
            Some(Phase::Windup)
        } else if t < self.windup + self.active {
            Some(Phase::Active)
        } else if t < self.total() {
            Some(Phase::Recovery)
        } else {
            None
        }
    }

    pub fn can_cancel_into(&self, t: u32, slot: SlotId) -> bool {
        self.cancels
            .iter()
            .any(|c| c.from <= t && t <= c.to && c.into & (1 << slot.0) != 0)
    }

    pub fn invulnerable_at(&self, t: u32) -> bool {
        self.invulnerable.is_some_and(|(a, b)| a <= t && t <= b)
    }

    /// The tick a held channel stays on (its last active tick).
    pub fn channel_tick(&self) -> Option<u32> {
        self.channel
            .filter(|_| self.active > 0)
            .map(|_| self.windup + self.active - 1)
    }

    pub fn lunging_at(&self, t: u32) -> bool {
        let m = &self.movement;
        m.lunge_ticks > 0 && t >= m.lunge_from && t < m.lunge_from + m.lunge_ticks
    }

    /// Lunge speed at `t` (0 when not lunging), with the ease ramps applied.
    pub fn lunge_speed_at(&self, t: u32) -> f32 {
        if !self.lunging_at(t) {
            return 0.0;
        }
        let m = &self.movement;
        let (k, n) = ((t - m.lunge_from) as f32, m.lunge_ticks as f32);
        let ramp = |len: u32, x: f32| {
            if len == 0 {
                1.0
            } else {
                (x / len as f32).min(1.0)
            }
        };
        m.lunge_speed * ramp(m.lunge_ease_in, k + 1.0) * ramp(m.lunge_ease_out, n - k)
    }

    /// Ignoring obstacles and bodies at `t`: a pass-through lunge, except its last tick.
    pub fn passing_at(&self, t: u32) -> bool {
        self.movement.pass_through && self.lunging_at(t) && self.lunging_at(t + 1)
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawAction {
    id: String,
    windup: u32,
    active: u32,
    recovery: u32,
    #[serde(default)]
    hitbox: Option<Hitbox>,
    #[serde(default)]
    movement: Movement,
    #[serde(default)]
    cancels: Vec<RawCancel>,
    #[serde(default)]
    combo_next: Option<String>,
    #[serde(default)]
    combo_window: u32,
    #[serde(default)]
    hold: Option<RawHold>,
    #[serde(default)]
    invulnerable: Option<[u32; 2]>,
    #[serde(default)]
    cooldown: u32,
    #[serde(default)]
    meter_cost: f32,
    #[serde(default)]
    aim: AimMode,
    #[serde(default)]
    point_range: f32,
    #[serde(default)]
    aim_range: Option<f32>,
    #[serde(default)]
    on_hit: OnHit,
    #[serde(default)]
    variants: BTreeMap<String, String>,
    #[serde(default)]
    outputs: Vec<RawOutput>,
    #[serde(default)]
    manipulate: Option<RawManipulate>,
    #[serde(default)]
    channel: Option<Channel>,
    #[serde(default)]
    charge: Option<RawCharge>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawManipulate {
    verb: Verb,
    #[serde(default)]
    eligible: Vec<String>,
    #[serde(default)]
    rupture: Option<RawRupture>,
    #[serde(default = "select_range")]
    select_range: f32,
    #[serde(default)]
    standalone: Option<Burst>,
}

fn select_range() -> f32 {
    260.0
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawOutput {
    spawn: String,
    #[serde(default = "aim_point")]
    at: OutputWhere,
    #[serde(default)]
    offset: f32,
    #[serde(default = "one")]
    count: u32,
    #[serde(default)]
    spacing: f32,
    #[serde(default)]
    speed: f32,
    #[serde(default)]
    turn_deg: f32,
    #[serde(default)]
    attach: bool,
    #[serde(default)]
    after_active: bool,
}

fn aim_point() -> OutputWhere {
    OutputWhere::AimPoint
}
fn one() -> u32 {
    1
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawCancel {
    from: u32,
    to: u32,
    into: Vec<String>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawHold {
    ticks: u32,
    into: String,
}

impl RawAction {
    pub(crate) fn id(&self) -> &str {
        &self.id
    }
}

/// Validate raw actions against slot names, action names and the meter cap.
pub(crate) fn build_actions(
    raw: &[RawAction],
    slots: &[String],
    meter_max: f32,
    elements: &[String],
    phenomena: &[crate::phenomena::PhenomenonDef],
    tags: &[String],
    errors: &mut Vec<String>,
) -> Vec<Action> {
    let action_id = |name: &str| {
        raw.iter()
            .position(|a| a.id == name)
            .map(|i| ActionId(i as u16))
    };
    let mut out = Vec::with_capacity(raw.len());
    for (i, a) in raw.iter().enumerate() {
        let at = format!("actions[{i}] ({:?})", a.id);
        let mut err = |m: String| errors.push(format!("{at}: {m}"));
        let total = a.windup as u64 + a.active as u64 + a.recovery as u64;
        if total == 0 {
            err("windup + active + recovery must be >= 1".into());
        }
        for (n, v) in [
            ("windup", a.windup),
            ("active", a.active),
            ("recovery", a.recovery),
        ] {
            if v > MAX_PHASE_TICKS {
                err(format!("{n} {v} exceeds {MAX_PHASE_TICKS} ticks"));
            }
        }
        if let Some(h) = &a.hitbox {
            if a.active == 0 {
                err("hitbox requires active > 0".into());
            }
            // Progressive hitboxes must not skip space between ticks: per-tick travel is
            // bounded by the shape's own extent, so every point along the path is covered.
            let steps = a.active.saturating_sub(1).max(1) as f32;
            let (geom_ok, dmg) = match *h {
                Hitbox::Circle {
                    offset,
                    radius,
                    damage,
                    offset_to,
                    radius_from,
                } => {
                    let r_min = radius.min(radius_from.unwrap_or(radius));
                    let to = offset_to.unwrap_or(offset);
                    (
                        offset.is_finite()
                            && offset.abs() <= 512.0
                            && to.is_finite()
                            && to.abs() <= 1024.0
                            && radius > 0.0
                            && radius <= 512.0
                            && r_min > 0.0
                            && (to - offset).abs() / steps <= 2.0 * r_min,
                        damage,
                    )
                }
                Hitbox::Arc {
                    range,
                    angle_deg,
                    damage,
                    range_from,
                    band,
                    sweep_deg,
                } => {
                    let from = range_from.unwrap_or(range);
                    (
                        range > 0.0
                            && range <= 1024.0
                            && from > 0.0
                            && from <= 1024.0
                            && angle_deg > 0.0
                            && angle_deg <= 360.0
                            && (0.0..=range.min(from)).contains(&band)
                            && (band == 0.0 || (range - from).abs() / steps <= band)
                            && sweep_deg.abs() <= 360.0
                            && sweep_deg.abs() / steps <= angle_deg,
                        damage,
                    )
                }
            };
            if !geom_ok {
                err("hitbox geometry out of range".into());
            }
            let progressive = match *h {
                Hitbox::Circle {
                    offset_to,
                    radius_from,
                    ..
                } => offset_to.is_some() || radius_from.is_some(),
                Hitbox::Arc {
                    range_from,
                    sweep_deg,
                    ..
                } => range_from.is_some() || sweep_deg != 0.0,
            };
            if progressive && a.active < 2 {
                err("progressive hitbox needs active >= 2".into());
            }
            if !(0..=1_000_000).contains(&dmg) {
                err(format!("hitbox damage {dmg} out of range [0, 1000000]"));
            }
        }
        let m = &a.movement;
        if !(0.0..=4.0).contains(&m.speed_mul) || !(0.0..=10_000.0).contains(&m.lunge_speed) {
            err("movement speed_mul must be in [0, 4] and lunge_speed in [0, 10000]".into());
        }
        if m.lunge_ease_in.saturating_add(m.lunge_ease_out) > m.lunge_ticks {
            err("movement lunge_ease_in + lunge_ease_out must be <= lunge_ticks".into());
        }
        let mut cancels = Vec::new();
        for (ci, c) in a.cancels.iter().enumerate() {
            if c.from > c.to || c.to as u64 >= total.max(1) {
                err(format!(
                    "cancels[{ci}]: window {}..={} outside action",
                    c.from, c.to
                ));
            }
            let mut mask = 0u32;
            for s in &c.into {
                match slots.iter().position(|x| x == s) {
                    Some(si) => mask |= 1 << si,
                    None => err(format!("cancels[{ci}]: unknown slot {s:?}")),
                }
            }
            cancels.push(Cancel {
                from: c.from,
                to: c.to,
                into: mask,
            });
        }
        let combo_next = a.combo_next.as_deref().and_then(|n| {
            let id = action_id(n);
            if id.is_none() {
                errors.push(format!("{at}: unknown combo_next {n:?}"));
            }
            id
        });
        let hold = a.hold.as_ref().and_then(|h| {
            let id = action_id(&h.into);
            match id {
                None => errors.push(format!("{at}: unknown hold.into {:?}", h.into)),
                Some(_) if h.ticks == 0 => errors.push(format!("{at}: hold.ticks must be >= 1")),
                _ => {}
            }
            id.map(|into| Hold {
                ticks: h.ticks,
                into,
            })
        });
        if let Some([x, y]) = a.invulnerable {
            if x > y || y as u64 >= total.max(1) {
                errors.push(format!("{at}: invulnerable {x}..={y} outside action"));
            }
        }
        let charge = a.charge.as_ref().map(|ch| {
            let ats: Vec<u32> = ch.levels.iter().map(|l| l.at).collect();
            if !(1..=4).contains(&ats.len()) || ats[0] != 0 || ats.windows(2).any(|w| w[0] >= w[1])
            {
                errors.push(format!(
                    "{at}: charge needs 1-4 levels, `at` strictly increasing from 0"
                ));
            }
            if !a.outputs.is_empty()
                || a.manipulate.is_some()
                || a.hold.is_some()
                || a.combo_next.is_some()
                || a.meter_cost != 0.0
                || !a.variants.is_empty()
                || a.channel.is_some()
            {
                errors.push(format!(
                    "{at}: a charge has no outputs, manipulate, hold, combo_next, meter_cost, \
                     variants or channel"
                ));
            }
            let levels = ch
                .levels
                .iter()
                .filter_map(|l| {
                    let id = action_id(&l.into);
                    if id.is_none() {
                        errors.push(format!("{at}: unknown charge level {:?}", l.into));
                    }
                    Some((l.at, id?))
                })
                .collect();
            Charge { levels }
        });
        if let Some(ch) = &a.channel {
            if a.active == 0
                || !(0.0..=180.0).contains(&ch.turn_deg)
                || ch.rehit_every > 3600
                || ch.emit_every > 3600
                || (ch.emit_every > 0 && a.outputs.is_empty())
            {
                errors.push(format!(
                    "{at}: channel needs active > 0, turn_deg in [0, 180], rehit_every and \
                     emit_every <= 3600, and outputs to emit"
                ));
            }
            // A held action must never be invulnerable for as long as it is held.
            let channel_tick = a.windup + a.active.max(1) - 1;
            if a.invulnerable.is_some_and(|[_, y]| y >= channel_tick) {
                errors.push(format!(
                    "{at}: invulnerable must end before the channel tick {channel_tick}"
                ));
            }
        }
        if a.aim == AimMode::Point && !(a.point_range > 0.0 && a.point_range <= 1024.0) {
            errors.push(format!(
                "{at}: aim \"point\" requires point_range in (0, 1024]"
            ));
        }
        if a.aim_range
            .is_some_and(|r| a.aim != AimMode::Enemy || !(r > 0.0 && r <= 1024.0))
        {
            errors.push(format!(
                "{at}: aim_range must be in (0, 1024] and needs aim \"enemy\""
            ));
        }
        if a.on_hit.hitstop > 30 || !(0.0..=5000.0).contains(&a.on_hit.knockback) {
            errors.push(format!(
                "{at}: on_hit hitstop <= 30 ticks and knockback in [0, 5000]"
            ));
        }
        if !(0.0..=meter_max).contains(&a.meter_cost) {
            errors.push(format!(
                "{at}: meter_cost {} out of range [0, {meter_max}]",
                a.meter_cost
            ));
        }
        let mut variants = Vec::new();
        for (el, act) in &a.variants {
            match (elements.iter().position(|e| e == el), action_id(act)) {
                (None, _) => errors.push(format!("{at}: variants: unknown element {el:?}")),
                (_, None) => errors.push(format!("{at}: variants: unknown action {act:?}")),
                (Some(e), Some(v)) => {
                    if !raw[v.0 as usize].variants.is_empty() {
                        errors.push(format!(
                            "{at}: variant {act:?} must not have variants itself"
                        ));
                    }
                    variants.push((ElementId(e as u16), v));
                }
            }
        }
        let mut outputs = Vec::new();
        for (oi, o) in a.outputs.iter().enumerate() {
            let p = phenomena.iter().position(|n| n.name == o.spawn);
            if p.is_none() {
                errors.push(format!(
                    "{at}: outputs[{oi}]: unknown phenomenon {:?}",
                    o.spawn
                ));
            }
            if !(1..=8).contains(&o.count)
                || !(o.offset.is_finite() && o.offset.abs() <= 1024.0)
                || !(0.0..=512.0).contains(&o.spacing)
                || !(0.0..=4000.0).contains(&o.speed)
                || !(-360.0..=360.0).contains(&o.turn_deg)
            {
                errors.push(format!(
                    "{at}: outputs[{oi}]: count in [1, 8], |offset| <= 1024, spacing in [0, 512], speed in [0, 4000], |turn_deg| <= 360"
                ));
            }
            if o.attach && (o.speed != 0.0 || o.at != OutputWhere::Actor || o.count != 1) {
                errors.push(format!(
                    "{at}: outputs[{oi}]: attach needs speed 0, at \"actor\" and count 1"
                ));
            }
            if o.after_active && (o.attach || a.active == 0 || a.recovery == 0) {
                errors.push(format!(
                    "{at}: outputs[{oi}]: after_active needs active and recovery phases and no attach"
                ));
            }
            if let Some(d) = p.map(|i| &phenomena[i]).filter(|_| o.attach) {
                // An attached field is moved only by its caster: nothing that moves, blocks
                // or transforms fields on its own (walls never move; tags would let
                // reactions and Manipulate verbs select it).
                if d.solid
                    || d.projectile.is_some()
                    || d.on_draw.is_some()
                    || d.on_carry.is_some()
                    || d.tags.0 != 0
                {
                    errors.push(format!(
                        "{at}: outputs[{oi}]: attach target {:?} may not be solid, a projectile, \
                         have on_draw or on_carry, or have tags",
                        o.spawn
                    ));
                }
            }
            if let Some(d) = p.map(|i| &phenomena[i]) {
                if d.projectile.is_some() && o.speed > d.shape.max_untunnelled_speed() {
                    errors.push(format!(
                        "{at}: outputs[{oi}]: projectile {:?} launched at {} could tunnel (max {})",
                        o.spawn,
                        o.speed,
                        d.shape.max_untunnelled_speed()
                    ));
                }
                if d.solid && o.speed > 0.0 {
                    errors.push(format!(
                        "{at}: outputs[{oi}]: solid phenomenon {:?} cannot be launched (speed > 0)",
                        o.spawn
                    ));
                }
            }
            outputs.push(Output {
                phenomenon: PhenomenonId(p.unwrap_or(0) as u16),
                at: o.at,
                offset: o.offset,
                count: o.count,
                spacing: o.spacing,
                speed: o.speed,
                turn: o.turn_deg.to_radians(),
                attach: o.attach,
                after_active: o.after_active,
            });
        }
        let manipulate = a.manipulate.as_ref().map(|m| {
            let eligible = crate::phenomena::tag_mask(&m.eligible, tags, &format!("{at}: manipulate"), errors);
            let fault = m.verb == Verb::Fault;
            if (!fault && eligible.0 == 0)
                || (fault != m.rupture.is_some())
                || !(m.select_range > 0.0 && m.select_range <= 2048.0)
                || a.active == 0
            {
                errors.push(format!(
                    "{at}: manipulate needs eligible tags (vent/draw) or a rupture (fault only), \
                     select_range in (0, 2048] and active > 0"
                ));
            }
            let rupture = m.rupture.as_ref().map(|r| {
                let spawn = r.spawn.as_deref().and_then(|n| {
                    let p = phenomena.iter().position(|x| x.name == n);
                    if p.is_none() {
                        errors.push(format!("{at}: rupture.spawn {n:?} unknown"));
                    }
                    p.map(|i| PhenomenonId(i as u16))
                });
                if !(r.length > 0.0 && r.length <= 2048.0)
                    || !(r.width > 0.0 && r.width <= 512.0)
                    || !(0.0..=1024.0).contains(&r.offset)
                    || !(0..=1_000_000).contains(&r.damage)
                    || !(0.0..=5000.0).contains(&r.impulse)
                {
                    errors.push(format!("{at}: rupture out of range"));
                }
                Rupture {
                    length: r.length,
                    width: r.width,
                    offset: r.offset,
                    damage: r.damage,
                    impulse: r.impulse,
                    spawn,
                }
            });
            if let Some(b) = m.standalone {
                if !(b.radius > 0.0 && b.radius <= 1024.0)
                    || !(0..=1_000_000).contains(&b.damage)
                    || !(0.0..=5000.0).contains(&b.impulse)
                {
                    errors.push(format!("{at}: manipulate.standalone out of range"));
                }
            }
            // Bounded, explicit eligibility: every phenomenon this verb can select must
            // define the verb's consequence.
            for p in phenomena.iter().filter(|p| p.tags.intersects(eligible)) {
                if !m.verb.consequence_of(p) {
                    errors.push(format!(
                        "{at}: manipulate {:?} can select {:?}, which defines no consequence for it",
                        m.verb, p.name
                    ));
                }
            }
            Manipulate {
                verb: m.verb,
                eligible,
                select_range: m.select_range,
                standalone: m.standalone,
                rupture,
            }
        });
        out.push(Action {
            variants,
            outputs,
            manipulate,
            name: a.id.clone(),
            windup: a.windup,
            active: a.active,
            recovery: a.recovery,
            hitbox: a.hitbox,
            movement: a.movement,
            cancels,
            combo_next,
            combo_window: a.combo_window,
            hold,
            invulnerable: a.invulnerable.map(|[x, y]| (x, y)),
            cooldown: a.cooldown,
            meter_cost: a.meter_cost,
            aim: a.aim,
            point_range: a.point_range,
            aim_range: a.aim_range,
            on_hit: a.on_hit,
            channel: a.channel,
            charge: charge.filter(|c| !c.levels.is_empty()),
        });
    }
    for a in &out {
        let nested = a
            .charge
            .iter()
            .flat_map(|c| &c.levels)
            .any(|&(_, l)| out.get(l.0 as usize).is_some_and(|d| d.charge.is_some()));
        if nested {
            errors.push(format!(
                "actions ({:?}): a charge level cannot charge",
                a.name
            ));
        }
    }
    // Readiness and cost come from the resolved (variant) action, so a variant with a
    // cheaper cost would be a discounted or free Ultimate (R51-C02).
    for a in &out {
        for &(_, v) in &a.variants {
            if let Some(var) = out.get(v.0 as usize) {
                if var.meter_cost != a.meter_cost {
                    errors.push(format!(
                        "actions ({:?}): variant {:?}: meter_cost must match the base action ({})",
                        a.name, var.name, a.meter_cost
                    ));
                }
            }
        }
    }
    out
}

// --- runtime state (per actor) ---

#[derive(Clone, Debug, PartialEq)]
pub struct ActionInstance {
    pub action: ActionId,
    pub slot: SlotId,
    /// Ticks elapsed since the action started (0 on its first tick).
    pub t: u32,
    /// Unit vector, resolved at start (auto-aim or manual); manual re-aim allowed in windup.
    pub aim: Vec2,
    /// Point-mode distance along `aim` (0 for other modes).
    pub reach: f32,
    /// Entity the aim resolved onto, if any (combo target continuity).
    pub target: Option<EntityId>,
    /// Element bound at wind-up start; later swaps never change it.
    pub element: Option<ElementId>,
    /// The slot that started it is still held (drives hold upgrades).
    pub held: bool,
    /// Chain position this instance plays (equals `action` unless it is an element
    /// variant): combo continuation follows the base chain across element swaps.
    pub base: ActionId,
    /// Outputs due now have been emitted: at the start of the active phase, again on
    /// channel ticks with `emit_every`, and once more on leaving it for `after_active`.
    pub outputs_done: bool,
    /// Ticks spent held on the channel tick (M6.1b). One per tick: a u32 wraps only
    /// after ~2.27 years held at 60 Hz, so no saturation (overflow policy, PR #18).
    pub ct: u32,
    /// Channel steering target from drags on this instance's own slot (zero: keep the
    /// current aim). Instance-local, so other slots and earlier holds never steer it,
    /// and the archetype's single `held_aim` stays with its hold slot (M6 invariant).
    pub steer: Vec2,
    /// Fields this instance attached: (field, offset along aim, turn). They follow it
    /// while it is active and end when it leaves its active phase.
    pub attached: Vec<(crate::field::FieldId, f32, f32)>,
    /// Targets already hit by this instance (each at most once).
    pub hit: Vec<EntityId>,
    /// Tick of this instance's first landed hit: the only tick that freezes the attacker.
    pub first_hit_tick: Option<u64>,
    /// Identity of this instance, unique within one world (`World::next_action_serial`):
    /// presentation identity for events and the bridge. Not gameplay state, not hashed.
    pub serial: u32,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Buffered {
    pub slot: SlotId,
    pub aim: Vec2,
    pub ticks_left: u32,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Combo {
    pub slot: SlotId,
    pub next: ActionId,
    /// Target of the finished action, preferred by the next link (target continuity).
    pub target: Option<EntityId>,
    /// Last tick (inclusive) the combo can continue.
    pub until: u64,
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct ActionState {
    pub current: Option<ActionInstance>,
    pub buffer: Option<Buffered>,
    /// Bitmask of held slots.
    pub held: u32,
    /// Latest aim given for a slot that can repeat; repeats use it (zero = assisted). A press
    /// of such a slot resets it, so aim never carries from one hold into the next.
    pub held_aim: Vec2,
    /// The slot `held_aim` belongs to: the last one pressed, which is the one that repeats.
    /// Two slots can repeat with Simple off (M6.4e).
    pub held_aim_slot: Option<SlotId>,
    /// (action, first tick it is ready again), sorted by action id.
    pub cooldowns: Vec<(ActionId, u64)>,
    pub combo: Option<Combo>,
    pub meter: f32,
    /// The archetype's `simple` rule applies (M6.4e). On at spawn; no effect without a rule.
    pub simple_attack: bool,
    /// This actor's slot table (M6.5a): the archetype's at spawn; `EquipSpell` rebinds the
    /// spell slots. Every press reads this, never the archetype's table.
    pub slots: Vec<Option<ActionId>>,
}

impl ActionState {
    pub fn ready_at(&self, action: ActionId) -> u64 {
        self.cooldowns
            .iter()
            .find(|(a, _)| *a == action)
            .map_or(0, |&(_, t)| t)
    }

    pub fn set_ready_at(&mut self, action: ActionId, tick: u64) {
        match self.cooldowns.binary_search_by_key(&action, |&(a, _)| a) {
            Ok(i) => self.cooldowns[i].1 = tick,
            Err(i) => self.cooldowns.insert(i, (action, tick)),
        }
    }

    /// Forget every held slot and the buffered press; a running channel ends.
    pub fn drop_held_input(&mut self) {
        self.held = 0;
        self.buffer = None;
        if let Some(cur) = self.current.as_mut() {
            cur.held = false;
        }
    }

    pub fn is_held(&self, slot: SlotId) -> bool {
        self.held & (1 << slot.0) != 0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn arc_hits_inside_angle_and_range_only() {
        let h = Hitbox::Arc {
            range: 50.0,
            angle_deg: 90.0,
            damage: 1,
            range_from: None,
            band: 0.0,
            sweep_deg: 0.0,
        };
        let o = Vec2::ZERO;
        let aim = Vec2::new(1.0, 0.0);
        assert!(h.hits(o, aim, Vec2::new(40.0, 0.0), 1.0));
        assert!(h.hits(o, aim, Vec2::new(30.0, 29.0), 1.0)); // ~44 deg
        assert!(!h.hits(o, aim, Vec2::new(10.0, 30.0), 1.0)); // ~72 deg
        assert!(!h.hits(o, aim, Vec2::new(60.0, 0.0), 5.0));
        assert!(h.hits(o, aim, Vec2::new(54.0, 0.0), 5.0)); // target radius counts
        assert!(!h.hits(o, aim, Vec2::new(-20.0, 0.0), 1.0));
    }

    #[test]
    fn circle_offset_along_aim() {
        let h = Hitbox::Circle {
            offset: 30.0,
            radius: 10.0,
            damage: 1,
            offset_to: None,
            radius_from: None,
        };
        let aim = Vec2::new(0.0, 1.0);
        assert!(h.hits(Vec2::ZERO, aim, Vec2::new(0.0, 35.0), 0.0));
        assert!(!h.hits(Vec2::ZERO, aim, Vec2::new(0.0, -30.0), 0.0));
    }

    #[test]
    fn progressive_geometry_travels_extends_and_sweeps() {
        let aim = Vec2::new(1.0, 0.0);
        let o = Vec2::ZERO;
        // Rolling front: a circle travelling 40 -> 200.
        let front = Hitbox::Circle {
            offset: 40.0,
            radius: 30.0,
            damage: 1,
            offset_to: Some(200.0),
            radius_from: None,
        };
        assert!(front.hits_at(0.0, o, aim, Vec2::new(40.0, 0.0), 0.0));
        assert!(!front.hits_at(0.0, o, aim, Vec2::new(200.0, 0.0), 0.0));
        assert!(front.hits_at(1.0, o, aim, Vec2::new(200.0, 0.0), 0.0));
        assert!(!front.hits_at(1.0, o, aim, Vec2::new(40.0, 0.0), 0.0));
        assert_eq!(front.reach(), 230.0);
        // Travelling ring: only the outer band hits.
        let wave = Hitbox::Arc {
            range: 240.0,
            angle_deg: 60.0,
            damage: 1,
            range_from: Some(60.0),
            band: 40.0,
            sweep_deg: 0.0,
        };
        assert!(wave.hits_at(0.0, o, aim, Vec2::new(50.0, 0.0), 0.0));
        assert!(
            !wave.hits_at(1.0, o, aim, Vec2::new(50.0, 0.0), 0.0),
            "the front has passed"
        );
        assert!(wave.hits_at(1.0, o, aim, Vec2::new(230.0, 0.0), 0.0));
        assert_eq!(wave.reach(), 240.0);
        // Sweep: a 40 deg window turning across 120 deg.
        let sweep = Hitbox::Arc {
            range: 100.0,
            angle_deg: 40.0,
            damage: 1,
            range_from: None,
            band: 0.0,
            sweep_deg: 120.0,
        };
        let up = Vec2::from_angle(55f32.to_radians()) * 80.0;
        assert!(!sweep.hits_at(0.0, o, aim, up, 0.0));
        assert!(sweep.hits_at(1.0, o, aim, up, 0.0));
        // Static hitboxes are unchanged at every progress.
        let s = Hitbox::Arc {
            range: 50.0,
            angle_deg: 90.0,
            damage: 1,
            range_from: None,
            band: 0.0,
            sweep_deg: 0.0,
        };
        assert_eq!(s.at(0.0), (s, 0.0));
        assert_eq!(Hitbox::progress(0, 1), 1.0);
        assert_eq!(Hitbox::progress(2, 5), 0.5);
    }

    #[test]
    fn phases_and_windows() {
        let a = Action {
            name: "x".into(),
            windup: 2,
            active: 3,
            recovery: 4,
            hitbox: None,
            movement: Movement::default(),
            cancels: vec![Cancel {
                from: 5,
                to: 7,
                into: 0b10,
            }],
            combo_next: None,
            combo_window: 0,
            hold: None,
            invulnerable: Some((1, 2)),
            cooldown: 0,
            meter_cost: 0.0,
            aim: AimMode::Enemy,
            point_range: 0.0,
            aim_range: None,
            on_hit: OnHit::default(),
            variants: Vec::new(),
            outputs: Vec::new(),
            manipulate: None,
            channel: None,
            charge: None,
        };
        let phases: Vec<_> = (0..10).map(|t| a.phase_at(t)).collect();
        use Phase::*;
        assert_eq!(
            phases,
            vec![
                Some(Windup),
                Some(Windup),
                Some(Active),
                Some(Active),
                Some(Active),
                Some(Recovery),
                Some(Recovery),
                Some(Recovery),
                Some(Recovery),
                None
            ]
        );
        assert!(!a.can_cancel_into(4, SlotId(1)));
        assert!(a.can_cancel_into(5, SlotId(1)));
        assert!(!a.can_cancel_into(6, SlotId(0)));
        assert!(a.invulnerable_at(2) && !a.invulnerable_at(3));
    }
}
