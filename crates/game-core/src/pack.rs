//! Gameplay pack loader: versioned declarative JSON, validated at load.
//! Schema: docs/contracts/gameplay-pack-v4.md. Bump SCHEMA_VERSION on breaking change.

use crate::action::{build_actions, Action, ActionId, RawAction, SlotId, MAX_SLOTS};
use crate::ai::{
    build_nav_classes, build_pressure, AiDef, NavClass, Pressure, RawAi, RawNavClass, RawPressure,
};
use crate::encounter::{build_encounters, Encounter, RawEncounter};
use crate::entity::Motion;
use crate::map::{build_map, Map, RawMap};
use crate::phenomena::{
    build_phenomena, build_statuses, tag_mask, PhenomenonDef, PhenomenonId, RawPhenomenon,
    RawStatus, StatusDef, StatusId, Tags, MAX_EMIT_LIVE, MAX_TAGS,
};
use crate::stats::StatId;
use serde::Deserialize;
use std::collections::BTreeMap;
use std::fmt;

pub const SCHEMA_VERSION: u32 = 4;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ArchetypeId(pub u16);
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TeamId(pub u8);
/// Opaque element reference. Element definitions (properties, reactions) arrive in M5.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ElementId(pub u16);

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields, default)]
pub struct Rules {
    /// When false, hits between same-team combatants are ignored.
    pub friendly_fire: bool,
    /// How long a press waits for a legal moment to start (ticks).
    pub input_buffer_ticks: u32,
    /// Ultimate meter cap and gain per point of damage credited to an actor.
    pub meter_max: f32,
    pub meter_per_damage: f32,
    /// Auto-aim (zero aim vector): search range and cone around facing.
    pub auto_aim_range: f32,
    pub auto_aim_cone_deg: f32,
    /// Optional assist for manual `enemy` aim: an enemy within this cone around the drag
    /// direction pulls the aim toward it by `aim_assist_strength` (0 = pure manual, the
    /// default: manual overrides assistance). Point aim is never assisted. Provisional.
    pub aim_assist_cone_deg: f32,
    pub aim_assist_strength: f32,
    /// M5 bounds: live phenomena, reaction candidates and executions per tick, deferred
    /// reactions (FIFO), and reaction lineage depth (cascade limit).
    pub max_phenomena: u32,
    pub max_reaction_candidates: u32,
    pub max_reactions_per_tick: u32,
    pub max_deferred_reactions: u32,
    pub max_lineage_depth: u32,
    /// Slots of `max_phenomena` only `source` phenomena may use (R51-C02).
    pub reserved_phenomena: u32,
    /// Element orbs (M6): lifetime, claim distance and how many can exist at once.
    pub offer_lifetime_ticks: u32,
    pub offer_radius: f32,
    pub max_offers: u32,
}

impl Default for Rules {
    fn default() -> Self {
        Self {
            friendly_fire: false,
            input_buffer_ticks: 8,
            meter_max: 100.0,
            meter_per_damage: 1.0,
            auto_aim_range: 300.0,
            auto_aim_cone_deg: 120.0,
            aim_assist_cone_deg: 30.0,
            aim_assist_strength: 0.0,
            max_phenomena: 256,
            max_reaction_candidates: 256,
            max_reactions_per_tick: 64,
            max_deferred_reactions: 64,
            max_lineage_depth: 4,
            reserved_phenomena: 0,
            offer_lifetime_ticks: 1800,
            offer_radius: 60.0,
            max_offers: 8,
        }
    }
}

/// One button for melee and ranged (M6.4e): while `ActionState::simple_attack` is on, a press
/// of `slot` starts `far`'s combo when the nearest enemy is beyond `slot`'s melee reach.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct SimpleRule {
    pub slot: SlotId,
    pub far: SlotId,
    /// Extra distance (px) before a running melee combo switches to `far`.
    pub margin: f32,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawSimple {
    slot: String,
    far: String,
    margin: f32,
}

#[derive(Clone, Debug)]
pub struct Archetype {
    pub name: String,
    pub team: TeamId,
    pub motion: Motion,
    pub base_stats: [f32; StatId::COUNT],
    pub loadout_capacity: u8,
    /// Elements carried at spawn (first is active). Validated against capacity.
    pub elements: Vec<ElementId>,
    /// Base action per slot (index = SlotId); None = slot unused by this archetype.
    pub slots: Vec<Option<ActionId>>,
    pub simple: Option<SimpleRule>,
    /// A special enemy: dying from damage leaves an orb of this element (M6).
    pub offers_element: Option<ElementId>,
    /// Present for AI-driven archetypes.
    pub ai: Option<AiDef>,
}

