//! Data-defined AI (pack schema v3): movement classes, per-archetype brains and pressure
//! profiles. The think pass (in `brain.rs`) turns these into ordinary commands (ADR 0006).

use crate::action::SlotId;
use serde::Deserialize;
use std::collections::BTreeMap;

#[derive(Clone, Debug, PartialEq)]
pub struct NavClass {
    pub name: String,
    /// Actor clearance used to derive walkable cells (usually its radius).
    pub clearance: f32,
}

/// Per-archetype AI. Roles are data labels used by pressure caps (swarm, rusher, ...).
#[derive(Clone, Debug, PartialEq)]
pub struct AiDef {
    pub nav_class: u8,
    pub role: u8,
    pub attack_slot: SlotId,
    /// Edge-to-edge distance to the target at which the actor may start its attack.
    pub attack_range: f32,
    /// The attack needs an obstacle-free segment to the target (melee bites, lunges).
    /// An actor in range but blocked navigates instead of attacking. False is reserved for
    /// future abilities that intentionally pass obstacles.
    pub attack_needs_clear_path: bool,
}

/// Attack pressure, authored independently of population (M4 R03-D01/R03-D03).
#[derive(Clone, Debug, PartialEq)]
pub struct Pressure {
    pub name: String,
    /// Max attackers committed (windup or active) against one target at once.
    pub max_attackers: u32,
    /// Per role: max committed attackers of that role against one target (index = role).
    pub role_caps: Vec<u32>,
    /// Minimum ticks between two admitted attack starts against the same target.
    pub attack_gap_ticks: u32,
    /// How long an actor keeps its target before re-reading the nearest goal.
    pub retarget_ticks: u32,
}

impl Pressure {
    /// Unbounded profile used when a pack defines none.
    pub fn unbounded(roles: usize) -> Self {
        Self {
            name: "unbounded".into(),
            max_attackers: u32::MAX,
            role_caps: vec![u32::MAX; roles],
            attack_gap_ticks: 0,
            retarget_ticks: 30,
        }
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawNavClass {
    pub id: String,
    pub clearance: f32,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawAi {
    pub nav_class: String,
    pub role: String,
    pub attack_slot: String,
    pub attack_range: f32,
    #[serde(default = "yes")]
    pub attack_needs_clear_path: bool,
}

fn yes() -> bool {
    true
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawPressure {
    pub id: String,
    pub max_attackers: u32,
    #[serde(default)]
    pub role_caps: BTreeMap<String, u32>,
    #[serde(default)]
    pub attack_gap_ticks: u32,
    #[serde(default = "default_retarget")]
    pub retarget_ticks: u32,
}

fn default_retarget() -> u32 {
    30
}

pub(crate) fn build_nav_classes(raw: &[RawNavClass], errors: &mut Vec<String>) -> Vec<NavClass> {
    raw.iter()
        .enumerate()
        .map(|(i, n)| {
            if !(n.clearance.is_finite() && n.clearance > 0.0 && n.clearance <= 256.0) {
                errors.push(format!(
                    "nav_classes[{i}] ({:?}): clearance in (0, 256]",
                    n.id
                ));
            }
            NavClass {
                name: n.id.clone(),
                clearance: n.clearance,
            }
        })
        .collect()
}

pub(crate) fn build_pressure(
    raw: &[RawPressure],
    roles: &[String],
    errors: &mut Vec<String>,
) -> Vec<Pressure> {
    raw.iter()
        .enumerate()
        .map(|(i, p)| {
            let at = format!("pressure[{i}] ({:?})", p.id);
            if !(1..=1024).contains(&p.max_attackers)
                || p.attack_gap_ticks > 600
                || !(1..=600).contains(&p.retarget_ticks)
            {
                errors.push(format!(
                    "{at}: max_attackers in [1, 1024], attack_gap_ticks <= 600, retarget_ticks in [1, 600]"
                ));
            }
            let mut caps = vec![u32::MAX; roles.len()];
            for (role, &cap) in &p.role_caps {
                match roles.iter().position(|r| r == role) {
                    Some(r) => caps[r] = cap,
                    None => errors.push(format!("{at}: role_caps names unknown role {role:?}")),
                }
            }
            Pressure {
                name: p.id.clone(),
                max_attackers: p.max_attackers,
                role_caps: caps,
                attack_gap_ticks: p.attack_gap_ticks,
                retarget_ticks: p.retarget_ticks,
            }
        })
        .collect()
}
