//! Encounter definitions (pack schema v3): spawn groups using two reusable approach
//! patterns, a live-entity cap and a per-tick spawn budget. Runtime spawning lives in
//! `spawner.rs`.

use crate::pack::ArchetypeId;
use serde::Deserialize;

pub const MAX_LIVE_CAP: u32 = 4096;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Pattern {
    /// A broad front: `count` actors spread evenly across `width`, perpendicular to the
    /// direction from each listed point to the map centre (points share the count).
    Front,
    /// Multiple lanes: actors distributed round-robin over the listed points; lane k
    /// enters `stagger` ticks after lane k-1.
    Lanes,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Group {
    pub archetype: ArchetypeId,
    pub count: u32,
    /// First tick (relative to encounter start) and repeat interval (0 = once).
    pub at: u32,
    pub every: u32,
    /// Number of waves; 0 = repeat for as long as the encounter runs.
    pub times: u32,
    pub pattern: Pattern,
    /// Spawn point indexes into the encounter's map.
    pub points: Vec<usize>,
    pub width: f32,
    pub stagger: u32,
    /// Seeded random offset radius added to each spawn position.
    pub jitter: f32,
    /// Waves skip spawning while this many of the group's actors are alive (0 = no limit).
    pub max_alive: u32,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Encounter {
    pub name: String,
    pub map: usize,
    pub live_cap: u32,
    pub max_spawns_per_tick: u32,
    pub groups: Vec<Group>,
    /// Spawn the map's environment sources (pack `environment`) when the encounter starts.
    pub sources: bool,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawEncounter {
    pub id: String,
    pub map: String,
    pub live_cap: u32,
    #[serde(default = "default_budget")]
    pub max_spawns_per_tick: u32,
    pub groups: Vec<RawGroup>,
    #[serde(default)]
    pub sources: bool,
}

fn default_budget() -> u32 {
    8
}

fn one() -> u32 {
    1
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawGroup {
    archetype: String,
    count: u32,
    #[serde(default)]
    at: u32,
    #[serde(default)]
    every: u32,
    #[serde(default = "one")]
    times: u32,
    pattern: Pattern,
    points: Vec<String>,
    #[serde(default)]
    width: f32,
    #[serde(default)]
    stagger: u32,
    #[serde(default)]
    jitter: f32,
    #[serde(default)]
    max_alive: u32,
}

pub(crate) fn build_encounters(
    raw: &[RawEncounter],
    maps: &[crate::map::Map],
    archetype: impl Fn(&str) -> Option<ArchetypeId>,
    errors: &mut Vec<String>,
) -> Vec<Encounter> {
    let mut out = Vec::new();
    for (i, e) in raw.iter().enumerate() {
        let at = format!("encounters[{i}] ({:?})", e.id);
        let map = maps.iter().position(|m| m.name == e.map);
        if map.is_none() {
            errors.push(format!("{at}: unknown map {:?}", e.map));
        }
        if !(1..=MAX_LIVE_CAP).contains(&e.live_cap) || !(1..=1024).contains(&e.max_spawns_per_tick)
        {
            errors.push(format!(
                "{at}: live_cap in [1, {MAX_LIVE_CAP}] and max_spawns_per_tick in [1, 1024]"
            ));
        }
        let mut groups = Vec::new();
        for (gi, g) in e.groups.iter().enumerate() {
            let gat = format!("{at}: groups[{gi}]");
            let a = archetype(&g.archetype);
            if a.is_none() {
                errors.push(format!("{gat}: unknown archetype {:?}", g.archetype));
            }
            let points: Vec<usize> = g
                .points
                .iter()
                .filter_map(|p| {
                    let idx = map.and_then(|m| maps[m].spawn_point(p));
                    if idx.is_none() && map.is_some() {
                        errors.push(format!("{gat}: unknown spawn point {p:?}"));
                    }
                    idx
                })
                .collect();
            let ok = (1..=MAX_LIVE_CAP).contains(&g.count)
                && !g.points.is_empty()
                && g.at <= 36_000
                && g.every <= 36_000
                && g.stagger <= 3_600
                && g.width.is_finite()
                && (0.0..=4096.0).contains(&g.width)
                && g.jitter.is_finite()
                && (0.0..=1024.0).contains(&g.jitter)
                && g.max_alive <= MAX_LIVE_CAP
                && (g.times == 1 || g.every > 0);
            if !ok {
                errors.push(format!(
                    "{gat}: count in [1, {MAX_LIVE_CAP}], at least one point, at/every <= 36000, \
                     stagger <= 3600, width in [0, 4096], jitter in [0, 1024], and repeats need every > 0"
                ));
            }
            groups.push(Group {
                archetype: a.unwrap_or(ArchetypeId(0)),
                count: g.count,
                at: g.at,
                every: g.every,
                times: g.times,
                pattern: g.pattern,
                points,
                width: g.width,
                stagger: g.stagger,
                jitter: g.jitter,
                max_alive: g.max_alive,
            });
        }
        out.push(Encounter {
            name: e.id.clone(),
            map: map.unwrap_or(0),
            live_cap: e.live_cap,
            max_spawns_per_tick: e.max_spawns_per_tick,
            groups,
            sources: e.sources,
        });
    }
    out
}