/// Validated, immutable pack. Fields are private and only `from_json` constructs it, so
/// contents can't drift from what was validated or from the fingerprint.
#[derive(Clone, Debug)]
pub struct Pack {
    rules: Rules,
    teams: Vec<String>,
    elements: Vec<String>,
    element_tags: Vec<Tags>,
    tags: Vec<String>,
    statuses: Vec<StatusDef>,
    phenomena: Vec<PhenomenonDef>,
    reactions: Vec<crate::reaction::Rule>,
    /// Map source kind -> environment phenomenon (e.g. "water" -> "pool").
    environment: Vec<(String, PhenomenonId)>,
    slots: Vec<String>,
    actions: Vec<Action>,
    archetypes: Vec<Archetype>,
    maps: Vec<Map>,
    nav_classes: Vec<NavClass>,
    roles: Vec<String>,
    pressure: Vec<Pressure>,
    encounters: Vec<Encounter>,
    fingerprint: u64,
}

#[derive(Debug, Clone, PartialEq)]
pub struct PackError {
    pub errors: Vec<String>,
}

impl fmt::Display for PackError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "invalid gameplay pack:\n  {}", self.errors.join("\n  "))
    }
}
impl std::error::Error for PackError {}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawPack {
    schema_version: u32,
    #[serde(default)]
    rules: Rules,
    teams: Vec<String>,
    #[serde(default)]
    tags: Vec<String>,
    #[serde(default)]
    elements: Vec<RawElement>,
    #[serde(default)]
    statuses: Vec<RawStatus>,
    #[serde(default)]
    phenomena: Vec<RawPhenomenon>,
    #[serde(default)]
    reactions: Vec<crate::reaction::RawRule>,
    #[serde(default)]
    environment: Vec<RawEnvironment>,
    #[serde(default)]
    slots: Vec<String>,
    #[serde(default)]
    actions: Vec<RawAction>,
    archetypes: Vec<RawArchetype>,
    #[serde(default)]
    maps: Vec<RawMap>,
    #[serde(default)]
    nav_classes: Vec<RawNavClass>,
    #[serde(default)]
    pressure: Vec<RawPressure>,
    #[serde(default)]
    encounters: Vec<RawEncounter>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawEnvironment {
    kind: String,
    phenomenon: String,
}

/// Only an action output may create a source: reactions, residue, Draw and ruptures
/// would otherwise make a second one outside the one-per-owner rule (R51-C02).
fn validate_sources(
    phenomena: &[PhenomenonDef],
    reactions: &[crate::reaction::Rule],
    actions: &[Action],
    errors: &mut Vec<String>,
) {
    // Emitters follow the same rule as sources: no second route to create one.
    for p in phenomena {
        for e in &p.emit {
            let Some(child) = e.spawn.and_then(|id| phenomena.get(id.0 as usize)) else {
                continue;
            };
            if child.source || !child.emit.is_empty() {
                errors.push(format!(
                    "phenomena ({:?}): emit: child {:?} may not be a source or an emitter",
                    p.name, child.name
                ));
            }
            let live = (child.lifetime as u64).div_ceil(e.every.max(1) as u64) * e.count as u64;
            if child.permanent || live > MAX_EMIT_LIVE {
                errors.push(format!(
                    "phenomena ({:?}): emit: child {:?} could keep more than {MAX_EMIT_LIVE} alive",
                    p.name, child.name
                ));
            }
        }
    }
    let mut forbid = |id: PhenomenonId, at: String| {
        if let Some(d) = phenomena
            .get(id.0 as usize)
            .filter(|d| d.source || !d.emit.is_empty())
        {
            errors.push(format!(
                "{at}: source: {:?} (a source or emitter) can only be spawned by an action output",
                d.name
            ));
        }
    };
    for r in reactions {
        for o in &r.outputs {
            match *o {
                crate::reaction::RuleOutput::Transform { into, .. } => {
                    forbid(into, format!("reactions ({:?})", r.name))
                }
                crate::reaction::RuleOutput::SpawnField { phenomenon, .. } => {
                    forbid(phenomenon, format!("reactions ({:?})", r.name))
                }
                _ => {}
            }
        }
    }
    for p in phenomena {
        if let Some(r) = p.on_vent.and_then(|v| v.residue) {
            forbid(r, format!("phenomena ({:?}) on_vent.residue", p.name));
        }
        if let Some(s) = p.on_draw.and_then(|d| d.spawn) {
            forbid(s, format!("phenomena ({:?}) on_draw.spawn", p.name));
        }
    }
    for a in actions {
        let spawn = a
            .manipulate
            .as_ref()
            .and_then(|m| m.rupture.and_then(|r| r.spawn));
        if let Some(s) = spawn {
            forbid(s, format!("actions ({:?}) rupture.spawn", a.name));
        }
    }
}

/// Element: opaque id plus property tags (v4). Core code never matches element names.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawElement {
    id: String,
    #[serde(default)]
    tags: Vec<String>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawArchetype {
    id: String,
    team: String,
    motion: Motion,
    stats: BTreeMap<String, f32>,
    #[serde(default)]
    loadout_capacity: u8,
    #[serde(default)]
    elements: Vec<String>,
    #[serde(default)]
    offers_element: Option<String>,
    /// slot name -> base action id
    #[serde(default)]
    slots: BTreeMap<String, String>,
    #[serde(default)]
    simple: Option<RawSimple>,
    #[serde(default)]
    ai: Option<RawAi>,
}

impl Pack {
    /// Parse and validate. Collects every validation error rather than stopping at the first.
    pub fn from_json(text: &str) -> Result<Pack, PackError> {
        let raw: RawPack = serde_json::from_str(text).map_err(|e| PackError {
            errors: vec![format!("parse: {e}")],
        })?;
        if raw.schema_version != SCHEMA_VERSION {
            return Err(PackError {
                errors: vec![format!(
                    "schema_version {} unsupported (expected {SCHEMA_VERSION})",
                    raw.schema_version
                )],
            });
        }
        let mut errors = Vec::new();
        check_names("teams", &raw.teams, 255, &mut errors);
        let element_names: Vec<String> = raw.elements.iter().map(|e| e.id.clone()).collect();
        check_names("elements", &element_names, u16::MAX as usize, &mut errors);
        check_names("tags", &raw.tags, MAX_TAGS, &mut errors);
        let element_tags: Vec<Tags> = raw
            .elements
            .iter()
            .enumerate()
            .map(|(i, e)| {
                tag_mask(
                    &e.tags,
                    &raw.tags,
                    &format!("elements[{i}] ({:?})", e.id),
                    &mut errors,
                )
            })
            .collect();
        let status_names: Vec<String> = raw.statuses.iter().map(|s| s.id.clone()).collect();
        check_names("statuses", &status_names, u16::MAX as usize, &mut errors);
        let statuses = build_statuses(&raw.statuses, &mut errors);
        let pheno_names: Vec<String> = raw.phenomena.iter().map(|p| p.id.clone()).collect();
        check_names("phenomena", &pheno_names, u16::MAX as usize, &mut errors);
        let phenomena = build_phenomena(&raw.phenomena, &raw.tags, &statuses, &mut errors);
        let mut environment = Vec::new();
        for (i, e) in raw.environment.iter().enumerate() {
            match pheno_names.iter().position(|n| *n == e.phenomenon) {
                Some(p)
                    if !environment
                        .iter()
                        .any(|(k, _): &(String, PhenomenonId)| *k == e.kind) =>
                {
                    environment.push((e.kind.clone(), PhenomenonId(p as u16)))
                }
                Some(_) => errors.push(format!("environment[{i}]: duplicate kind {:?}", e.kind)),
                None => errors.push(format!(
                    "environment[{i}]: unknown phenomenon {:?}",
                    e.phenomenon
                )),
            }
        }
        let rule_names: Vec<String> = raw.reactions.iter().map(|r| r.id.clone()).collect();
        check_names("reactions", &rule_names, u16::MAX as usize, &mut errors);
        let reactions = crate::reaction::build_rules(
            &raw.reactions,
            &raw.tags,
            &pheno_names,
            &phenomena.iter().map(|p| p.tags).collect::<Vec<_>>(),
            &status_names,
            &mut errors,
        );
        if raw.teams.is_empty() {
            errors.push("teams: at least one team required".into());
        }
        let r = &raw.rules;
        if r.input_buffer_ticks > 120
            || !(r.meter_max > 0.0 && r.meter_max <= 1_000_000.0)
            || !(0.0..=1000.0).contains(&r.meter_per_damage)
            || !(0.0..=4096.0).contains(&r.auto_aim_range)
            || !(r.auto_aim_cone_deg > 0.0 && r.auto_aim_cone_deg <= 360.0)
            || !(0.0..=360.0).contains(&r.aim_assist_cone_deg)
            || !(0.0..=1.0).contains(&r.aim_assist_strength)
            || !(1..=4096).contains(&r.max_phenomena)
            || !(1..=4096).contains(&r.max_reaction_candidates)
            || !(1..=1024).contains(&r.max_reactions_per_tick)
            || r.max_deferred_reactions > 1024
            || !(1..=16).contains(&r.max_lineage_depth)
        {
            errors.push(
                "rules: input_buffer_ticks <= 120, meter_max in (0, 1e6], meter_per_damage in \
                 [0, 1000], auto_aim_range in [0, 4096], auto_aim_cone_deg in (0, 360], \
                 aim_assist_cone_deg in [0, 360], aim_assist_strength in [0, 1], \
                 max_phenomena in [1, 4096], max_reaction_candidates in [1, 4096], \
                 max_reactions_per_tick in [1, 1024], max_deferred_reactions <= 1024, \
                 max_lineage_depth in [1, 16]"
                    .into(),
            );
        }
        if r.offer_lifetime_ticks == 0
            || !(r.offer_radius > 0.0 && r.offer_radius <= 1024.0)
            || !(1..=64).contains(&r.max_offers)
        {
            errors.push(
                "rules: offer_lifetime_ticks >= 1, offer_radius in (0, 1024], \
                 max_offers in [1, 64]"
                    .into(),
            );
        }
        if r.reserved_phenomena >= r.max_phenomena {
            errors.push("rules: source: reserved_phenomena must be below max_phenomena".into());
        }
        check_names("slots", &raw.slots, MAX_SLOTS, &mut errors);
        let action_names: Vec<String> = raw.actions.iter().map(|a| a.id().to_string()).collect();
        check_names("actions", &action_names, u16::MAX as usize, &mut errors);
        let actions = build_actions(
            &raw.actions,
            &raw.slots,
            r.meter_max,
            &element_names,
            &phenomena,
            &raw.tags,
            &mut errors,
        );

        let nav_names: Vec<String> = raw.nav_classes.iter().map(|n| n.id.clone()).collect();
        check_names("nav_classes", &nav_names, 255, &mut errors);
        let nav_classes = build_nav_classes(&raw.nav_classes, &mut errors);
        let mut roles: Vec<String> = Vec::new();
        for a in &raw.archetypes {
            if let Some(ai) = &a.ai {
                if !roles.contains(&ai.role) {
                    roles.push(ai.role.clone());
                }
            }
        }
        if roles.len() > 255 {
            errors.push("archetypes: at most 255 ai roles".into());
        }
        let mut archetypes = Vec::new();
        let ids: Vec<String> = raw.archetypes.iter().map(|a| a.id.clone()).collect();
        check_names("archetypes", &ids, u16::MAX as usize, &mut errors);
        for (i, a) in raw.archetypes.iter().enumerate() {
            let at = format!("archetypes[{i}] ({:?})", a.id);
            let team = raw.teams.iter().position(|t| *t == a.team);
            if team.is_none() {
                errors.push(format!("{at}: unknown team {:?}", a.team));
            }
            let mut base = [0.0; StatId::COUNT];
            for st in StatId::ALL {
                if let Some(d) = st.default_value() {
                    base[st as usize] = d;
                }
            }
            for (name, &v) in &a.stats {
                match StatId::from_name(name) {
                    None => errors.push(format!("{at}: unknown stat {name:?}")),
                    Some(s) if !v.is_finite() || v < s.min_value() || v > s.max_value() => errors
                        .push(format!(
                            "{at}: stat {name} = {v} out of range [{}, {}]",
                            s.min_value(),
                            s.max_value()
                        )),
                    Some(s) => base[s as usize] = v,
                }
            }
            for s in StatId::ALL {
                if !a.stats.contains_key(s.name()) && s.default_value().is_none() {
                    errors.push(format!("{at}: missing stat {}", s.name()));
                }
            }
            let mut slots = vec![None; raw.slots.len()];
            for (slot, action) in &a.slots {
                let si = raw.slots.iter().position(|s| s == slot);
                let ai = action_names.iter().position(|n| n == action);
                match (si, ai) {
                    (None, _) => errors.push(format!("{at}: unknown slot {slot:?}")),
                    (_, None) => errors.push(format!("{at}: unknown action {action:?}")),
                    (Some(si), Some(ai)) => slots[si] = Some(ActionId(ai as u16)),
                }
            }
            // `ActionState::held_aim` is one value per actor.
            let holds = slots
                .iter()
                .flatten()
                .filter(|s| actions.get(s.0 as usize).is_some_and(|d| d.hold.is_some()))
                .count();
            if holds > 1 {
                errors.push(format!(
                    "{at}: at most one slot may have a hold upgrade, found {holds}"
                ));
            }
            let simple = a.simple.as_ref().and_then(|r| {
                let mapped = |name: &str| {
                    let si = raw.slots.iter().position(|s| s == name)?;
                    slots[si].map(|_| SlotId(si as u8))
                };
                match (mapped(&r.slot), mapped(&r.far)) {
                    (Some(slot), Some(far))
                        if slot != far && (0.0..=1024.0).contains(&r.margin) =>
                    {
                        Some(SimpleRule {
                            slot,
                            far,
                            margin: r.margin,
                        })
                    }
                    _ => {
                        errors.push(format!(
                            "{at}: simple needs two different slots with actions and margin in [0, 1024]"
                        ));
                        None
                    }
                }
            });
            let ai = a.ai.as_ref().map(|r| {
                let nav = nav_names.iter().position(|n| *n == r.nav_class);
                let slot = raw.slots.iter().position(|s| *s == r.attack_slot);
                match nav {
                    None => errors.push(format!("{at}: ai.nav_class {:?} unknown", r.nav_class)),
                    // Walkable cells must fit the actor: clearance >= base radius.
                    Some(n) if raw.nav_classes[n].clearance < base[StatId::Radius as usize] => {
                        errors.push(format!(
                            "{at}: radius {} exceeds ai.nav_class {:?} clearance {}",
                            base[StatId::Radius as usize],
                            r.nav_class,
                            raw.nav_classes[n].clearance
                        ))
                    }
                    _ => {}
                }
                match slot {
                    None => {
                        errors.push(format!("{at}: ai.attack_slot {:?} unknown", r.attack_slot))
                    }
                    Some(si) if slots[si].is_none() => errors.push(format!(
                        "{at}: ai.attack_slot {:?} has no action for this archetype",
                        r.attack_slot
                    )),
                    _ => {}
                }
                if r.role.trim().is_empty()
                    || !(r.attack_range.is_finite() && (0.0..=1024.0).contains(&r.attack_range))
                {
                    errors.push(format!(
                        "{at}: ai.role must be set and attack_range in [0, 1024]"
                    ));
                }
                if a.motion != Motion::Steered {
                    errors.push(format!("{at}: ai requires motion \"steered\""));
                }
                AiDef {
                    nav_class: nav.unwrap_or(0) as u8,
                    role: roles.iter().position(|x| *x == r.role).unwrap_or(0) as u8,
                    attack_slot: SlotId(slot.unwrap_or(0) as u8),
                    attack_range: r.attack_range,
                    attack_needs_clear_path: r.attack_needs_clear_path,
                }
            });
            let mut start = Vec::new();
            for el in &a.elements {
                match element_names.iter().position(|e| e == el) {
                    Some(i) if !start.contains(&ElementId(i as u16)) => {
                        start.push(ElementId(i as u16))
                    }
                    Some(_) => errors.push(format!("{at}: duplicate starting element {el:?}")),
                    None => errors.push(format!("{at}: unknown starting element {el:?}")),
                }
            }
            if start.len() > a.loadout_capacity as usize {
                errors.push(format!(
                    "{at}: {} starting elements exceed loadout_capacity {}",
                    start.len(),
                    a.loadout_capacity
                ));
            }
            let offers_element = a.offers_element.as_ref().and_then(|el| {
                let i = element_names.iter().position(|e| e == el);
                if i.is_none() {
                    errors.push(format!("{at}: offers_element: unknown element {el:?}"));
                }
                i.map(|i| ElementId(i as u16))
            });
            archetypes.push(Archetype {
                offers_element,
                elements: start,
                name: a.id.clone(),
                ai,
                team: TeamId(team.unwrap_or(0) as u8),
                motion: a.motion,
                base_stats: base,
                loadout_capacity: a.loadout_capacity,
                slots,
                simple,
            });
        }
        let map_names: Vec<String> = raw.maps.iter().map(|m| m.id().to_string()).collect();
        check_names("maps", &map_names, u16::MAX as usize, &mut errors);
        let maps: Vec<Map> = raw.maps.iter().map(|m| build_map(m, &mut errors)).collect();
        let pressure_names: Vec<String> = raw.pressure.iter().map(|p| p.id.clone()).collect();
        check_names("pressure", &pressure_names, 255, &mut errors);
        let pressure = build_pressure(&raw.pressure, &roles, &mut errors);
        let encounter_names: Vec<String> = raw.encounters.iter().map(|e| e.id.clone()).collect();
        check_names(
            "encounters",
            &encounter_names,
            u16::MAX as usize,
            &mut errors,
        );
        let encounters = build_encounters(
            &raw.encounters,
            &maps,
            |n| {
                ids.iter()
                    .position(|x| x == n)
                    .map(|i| ArchetypeId(i as u16))
            },
            &mut errors,
        );
        validate_sources(&phenomena, &reactions, &actions, &mut errors);
        if !errors.is_empty() {
            return Err(PackError { errors });
        }
        Ok(Pack {
            rules: raw.rules,
            teams: raw.teams,
            elements: element_names,
            element_tags,
            tags: raw.tags,
            statuses,
            phenomena,
            reactions,
            environment,
            slots: raw.slots,
            actions,
            archetypes,
            maps,
            nav_classes,
            roles,
            pressure,
            encounters,
            fingerprint: text.bytes().fold(0xcbf2_9ce4_8422_2325u64, |h, b| {
                (h ^ b as u64).wrapping_mul(0x100_0000_01b3)
            }),
        })
    }

