//! Reaction rules and the bounded deterministic reaction pass (M5 spec, plan §2.3).
//!
//! Rules match field pairs by tags (properties), optionally pinned to a phenomenon for
//! curated signature overrides at higher priority. No match is a valid outcome.
//! Outputs come from a closed set: transform, consume, spawn field, radial damage,
//! radial impulse and radial status.
//!
//! Pass (after actions, each tick):
//! 1. Candidates from the current field state: overlapping pairs, skipping pairs whose
//!    rule fired within its cooldown (contact deduplication) or that are already deferred.
//!    The highest-priority matching rule wins; on a symmetric match the lower spawn serial
//!    plays `a`. Equal-priority ambiguity is rejected at load.
//! 2. Admission keeps the best `max_reaction_candidates` by the total order (priority desc,
//!    rule id, serial a, serial b); everything beyond is counted as truncated. Discovery
//!    order never decides which candidates survive (post-merge review P1.1).
//! 3. Deferred and fresh candidates are merged and stably ordered by priority (desc): a
//!    fresh signature runs before an older lower-priority deferral, and deferrals keep
//!    FIFO order within a priority.
//! 4. Execute up to `max_reactions_per_tick`, revalidating each (alive, same generation,
//!    still overlapping, rule still matches, lineage under `max_lineage_depth`) and
//!    preflighting store capacity for its products (consumed participants free slots).
//!    A capacity-blocked candidate fires nothing (no event, cooldown or budget) and is
//!    deferred. The rest are deferred (bounded); overflow drops the lowest priority.
//!
//! Output execution: consumes first, then the remaining outputs in listed order (spawn
//! and effect positions come from the participants' state before the reaction). A
//! transform follows [`World::transform_field`]'s policy.

use crate::entity::{EntityId, Motion};
use crate::field::{FieldId, Origin, MAX_CONTRIBUTORS};
use crate::phenomena::{tag_mask, PhenomenonId, StatusId, Tags};
use crate::stats::StatId;
use crate::vec2::Vec2;
use crate::world::{Event, Hit, World};
use serde::Deserialize;
use std::collections::VecDeque;
use std::sync::Arc;

/// Which participant an output refers to.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Who {
    A,
    B,
}

#[derive(Clone, Copy, Debug, PartialEq, Default)]
pub struct Matcher {
    pub all: Tags,
    pub any: Tags,
    pub none: Tags,
    pub def: Option<PhenomenonId>,
    /// Tags of the pinned phenomenon (with `def`), for exact ambiguity checks.
    pub def_tags: Option<Tags>,
}

impl Matcher {
    pub fn matches(&self, tags: Tags, def: PhenomenonId) -> bool {
        tags.contains_all(self.all)
            && (self.any.0 == 0 || tags.intersects(self.any))
            && !tags.intersects(self.none)
            && self.def.is_none_or(|d| d == def)
    }

