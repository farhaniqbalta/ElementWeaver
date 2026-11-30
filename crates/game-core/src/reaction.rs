//! Reaction rules and the bounded deterministic reaction pass (M5 spec, plan §2.3).
//!
//! Rules match field pairs by tags (properties), optionally pinned to a phenomenon for
//! curated signature overrides at higher priority. No match is a valid outcome.
//! Outputs come from a closed set: transform, consume, spawn field, radial damage,
//! radial impulse and radial status.
//!
//! Pass (after actions, each tick):
//! 1. Candidates from the current field state: overlapping pairs (stable slot order),
//!    skipping pairs whose rule fired within its cooldown (contact deduplication). The
//!    highest-priority matching rule wins; equal-priority ambiguity is rejected at load.
//! 2. Order: (priority desc, rule id, participant spawn serials). Deferred candidates
//!    from earlier ticks (FIFO) go first.
//! 3. Execute up to `max_reactions_per_tick`, revalidating each (alive, same generation,
//!    still overlapping, rule still matches, lineage under `max_lineage_depth`). The rest
//!    are deferred (bounded FIFO); overflow and truncation are counted.

use crate::entity::Motion;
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

    /// Radial damage, impulse and/or status around `pos` against actors not on
    /// `origin.owner_team` (slot order). Impulse: velocity += strength / mass, away from
    /// the centre; static actors ignore it.
    pub(crate) fn radial_effect(
        &mut self,
        pos: Vec2,
        radius: f32,
        damage: i32,
        impulse: f32,
        status: Option<(StatusId, u32)>,
        origin: Origin,
    ) {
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
        for i in hits {
            let Some(id) = self.entities.id_at(i) else {
                continue; // defeated by an earlier hit of this burst
            };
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
                });
            }
        }
    }

    /// Highest-priority rule matching (a, b) in that role order.
    fn best_rule(&self, a: FieldId, b: FieldId) -> Option<(u16, i32)> {
        let (fa, fb) = (self.fields.get(a)?, self.fields.get(b)?);
        let (ta, tb) = (
            self.pack.phenomenon_def(fa.def)?.tags,
            self.pack.phenomenon_def(fb.def)?.tags,
        );
        let mut best: Option<(u16, i32)> = None;
        for (i, r) in self.pack.reactions().iter().enumerate() {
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
        let mut fresh: Vec<Candidate> = Vec::new();
        'outer: for i in 0..ids.len() {
            for j in i + 1..ids.len() {
                let (ia, sa, pa, ra) = ids[i];
                let (ib, sb, pb, rb) = ids[j];
                if (pa - pb).length_squared() > (ra + rb) * (ra + rb) || !self.overlapping(ia, ib) {
                    continue;
                }
                // Try both role orders; the lower serial plays `a` on equal priority.
                let ab = self.best_rule(ia, ib).map(|(r, p)| (r, p, ia, ib, sa, sb));
                let ba = self.best_rule(ib, ia).map(|(r, p)| (r, p, ib, ia, sb, sa));
                let pick = match (ab, ba) {
                    (Some(x), Some(y)) => Some(if y.1 > x.1 || (y.1 == x.1 && y.0 < x.0) {
                        y
                    } else {
                        x
                    }),
                    (x, y) => x.or(y),
                };
                let Some((rule, priority, a, b, serial_a, serial_b)) = pick else {
                    continue;
                };
                if self.on_cooldown(serial_a, serial_b, rule)
                    || self
                        .reactions
                        .deferred
                        .iter()
                        .any(|c| c.serial_a == serial_a && c.serial_b == serial_b)
                {
                    continue;
                }
                if fresh.len() >= rules.max_reaction_candidates as usize {
                    self.reactions.truncated += 1;
                    break 'outer;
                }
                fresh.push(Candidate {
                    rule,
                    priority,
                    a,
                    b,
                    serial_a,
                    serial_b,
                });
            }
        }
        fresh.sort_by(|x, y| {
            y.priority
                .cmp(&x.priority)
                .then(x.rule.cmp(&y.rule))
                .then(x.serial_a.cmp(&y.serial_a))
                .then(x.serial_b.cmp(&y.serial_b))
        });

        // 2-3. Deferred first, then fresh; execute within the per-tick budget.
        let mut queue: Vec<Candidate> = self.reactions.deferred.drain(..).collect();
        queue.extend(fresh);
        let mut executed = 0u32;
        for c in queue {
            if executed >= rules.max_reactions_per_tick {
                if self.reactions.deferred.len() < rules.max_deferred_reactions as usize {
                    self.reactions.deferred.push_back(c);
                } else {
                    self.reactions.dropped += 1;
                }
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
            executed += 1;
            self.reactions.executed += 1;
            let key = (c.serial_a.min(c.serial_b), c.serial_a.max(c.serial_b));
            let rule = &pack.reactions()[c.rule as usize];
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
            for o in &rule.outputs {
                match *o {
                    RuleOutput::Transform { who, into } => {
                        let id = if who == Who::A { c.a } else { c.b };
                        let life = pack.phenomenon_def(into).map_or(1, |d| d.lifetime);
                        if let Some(f) = self.fields.get_mut(id) {
                            let old = f.def;
                            f.def = into;
                            f.remaining = life;
                            f.age = 0;
                            f.lineage = lineage + 1;
                            f.contributors = contributors.clone();
                            self.events.push(Event::FieldEnded {
                                field: id,
                                def: old,
                                consumed: true,
                            });
                            self.events.push(Event::FieldSpawned {
                                field: id,
                                def: into,
                            });
                        }
                    }
                    RuleOutput::Consume { who } => {
                        self.end_field(if who == Who::A { c.a } else { c.b }, true);
                    }
                    RuleOutput::SpawnField { phenomenon, at } => {
                        if let Some(id) = self.spawn_field(phenomenon, pos_of(at), origin) {
                            if let Some(f) = self.fields.get_mut(id) {
                                f.contributors = contributors.clone();
                            }
                        }
                    }
                    RuleOutput::Damage { at, radius, amount } => {
                        self.radial_effect(pos_of(at), radius, amount, 0.0, None, origin)
                    }
                    RuleOutput::Impulse {
                        at,
                        radius,
                        strength,
                    } => self.radial_effect(pos_of(at), radius, 0, strength, None, origin),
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
                    ),
                }
            }
        }
    }
}