    pub fn rules(&self) -> &Rules {
        &self.rules
    }
    pub fn teams(&self) -> &[String] {
        &self.teams
    }
    pub fn elements(&self) -> &[String] {
        &self.elements
    }
    /// Property tags of an element (index = ElementId).
    pub fn element_tags(&self, e: ElementId) -> Tags {
        self.element_tags
            .get(e.0 as usize)
            .copied()
            .unwrap_or_default()
    }
    pub fn tags(&self) -> &[String] {
        &self.tags
    }
    /// Mask for a tag name (empty if unknown).
    pub fn tag(&self, name: &str) -> Tags {
        self.tags
            .iter()
            .position(|t| t == name)
            .map_or(Tags(0), |i| Tags(1 << i))
    }
    pub fn statuses(&self) -> &[StatusDef] {
        &self.statuses
    }
    pub fn status(&self, name: &str) -> Option<StatusId> {
        self.statuses
            .iter()
            .position(|s| s.name == name)
            .map(|i| StatusId(i as u16))
    }
    /// Environment phenomenon for a map source kind.
    pub fn environment_for(&self, kind: &str) -> Option<PhenomenonId> {
        self.environment
            .iter()
            .find(|(k, _)| k == kind)
            .map(|&(_, p)| p)
    }
    pub fn reactions(&self) -> &[crate::reaction::Rule] {
        &self.reactions
    }
    pub fn phenomena(&self) -> &[PhenomenonDef] {
        &self.phenomena
    }
    pub fn phenomenon(&self, name: &str) -> Option<PhenomenonId> {
        self.phenomena
            .iter()
            .position(|p| p.name == name)
            .map(|i| PhenomenonId(i as u16))
    }
    pub fn phenomenon_def(&self, id: PhenomenonId) -> Option<&PhenomenonDef> {
        self.phenomena.get(id.0 as usize)
    }
    pub fn slots(&self) -> &[String] {
        &self.slots
    }
    pub fn actions(&self) -> &[Action] {
        &self.actions
    }
    pub fn action(&self, name: &str) -> Option<ActionId> {
        self.actions
            .iter()
            .position(|a| a.name == name)
            .map(|i| ActionId(i as u16))
    }
    pub fn action_def(&self, id: ActionId) -> Option<&Action> {
        self.actions.get(id.0 as usize)
    }
    pub fn slot(&self, name: &str) -> Option<SlotId> {
        self.slots
            .iter()
            .position(|s| s == name)
            .map(|i| SlotId(i as u8))
    }
    pub fn nav_classes(&self) -> &[NavClass] {
        &self.nav_classes
    }
    pub fn roles(&self) -> &[String] {
        &self.roles
    }
    pub fn pressures(&self) -> &[Pressure] {
        &self.pressure
    }
    pub fn pressure(&self, name: &str) -> Option<usize> {
        self.pressure.iter().position(|p| p.name == name)
    }
    pub fn encounters(&self) -> &[Encounter] {
        &self.encounters
    }
    pub fn encounter(&self, name: &str) -> Option<usize> {
        self.encounters.iter().position(|e| e.name == name)
    }
    pub fn maps(&self) -> &[Map] {
        &self.maps
    }
    pub fn map(&self, name: &str) -> Option<usize> {
        self.maps.iter().position(|m| m.name == name)
    }
    pub fn archetypes(&self) -> &[Archetype] {
        &self.archetypes
    }
    /// FNV-1a of the source text; part of the world state hash.
    pub fn fingerprint(&self) -> u64 {
        self.fingerprint
    }