    /// Could some phenomenon satisfy both matchers? Exact when either pins a phenomenon
    /// (its real tags are checked); otherwise conservative on tag constraints.
    fn can_overlap(&self, o: &Matcher) -> bool {
        match (self.def.zip(self.def_tags), o.def.zip(o.def_tags)) {
            (Some((x, _)), Some((y, _))) => {
                x == y
                    && self.matches(self.def_tags.unwrap(), x)
                    && o.matches(o.def_tags.unwrap(), y)
            }
            (Some((x, t)), None) => self.matches(t, x) && o.matches(t, x),
            (None, Some((y, t))) => self.matches(t, y) && o.matches(t, y),
            (None, None) => !self.all.intersects(o.none) && !o.all.intersects(self.none),
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum RuleOutput {
    /// The participant becomes another phenomenon in place (fresh lifetime, lineage + 1).
    Transform {
        who: Who,
        into: PhenomenonId,
    },
    Consume {
        who: Who,
    },
    SpawnField {
        phenomenon: PhenomenonId,
        at: Who,
    },
    Damage {
        at: Who,
        radius: f32,
        amount: i32,
    },
    Impulse {
        at: Who,
        radius: f32,
        strength: f32,
    },
    Status {
        at: Who,
        radius: f32,
        status: StatusId,
        ticks: u32,
    },
}

#[derive(Clone, Debug, PartialEq)]
pub struct Rule {
    pub name: String,
    pub priority: i32,
    pub a: Matcher,
    pub b: Matcher,
    pub outputs: Vec<RuleOutput>,
    /// Ticks before the same pair can trigger this rule again.
    pub cooldown: u32,
}

impl Rule {
    /// Whether the rule consumes or transforms participant `w`.
    pub fn ends(&self, w: Who) -> bool {
        self.outputs.iter().any(|o| {
            matches!(o, RuleOutput::Consume { who } | RuleOutput::Transform { who, .. } if *who == w)
        })
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Candidate {
    pub rule: u16,
    pub priority: i32,
    pub a: FieldId,
    pub b: FieldId,
    pub serial_a: u64,
    pub serial_b: u64,
}

/// Reaction runtime state (hashed).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct ReactionState {
    /// (serial low, serial high, rule, first tick it may fire again), sorted.
    pub contacts: Vec<(u64, u64, u16, u64)>,
    pub deferred: VecDeque<Candidate>,
    pub executed: u64,
    pub truncated: u64,
    pub dropped: u64,
    pub cascade_limited: u64,
    /// Candidates held back because the store had no room for their products.
    pub capacity_blocked: u64,
}

impl ReactionState {
    pub(crate) fn hash_into(&self, mix: &mut impl FnMut(u64)) {
        mix(self.contacts.len() as u64);
        for &(a, b, r, t) in &self.contacts {
            mix(a);
            mix(b);
            mix(r as u64);
            mix(t);
        }
        mix(self.deferred.len() as u64);
        for c in &self.deferred {
            mix(c.rule as u64);
            mix(((c.a.index as u64) << 32) | c.a.generation as u64);
            mix(((c.b.index as u64) << 32) | c.b.generation as u64);
        }
        for v in [
            self.executed,
            self.truncated,
            self.dropped,
            self.cascade_limited,
            self.capacity_blocked,
        ] {
            mix(v);
        }
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawMatcher {
    #[serde(default)]
    tags_all: Vec<String>,
    #[serde(default)]
    tags_any: Vec<String>,
    #[serde(default)]
    tags_none: Vec<String>,
    #[serde(default)]
    def: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "snake_case", deny_unknown_fields)]
pub(crate) enum RawOutput {
    Transform {
        who: Who,
        into: String,
    },
    Consume {
        who: Who,
    },
    SpawnField {
        phenomenon: String,
        at: Who,
    },
    Damage {
        at: Who,
        radius: f32,
        amount: i32,
    },
    Impulse {
        at: Who,
        radius: f32,
        strength: f32,
    },
    Status {
        at: Who,
        radius: f32,
        status: String,
        ticks: u32,
    },
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct RawRule {
    pub id: String,
    #[serde(default)]
    priority: i32,
    a: RawMatcher,
    b: RawMatcher,
    outputs: Vec<RawOutput>,
    #[serde(default = "default_cooldown")]
    cooldown: u32,
}

fn default_cooldown() -> u32 {
    60
}

pub(crate) fn build_rules(
    raw: &[RawRule],
    tags: &[String],
    phenomena: &[String],
    pheno_tags: &[Tags],
    statuses: &[String],
    errors: &mut Vec<String>,
) -> Vec<Rule> {
    let pheno = |n: &str, at: &str, errors: &mut Vec<String>| {
        let p = phenomena.iter().position(|x| x == n);
        if p.is_none() {
            errors.push(format!("{at}: unknown phenomenon {n:?}"));
        }
        PhenomenonId(p.unwrap_or(0) as u16)
    };
    let mut rules: Vec<Rule> = Vec::new();
    for (i, r) in raw.iter().enumerate() {
        let at = format!("reactions[{i}] ({:?})", r.id);
        let matcher = |m: &RawMatcher, side: &str, errors: &mut Vec<String>| Matcher {
            all: tag_mask(&m.tags_all, tags, &format!("{at}.{side}"), errors),
            any: tag_mask(&m.tags_any, tags, &format!("{at}.{side}"), errors),
            none: tag_mask(&m.tags_none, tags, &format!("{at}.{side}"), errors),
            def: m
                .def
                .as_deref()
                .map(|d| pheno(d, &format!("{at}.{side}"), errors)),
            def_tags: None,
        };
        let with_tags = |mut m: Matcher| {
            m.def_tags = m
                .def
                .map(|d| pheno_tags.get(d.0 as usize).copied().unwrap_or_default());
            m
        };
        let a = with_tags(matcher(&r.a, "a", errors));
        let b = with_tags(matcher(&r.b, "b", errors));
        let ok_r = |x: f32| x.is_finite() && x > 0.0 && x <= 1024.0;
        let mut outputs = Vec::new();
        if r.outputs.is_empty() || r.outputs.len() > 8 || r.cooldown > 36_000 {
            errors.push(format!("{at}: 1 to 8 outputs and cooldown <= 36000"));
        }
        for o in &r.outputs {
            outputs.push(match o {
                RawOutput::Transform { who, into } => RuleOutput::Transform {
                    who: *who,
                    into: pheno(into, &at, errors),
                },
                RawOutput::Consume { who } => RuleOutput::Consume { who: *who },
                RawOutput::SpawnField { phenomenon, at: w } => RuleOutput::SpawnField {
                    phenomenon: pheno(phenomenon, &at, errors),
                    at: *w,
                },
                RawOutput::Damage {
                    at: w,
                    radius,
                    amount,
                } => {
                    if !ok_r(*radius) || !(0..=1_000_000).contains(amount) {
                        errors.push(format!(
                            "{at}: damage radius in (0, 1024], amount in [0, 1e6]"
                        ));
                    }
                    RuleOutput::Damage {
                        at: *w,
                        radius: *radius,
                        amount: *amount,
                    }
                }
                RawOutput::Impulse {
                    at: w,
                    radius,
                    strength,
                } => {
                    if !ok_r(*radius) || !(0.0..=5000.0).contains(strength) {
                        errors.push(format!(
                            "{at}: impulse radius in (0, 1024], strength in [0, 5000]"
                        ));
                    }
                    RuleOutput::Impulse {
                        at: *w,
                        radius: *radius,
                        strength: *strength,
                    }
                }
                RawOutput::Status {
                    at: w,
                    radius,
                    status,
                    ticks,
                } => {
                    let s = statuses.iter().position(|x| x == status);
                    if s.is_none() {
                        errors.push(format!("{at}: unknown status {status:?}"));
                    }
                    if !ok_r(*radius) || !(1..=36_000).contains(ticks) {
                        errors.push(format!(
                            "{at}: status radius in (0, 1024], ticks in [1, 36000]"
                        ));
                    }
                    RuleOutput::Status {
                        at: *w,
                        radius: *radius,
                        status: StatusId(s.unwrap_or(0) as u16),
                        ticks: *ticks,
                    }
                }
            });
        }
        // Each participant is consumed or transformed at most once, never both (P1.4).
        for (w, n) in [(Who::A, "a"), (Who::B, "b")] {
            let ends = outputs
                .iter()
                .filter(|o| {
                    matches!(o, RuleOutput::Consume { who } | RuleOutput::Transform { who, .. } if *who == w)
                })
                .count();
            // (Rule::ends is the same predicate, used at runtime for permanent sources.)
            if ends > 1 {
                errors.push(format!(
                    "{at}: participant {n} is consumed or transformed more than once"
                ));
            }
        }
        let rule = Rule {
            name: r.id.clone(),
            priority: r.priority,
            a,
            b,
            outputs,
            cooldown: r.cooldown,
        };
        for (j, o) in rules.iter().enumerate() {
            let overlap = (rule.a.can_overlap(&o.a) && rule.b.can_overlap(&o.b))
                || (rule.a.can_overlap(&o.b) && rule.b.can_overlap(&o.a));
            if o.priority == rule.priority && overlap {
                errors.push(format!(
                    "{at}: ambiguous with reactions[{j}] ({:?}) at equal priority {}",
                    o.name, rule.priority
                ));
            }
        }
        rules.push(rule);
    }
    rules
}

impl World {
    /// (executed, truncated, dropped, cascade_limited) reaction counters.
    pub fn reaction_counters(&self) -> (u64, u64, u64, u64) {
        let r = &self.reactions;
        (r.executed, r.truncated, r.dropped, r.cascade_limited)
    }

    /// Reactions held back because their products had no room in the field store.
    pub fn reaction_capacity_blocked(&self) -> u64 {
        self.reactions.capacity_blocked
    }

    /// Transform policy (post-merge review P1.3): the field keeps its id, serial, position,
    /// previous position and orientation (oriented products such as a seam keep the
    /// fault's line). It becomes `into` with a fresh lifetime and age, the reaction's
    /// lineage and contributors, and answers to the reaction's initiator (`origin`: owner,
    /// team, credited), like a spawned product. Motion is kept only where the product
    /// supports it: Draw motion if it has `on_draw`; momentum (velocity, drag) if it has
    /// `on_carry` or is a projectile; push if either motion survives. Piercing hit history
    /// is kept only if the product also pierces.
    pub(crate) fn transform_field(
        &mut self,
        id: FieldId,
        into: PhenomenonId,
        origin: Origin,
        contributors: &[crate::entity::EntityId],
    ) {
        let Some(d) = self.pack.phenomenon_def(into).cloned() else {
            return;
        };
        let Some(f) = self.fields.get_mut(id) else {
            return;
        };
        let old = f.def;
        f.def = into;
        // The product is a new phenomenon: it no longer follows the caster.
        f.attached = false;
        f.remaining = d.lifetime;
        f.age = 0;
        f.lineage = origin.lineage;
        f.contributors = contributors.to_vec();
        f.owner = origin.owner;
        f.owner_team = origin.owner_team;
        f.credited = origin.credited;
        if d.on_draw.is_none() {
            f.draw = None;
        }
        let momentum = d.on_carry.is_some() || d.projectile.is_some();
        if !momentum {
            f.vel = Vec2::ZERO;
            f.drag = 0.0;
        } else if d.projectile.is_some() {
            // A projectile never inherits more speed than its own shape can take without
            // tunnelling (PR #12 review).
            f.vel = f.vel.clamp_length(d.shape.max_untunnelled_speed());
        }
        if !momentum && f.draw.is_none() {
            f.push = 0.0;
        }
        if !d.projectile.is_some_and(|p| p.pierce) {
            f.hit.clear();
        }
        let pos = self.fields.get(id).map_or(Vec2::ZERO, |f| f.pos);
        self.events.push(Event::FieldEnded {
            field: id,
            def: old,
            consumed: true,
            reason: crate::field::FieldEnd::Consumed,
            pos,
        });
        self.events.push(Event::FieldSpawned {
            field: id,
            def: into,
            action: None,
            parent: None,
        });
    }

    /// Radial damage, impulse and/or status around `pos` against actors not on
    /// `origin.owner_team` (slot order). Impulse: velocity += strength / mass, away from
    /// the centre; static actors ignore it.
    #[allow(clippy::too_many_arguments)] // one internal effect shared by every burst source
    pub(crate) fn radial_effect(
        &mut self,
        pos: Vec2,
        radius: f32,
        damage: i32,
        impulse: f32,
        status: Option<(StatusId, u32)>,
        origin: Origin,
        meter: bool,
    ) {
        self.radial_effect_except(pos, radius, damage, impulse, status, origin, meter, &[]);
    }

    /// `radial_effect` that leaves out `skip`; returns whom it reached (emitter `once` bursts).
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn radial_effect_except(
        &mut self,
        pos: Vec2,
        radius: f32,
        damage: i32,
        impulse: f32,
        status: Option<(StatusId, u32)>,
        origin: Origin,
        meter: bool,
        skip: &[EntityId],
    ) -> Vec<EntityId> {
        self.ensure_grid();
        let max_r = self.max_radius;
        let ents = &self.entities;
        let mut hits: Vec<u32> = Vec::new();
        self.grid.query(pos, radius + max_r, |i| {
            if let Some(e) = ents.by_index(i) {
                let r = radius + e.radius();
                if (e.pos - pos).length_squared() <= r * r && origin.owner_team != Some(e.team) {
                    hits.push(i);
                }
            }
        });
        hits.sort_unstable();
        let mut reached = Vec::new();
        for i in hits {
            let Some(id) = self.entities.id_at(i) else {
                continue; // defeated by an earlier hit of this burst
            };
            if skip.contains(&id) {
                continue;
            }
            reached.push(id);
            if impulse > 0.0 {
                let e = self.entities.get_mut(id).expect("live");
                if e.motion != Motion::Static {
                    let dir = (e.pos - pos).normalize_or(Vec2::new(1.0, 0.0));
                    e.vel += dir * (impulse / e.stats.get(StatId::Mass));
                }
            }
            if let Some((s, ticks)) = status {
                self.apply_status(id, s, ticks, origin.owner_team, origin.credited);
            }
            if damage > 0 {
                self.deal_damage(Hit {
                    target: id,
                    amount: damage,
                    owner: origin.owner,
                    owner_team: origin.owner_team,
                    credited: origin.credited,
                    meter,
                });
            }
        }
        reached
    }

    /// Highest-priority rule matching (a, b) in that role order.
    fn best_rule(&self, a: FieldId, b: FieldId) -> Option<(u16, i32)> {
        let (fa, fb) = (self.fields.get(a)?, self.fields.get(b)?);
        let (ta, tb) = (
            self.pack.phenomenon_def(fa.def)?.tags,
            self.pack.phenomenon_def(fb.def)?.tags,
        );
        let fixed = |d: PhenomenonId| {
            let d = self.pack.phenomenon_def(d)?;
            Some(d.permanent || d.source)
        };
        let (pa, pb) = (fixed(fa.def)?, fixed(fb.def)?);
        let mut best: Option<(u16, i32)> = None;
        for (i, r) in self.pack.reactions().iter().enumerate() {
            // Permanent environment sources (P2.3) and Ultimate sources (R51-C02) are
            // never consumed or transformed.
            if (pa && r.ends(Who::A)) || (pb && r.ends(Who::B)) {
                continue;
            }
            if r.a.matches(ta, fa.def)
                && r.b.matches(tb, fb.def)
                && best.is_none_or(|(_, p)| r.priority > p)
            {
                best = Some((i as u16, r.priority));
            }
        }
        best
    }

    fn overlapping(&self, a: FieldId, b: FieldId) -> bool {
        let (Some(fa), Some(fb)) = (self.fields.get(a), self.fields.get(b)) else {
            return false;
        };
        let (Some(da), Some(db)) = (
            self.pack.phenomenon_def(fa.def),
            self.pack.phenomenon_def(fb.def),
        ) else {
            return false;
        };
        da.shape
            .overlaps(fa.pos, fa.angle, &db.shape, fb.pos, fb.angle)
    }

    fn on_cooldown(&self, sa: u64, sb: u64, rule: u16) -> bool {
        let key = (sa.min(sb), sa.max(sb));
        self.reactions
            .contacts
            .iter()
            .any(|&(x, y, r, until)| (x, y) == key && r == rule && self.tick < until)
    }

    pub(crate) fn react(&mut self) {
        let pack = Arc::clone(&self.pack);
        if pack.reactions().is_empty() {
            return;
        }
        let rules = pack.rules();
        let tick = self.tick;
        // Forget contacts of dead fields and elapsed cooldowns.
        // Slot order is not serial order once slots are reused: sort before searching.
        let mut live: Vec<u64> = self.fields.iter().map(|(_, f)| f.serial).collect();
        live.sort_unstable();
        self.reactions.contacts.retain(|&(a, b, _, until)| {
            tick < until && live.binary_search(&a).is_ok() && live.binary_search(&b).is_ok()
        });

        // 1. Candidates (all-pairs over live fields; bounded by max_phenomena).
        let ids: Vec<(FieldId, u64, Vec2, f32)> = self
            .fields
            .iter()
            .map(|(id, f)| {
                (
                    id,
                    f.serial,
                    f.pos,
                    pack.phenomenon_def(f.def).map_or(0.0, |d| d.shape.reach()),
                )
            })
            .collect();
        let cap = rules.max_reaction_candidates as usize;
        let order = |c: &Candidate| {
            (
                std::cmp::Reverse(c.priority),
                c.rule,
                c.serial_a,
                c.serial_b,
            )
        };
        let mut fresh: Vec<Candidate> = Vec::with_capacity(cap.min(64));
        for i in 0..ids.len() {
            for j in i + 1..ids.len() {
                let (ia, sa, pa, ra) = ids[i];
                let (ib, sb, pb, rb) = ids[j];
                if (pa - pb).length_squared() > (ra + rb) * (ra + rb) || !self.overlapping(ia, ib) {
                    continue;
                }
                // Try both role orders: higher priority, then lower rule id, then the
                // lower serial plays `a` (independent of slot order).
                let ab = self.best_rule(ia, ib).map(|(r, p)| (r, p, ia, ib, sa, sb));
                let ba = self.best_rule(ib, ia).map(|(r, p)| (r, p, ib, ia, sb, sa));
                let pick = match (ab, ba) {
                    (Some(x), Some(y)) => Some(
                        if (std::cmp::Reverse(y.1), y.0, y.4) < (std::cmp::Reverse(x.1), x.0, x.4) {
                            y
                        } else {
                            x
                        },
                    ),
                    (x, y) => x.or(y),
                };
                let Some((rule, priority, a, b, serial_a, serial_b)) = pick else {
                    continue;
                };
                let key = (serial_a.min(serial_b), serial_a.max(serial_b));
                if self.on_cooldown(serial_a, serial_b, rule)
                    || self.reactions.deferred.iter().any(|c| {
                        // Only a deferral of the same rule suppresses: after a transform
                        // (same ids) a different rule may apply, and the stale deferral
                        // fails revalidation (PR #12 review).
                        c.rule == rule
                            && (c.serial_a.min(c.serial_b), c.serial_a.max(c.serial_b)) == key
                    })
                {
                    continue;
                }
                // Bounded best-K admission by the total order (P1.1).
                let c = Candidate {
                    rule,
                    priority,
                    a,
                    b,
                    serial_a,
                    serial_b,
                };
                let at = fresh.partition_point(|x| order(x) < order(&c));
                if fresh.len() < cap {
                    fresh.insert(at, c);
                } else {
                    self.reactions.truncated += 1;
                    if at < cap {
                        fresh.pop();
                        fresh.insert(at, c);
                    }
                }
            }
        }

        // 2-3. Deferred and fresh, stably by priority (deferred keep FIFO within a
        // priority and precede fresh of the same priority); execute within the budget.
        let mut queue: Vec<Candidate> = self.reactions.deferred.drain(..).collect();
        queue.extend(fresh);
        queue.sort_by_key(|c| std::cmp::Reverse(c.priority));
        let mut executed = 0u32;
        let defer = |s: &mut ReactionState, c: Candidate| {
            if s.deferred.len() < rules.max_deferred_reactions as usize {
                s.deferred.push_back(c);
            } else {
                s.dropped += 1;
            }
        };
        for c in queue {
            if executed >= rules.max_reactions_per_tick {
                // (A stale deferral is harmless: it can't suppress a different rule and
                // fails revalidation when its turn comes.)
                defer(&mut self.reactions, c);
                continue;
            }
            // Revalidate against current state.
            let still = self.overlapping(c.a, c.b)
                && self.best_rule(c.a, c.b).is_some_and(|(r, _)| r == c.rule)
                && !self.on_cooldown(c.serial_a, c.serial_b, c.rule);
            if !still {
                continue;
            }
            let (fa, fb) = (
                self.fields.get(c.a).cloned().expect("valid"),
                self.fields.get(c.b).cloned().expect("valid"),
            );
            let lineage = fa.lineage.max(fb.lineage);
            if lineage as u32 >= rules.max_lineage_depth {
                self.reactions.cascade_limited += 1;
                continue;
            }
            let rule = &pack.reactions()[c.rule as usize];
            // Capacity preflight (P1.4): required products need room; participants this
            // reaction consumes free their slots first. Blocked: fire nothing, defer.
            let spawns = rule
                .outputs
                .iter()
                .filter(|o| matches!(o, RuleOutput::SpawnField { .. }))
                .count();
            if spawns > 0 {
                let freed = [Who::A, Who::B]
                    .iter()
                    .filter(|&&w| rule.outputs.contains(&RuleOutput::Consume { who: w }))
                    .count();
                let free = (self.field_cap(false) + freed).saturating_sub(self.fields.len());
                if spawns > free {
                    self.reactions.capacity_blocked += 1;
                    defer(&mut self.reactions, c);
                    continue;
                }
            }
            executed += 1;
            self.reactions.executed += 1;
            let key = (c.serial_a.min(c.serial_b), c.serial_a.max(c.serial_b));
            self.reactions
                .contacts
                .push((key.0, key.1, c.rule, tick + rule.cooldown as u64));
            self.reactions.contacts.sort_unstable();
            let pos_of = |w: Who| if w == Who::A { fa.pos } else { fb.pos };
            let mid = (fa.pos + fb.pos) * 0.5;
            self.events.push(Event::Reaction {
                rule: c.rule,
                a: c.a,
                b: c.b,
                pos: mid,
            });
            // Products and effects answer to participant `a` (the initiator role) and keep
            // both participants as contributors.
            let mut contributors = fa.contributors.clone();
            for &x in &fb.contributors {
                if contributors.len() < MAX_CONTRIBUTORS && !contributors.contains(&x) {
                    contributors.push(x);
                }
            }
            let origin = Origin {
                owner: fa.owner,
                owner_team: fa.owner_team,
                credited: fa.credited,
                lineage: lineage + 1,
            };
            // Consumes first (they free capacity), then the rest in listed order.
            let consumes = rule
                .outputs
                .iter()
                .filter(|o| matches!(o, RuleOutput::Consume { .. }));
            let others = rule
                .outputs
                .iter()
                .filter(|o| !matches!(o, RuleOutput::Consume { .. }));
            for o in consumes.chain(others) {
                match *o {
                    RuleOutput::Transform { who, into } => {
                        let id = if who == Who::A { c.a } else { c.b };
                        self.transform_field(id, into, origin, &contributors);
                    }
                    RuleOutput::Consume { who } => {
                        self.end_field_as(
                            if who == Who::A { c.a } else { c.b },
                            crate::field::FieldEnd::Consumed,
                        );
                    }
                    RuleOutput::SpawnField { phenomenon, at } => {
                        if let Some(id) = self.spawn_field(phenomenon, pos_of(at), origin) {
                            if let Some(f) = self.fields.get_mut(id) {
                                f.contributors = contributors.clone();
                            }
                        }
                    }
                    RuleOutput::Damage { at, radius, amount } => {
                        self.radial_effect(pos_of(at), radius, amount, 0.0, None, origin, true)
                    }
                    RuleOutput::Impulse {
                        at,
                        radius,
                        strength,
                    } => self.radial_effect(pos_of(at), radius, 0, strength, None, origin, true),
                    RuleOutput::Status {
                        at,
                        radius,
                        status,
                        ticks,
                    } => self.radial_effect(
                        pos_of(at),
                        radius,
                        0,
                        0.0,
                        Some((status, ticks)),
                        origin,
                        true,
                    ),
                }
            }
        }
    }
}