    pub fn archetype(&self, name: &str) -> Option<ArchetypeId> {
        self.archetypes
            .iter()
            .position(|a| a.name == name)
            .map(|i| ArchetypeId(i as u16))
    }
    pub fn archetype_def(&self, id: ArchetypeId) -> Option<&Archetype> {
        self.archetypes.get(id.0 as usize)
    }
    pub fn team(&self, name: &str) -> Option<TeamId> {
        self.teams
            .iter()
            .position(|t| t == name)
            .map(|i| TeamId(i as u8))
    }
    pub fn element(&self, name: &str) -> Option<ElementId> {
        self.elements
            .iter()
            .position(|e| e == name)
            .map(|i| ElementId(i as u16))
    }
}

fn check_names(what: &str, names: &[String], max: usize, errors: &mut Vec<String>) {
    if names.len() > max {
        errors.push(format!(
            "{what}: {} entries exceeds limit {max}",
            names.len()
        ));
    }
    for (i, n) in names.iter().enumerate() {
        if n.trim().is_empty() {
            errors.push(format!("{what}[{i}]: empty id"));
        } else if names[..i].contains(n) {
            errors.push(format!("{what}[{i}]: duplicate id {n:?}"));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::phenomena::Tags;
    use crate::testing::TEST_PACK_JSON;

    fn errors_for(json: &str) -> Vec<String> {
        Pack::from_json(json).unwrap_err().errors
    }

    #[test]
    fn test_pack_loads() {
        let p = Pack::from_json(TEST_PACK_JSON).unwrap();
        assert_eq!(p.archetype("dummy"), Some(ArchetypeId(2)));
        assert_eq!(p.team("enemy"), Some(TeamId(1)));
        assert_eq!(p.element("water"), Some(ElementId(1)));
    }

    #[test]
    fn rejects_bad_refs_values_and_unknown_ids() {
        let json = r#"{
          "schema_version": 4,
          "teams": ["player", "player"],
          "archetypes": [
            {"id": "a", "team": "monsters", "motion": "static",
             "stats": {"max_health": 0, "max_speed": 0, "accel": 0, "radius": 4, "mana": 3}},
            {"id": "a", "team": "player", "motion": "static",
             "stats": {"max_health": 10, "max_speed": 0, "accel": 0}},
            {"id": "b", "team": "player", "motion": "static",
             "stats": {"max_health": 10, "max_speed": 0, "accel": 0, "radius": 9999}}
          ]
        }"#;
        let e = errors_for(json).join("\n");
        for want in [
            "teams[1]: duplicate id \"player\"",
            "archetypes[1]: duplicate id \"a\"",
            "unknown team \"monsters\"",
            "stat max_health = 0 out of range [1, 1000000]",
            "stat radius = 9999 out of range [0.5, 256]",
            "unknown stat \"mana\"",
            "missing stat radius",
        ] {
            assert!(e.contains(want), "missing error {want:?} in:\n{e}");
        }
    }

    #[test]
    fn rejects_unknown_fields_motion_and_version() {
        assert!(
            errors_for(r#"{"schema_version":4,"teams":["t"],"archetypes":[],"typo":1}"#)[0]
                .contains("unknown field")
        );
        let bad_motion = r#"{"schema_version":4,"teams":["t"],"archetypes":[
            {"id":"a","team":"t","motion":"teleport","stats":{}}]}"#;
        assert!(errors_for(bad_motion)[0].contains("unknown variant"));
        assert!(
            errors_for(r#"{"schema_version":99,"teams":["t"],"archetypes":[]}"#)[0]
                .contains("unsupported")
        );
    }

    #[test]
    fn action_refs_and_ranges_validated() {
        let json = r#"{
          "schema_version": 4,
          "teams": ["t"],
          "slots": ["strike", "dodge"],
          "actions": [
            {"id": "a", "windup": 0, "active": 0, "recovery": 0},
            {"id": "b", "windup": 2, "active": 0, "recovery": 5,
             "hitbox": {"shape": "arc", "range": 40, "angle_deg": 400, "damage": -1},
             "cancels": [{"from": 3, "to": 99, "into": ["jump"]}],
             "combo_next": "nope", "hold": {"ticks": 0, "into": "a"},
             "invulnerable": [5, 2], "meter_cost": 500,
             "movement": {"speed_mul": 9}}
          ],
          "archetypes": [
            {"id": "x", "team": "t", "motion": "steered",
             "stats": {"max_health": 1, "max_speed": 1, "accel": 1, "radius": 1},
             "slots": {"strike": "missing", "parry": "a"}}
          ]
        }"#;
        let e = errors_for(json).join("\n");
        for want in [
            "actions[0] (\"a\"): windup + active + recovery must be >= 1",
            "hitbox requires active > 0",
            "hitbox geometry out of range",
            "hitbox damage -1 out of range",
            "cancels[0]: window 3..=99 outside action",
            "cancels[0]: unknown slot \"jump\"",
            "unknown combo_next \"nope\"",
            "hold.ticks must be >= 1",
            "invulnerable 5..=2 outside action",
            "meter_cost 500 out of range",
            "movement speed_mul",
            "unknown action \"missing\"",
            "unknown slot \"parry\"",
        ] {
            assert!(e.contains(want), "missing error {want:?} in:\n{e}");
        }
    }

    #[test]
    fn test_map_loads() {
        let p = Pack::from_json(TEST_PACK_JSON).unwrap();
        let m = &p.maps()[p.map("test_arena").unwrap()];
        assert_eq!(
            (m.width, m.colliders.len(), m.spawn_point("west")),
            (1000.0, 2, Some(1))
        );
        assert_eq!(m.sources[0].kind, "water");
    }

    #[test]
    fn map_validation_collects_errors() {
        let json = r#"{
          "schema_version": 4, "teams": ["t"], "archetypes": [],
          "maps": [
            { "id": "m", "width": 10, "height": 500, "nav_cell": 4, "player_start": [50, 50],
              "colliders": [ { "shape": "aabb", "min": [10, 10], "max": [5, 20] },
                             { "shape": "circle", "center": [50, 50], "radius": 20 } ],
              "spawn_points": [ { "id": "a", "pos": [50, 50] }, { "id": "a", "pos": [9999, 1] } ],
              "sources": [ { "id": "s", "kind": "", "pos": [1, 1] } ] },
            { "id": "m", "width": 100, "height": 100, "nav_cell": 10, "player_start": [5, 5] }
          ]
        }"#;
        let e = errors_for(json).join("\n");
        for want in [
            "maps[1]: duplicate id \"m\"",
            "width/height must be in",
            "nav_cell must be in",
            "colliders[0] invalid",
            "player_start must be inside the map and outside colliders",
            "spawn_points[1] empty or duplicate id",
            "spawn_points[1] (\"a\") must be inside",
            "sources[0] needs id, kind",
        ] {
            assert!(e.contains(want), "missing error {want:?} in:\n{e}");
        }
    }

    #[test]
    fn nav_class_clearance_must_fit_actor_radius() {
        let bad = TEST_PACK_JSON.replace(
            r#"{ "id": "large", "clearance": 16 }"#,
            r#"{ "id": "large", "clearance": 10 }"#,
        );
        assert!(errors_for(&bad)
            .join("\n")
            .contains("radius 14 exceeds ai.nav_class \"large\" clearance 10"));
    }

    #[test]
    fn v4_elements_tags_statuses_and_phenomena_load() {
        let p = Pack::from_json(TEST_PACK_JSON).unwrap();
        let (hot, wet) = (p.tag("hot"), p.tag("wet"));
        assert_eq!(p.element_tags(p.element("fire").unwrap()), hot);
        assert_eq!(p.element_tags(p.element("water").unwrap()), wet);
        let steam = p.phenomenon_def(p.phenomenon("steam").unwrap()).unwrap();
        assert!(steam.tags.contains_all(Tags(hot.0 | wet.0)));
        assert_eq!(steam.on_vent.unwrap().residue, p.phenomenon("wet_ground"));
        assert_eq!(steam.tick.unwrap().status, p.status("scalded"));
        assert!(p
            .phenomenon_def(p.phenomenon("heat_patch").unwrap())
            .unwrap()
            .on_draw
            .is_none());
        // Mass defaults to 1 when omitted (M3b/M4 behaviour unchanged).
        let player = p.archetype_def(p.archetype("player").unwrap()).unwrap();
        assert_eq!(player.base_stats[StatId::Mass as usize], 1.0);
    }

    #[test]
    fn v4_validation_collects_errors() {
        let json = r#"{
          "schema_version": 4, "teams": ["t"], "archetypes": [],
          "tags": ["hot", "hot"],
          "elements": [ { "id": "fire", "tags": ["lava"] } ],
          "statuses": [ { "id": "slow", "max_speed_mul": 0 } ],
          "phenomena": [
            { "id": "p", "shape": { "circle": { "radius": 0 } }, "lifetime": 0, "tags": ["cold"],
              "tick": { "every": 0, "status": "nope" },
              "on_vent": { "radius": 10, "residue": "ghost" },
              "on_draw": { "speed": 0 } }
          ]
        }"#;
        let e = errors_for(json).join("\n");
        for want in [
            "tags[1]: duplicate id \"hot\"",
            "elements[0] (\"fire\"): unknown tag \"lava\"",
            "statuses[0] (\"slow\"): max_speed_mul in (0, 1]",
            "phenomena[0] (\"p\"): shape radius",
            "lifetime in [1, 36000]",
            "unknown tag \"cold\"",
            "tick.status \"nope\" unknown",
            "tick.every in [1, 600]",
            "on_vent.residue \"ghost\" unknown",
            "on_draw speed",
        ] {
            assert!(e.contains(want), "missing error {want:?} in:\n{e}");
        }
    }

    #[test]
    fn rules_default_and_validate() {
        let p = Pack::from_json(TEST_PACK_JSON).unwrap();
        assert_eq!(p.rules().input_buffer_ticks, 8);
        let bad =
            TEST_PACK_JSON.replace(r#""auto_aim_cone_deg": 120"#, r#""auto_aim_cone_deg": 0"#);
        assert_ne!(bad, TEST_PACK_JSON);
        assert!(errors_for(&bad)[0].contains("rules:"));
    }

    #[test]
    fn offer_pack_fields_are_validated() {
        let bad = TEST_PACK_JSON.replacen(
            "\"offers_element\": \"earth\"",
            "\"offers_element\": \"void\"",
            1,
        );
        assert!(errors_for(&bad)
            .iter()
            .any(|e| e.contains("offers_element")));
        for field in [
            "\"offer_lifetime_ticks\": 0",
            "\"offer_radius\": 0",
            "\"offer_radius\": 1025",
            "\"max_offers\": 0",
            "\"max_offers\": 65",
        ] {
            let bad = TEST_PACK_JSON.replacen(
                "\"friendly_fire\": false,",
                &format!("\"friendly_fire\": false, {field},"),
                1,
            );
            assert!(
                errors_for(&bad).iter().any(|e| e.contains("max_offers")),
                "{field}"
            );
        }
    }

    /// Held aim is one value per actor, so only one slot may own a hold upgrade.
    #[test]
    fn an_archetype_may_have_only_one_hold_slot() {
        let two = TEST_PACK_JSON.replacen(
            "\"strike\": \"strike_1\", \"control\": \"control_placeholder\",",
            "\"strike\": \"strike_1\", \"control\": \"strike_1\",",
            1,
        );
        assert_ne!(two, TEST_PACK_JSON);
        assert!(errors_for(&two).iter().any(|e| e.contains("hold upgrade")));
    }
}
