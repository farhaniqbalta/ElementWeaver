//! Property-based Manipulate (R51-D01, plan §2.6). Eligibility comes from tags; the
//! consequence comes from the selected phenomenon's own block (`on_vent`, `on_draw`).
//!
//! One resolver (`World::resolve_manipulate`) serves both the preview and execution.
//! Source selection has two deterministic models, chosen per world
//! (`WorldConfig::manipulate_select`) for the on-device comparison:
//! - **S1 ray then point (default):** source = the eligible field first along the aim ray
//!   (within its reach of the ray and `select_range` of the caster; ties: lower spawn
//!   serial), else the nearest eligible field inside the auto-aim cone; destination =
//!   the action's aim point.
//! - **S2 point then point:** source = the eligible field nearest the aim point (within
//!   `select_range` of it); destination = just in front of the caster (gather toward you).
//!
//! With no eligible source the action does its modest standalone effect at the aim point
//! and never redirects against intent.

use crate::action::{ActionId, Verb};
use crate::entity::EntityId;
use crate::field::{FieldId, Origin, MAX_CONTRIBUTORS};
use crate::vec2::Vec2;
use crate::world::{Event, ResolvedAim, World};

/// S1 = 0 (ray then point), S2 = 1 (point then point).
pub const SELECT_RAY: u8 = 0;
pub const SELECT_POINT: u8 = 1;
/// Air Carry captures at most this many fields per cast.
pub const CARRY_MAX: usize = 4;
/// S2 destination distance in front of the caster.
const GATHER_DISTANCE: f32 = 70.0;

/// Keep the lowest score; ties go to the lower spawn serial.
fn consider(best: &mut Option<(f32, u64, FieldId)>, score: f32, serial: u64, id: FieldId) {
    if best.is_none_or(|(s, ser, _)| score < s || (score == s && serial < ser)) {
        *best = Some((score, serial, id));
    }
}

/// What a Manipulate action would act on.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ManipulateTarget {
    pub verb: Verb,
    pub source: Option<FieldId>,
    pub dest: Vec2,
}

/// Field movement started by Water Draw (hashed with the field).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DrawMotion {
    pub dest: Vec2,
    pub speed: f32,
    pub push: f32,
}

impl World {
    /// Source and destination for `action` (a Manipulate action) with resolved `aim`.
    pub fn resolve_manipulate(
        &self,
        actor: EntityId,
        action: ActionId,
        aim: ResolvedAim,
    ) -> Option<ManipulateTarget> {
        let e = self.entities.get(actor)?;
        let m = self.pack.action_def(action)?.manipulate?;
        if let Some(r) = m.rupture {
            // Fault acts on the ground along the aim line: no source.
            return Some(ManipulateTarget {
                verb: m.verb,
                source: None,
                dest: e.pos + aim.aim * (r.offset + r.length * 0.5),
            });
        }
        if m.verb == Verb::Carry {
            // Air captures a sector; the preview shows the nearest captured field.
            return Some(ManipulateTarget {
                verb: m.verb,
                source: self.carry_targets(actor, aim.aim, m).first().copied(),
                dest: e.pos + aim.aim * m.select_range,
            });
        }
        let point = e.pos + aim.aim * aim.reach;
        let eligible = |def: crate::phenomena::PhenomenonId| {
            self.pack
                .phenomenon_def(def)
                .is_some_and(|d| d.tags.intersects(m.eligible) && m.verb.consequence_of(d))
        };
        let mut best: Option<(f32, u64, FieldId)> = None;
        let select = self.cfg.manipulate_select;
        if select == SELECT_POINT {
            for (id, f) in self.fields.iter() {
                let d = (f.pos - point).length();
                if eligible(f.def) && d <= m.select_range {
                    consider(&mut best, d, f.serial, id);
                }
            }
        } else {
            // First along the ray.
            for (id, f) in self.fields.iter() {
                if !eligible(f.def) {
                    continue;
                }
                let rel = f.pos - e.pos;
                let along = rel.dot(aim.aim);
                let perp = (rel - aim.aim * along).length();
                let reach = self
                    .pack
                    .phenomenon_def(f.def)
                    .map_or(0.0, |d| d.shape.reach());
                if along >= 0.0 && along <= m.select_range && perp <= reach {
                    consider(&mut best, along, f.serial, id);
                }
            }
            // Fallback: nearest eligible inside the auto-aim cone.
            if best.is_none() {
                let half_cos = (self.pack.rules().auto_aim_cone_deg * 0.5)
                    .to_radians()
                    .cos();
                for (id, f) in self.fields.iter() {
                    let rel = f.pos - e.pos;
                    let d = rel.length();
                    if eligible(f.def)
                        && d <= m.select_range
                        && (d < 1e-6 || rel.dot(aim.aim) / d >= half_cos - 1e-6)
                    {
                        consider(&mut best, d, f.serial, id);
                    }
                }
            }
        }
        let dest = if select == SELECT_POINT {
            e.pos + aim.aim * GATHER_DISTANCE
        } else {
            point
        };
        Some(ManipulateTarget {
            verb: m.verb,
            source: best.map(|(_, _, id)| id),
            dest,
        })
    }

    /// Preview for a tap (zero aim) or a drag (`raw` non-zero) on `slot`.
    pub fn preview_manipulate(
        &self,
        actor: EntityId,
        slot: crate::action::SlotId,
        raw: Vec2,
    ) -> Option<ManipulateTarget> {
        let e = self.entities.get(actor)?;
        let arch = self.pack.archetype_def(e.archetype)?;
        let base = arch.slots.get(slot.0 as usize).copied().flatten()?;
        let element = e.loadout.as_ref().and_then(|l| l.active());
        let action = self.pack.action_def(base)?.variant_for(base, element);
        let aim = self.resolve_aim(actor, action, raw, None);
        self.resolve_manipulate(actor, action, aim)
    }

    /// Execute a Manipulate action at its active start.
    pub(crate) fn execute_manipulate(
        &mut self,
        actor: EntityId,
        action: ActionId,
        aim: ResolvedAim,
    ) {
        let Some(t) = self.resolve_manipulate(actor, action, aim) else {
            return;
        };
        let Some(e) = self.entities.get(actor) else {
            return;
        };
        let caster = Origin {
            owner: actor,
            owner_team: Some(e.team),
            credited: actor,
            lineage: 0,
        };
        let m = self
            .pack
            .action_def(action)
            .and_then(|a| a.manipulate)
            .expect("manipulate action");
        self.events.push(Event::Manipulate {
            actor,
            verb: t.verb as u8,
            source: t.source,
            pos: t
                .source
                .and_then(|s| self.fields.get(s))
                .map_or(t.dest, |f| f.pos),
        });
        if let Some(r) = m.rupture {
            self.rupture(t.dest, aim.aim, r, caster);
            return;
        }
        if t.verb == Verb::Carry {
            let captured = self.carry_targets(actor, aim.aim, m);
            if captured.is_empty() {
                if let Some(b) = m.standalone {
                    self.radial_effect(t.dest, b.radius, b.damage, b.impulse, None, caster, true);
                }
                return;
            }
            for id in captured {
                let def = self
                    .fields
                    .get(id)
                    .and_then(|f| self.pack.phenomenon_def(f.def))
                    .cloned()
                    .expect("live");
                let c = def.on_carry.expect("eligibility checked");
                if let Some(f) = self.fields.get_mut(id) {
                    // Redirection with momentum; the caster's team takes over (a hostile
                    // projectile now flies at its former allies).
                    f.vel = aim.aim * c.speed;
                    f.angle = aim.aim.y.atan2(aim.aim.x);
                    f.drag = c.drag;
                    f.push = c.push;
                    f.draw = None;
                    f.owner_team = caster.owner_team;
                    f.credited = actor;
                    f.lineage = 0;
                    if f.contributors.len() < MAX_CONTRIBUTORS && !f.contributors.contains(&actor) {
                        f.contributors.push(actor);
                    }
                }
            }
            return;
        }
        let Some(src) = t.source else {
            if let Some(b) = m.standalone {
                self.radial_effect(t.dest, b.radius, b.damage, b.impulse, None, caster, true);
            }
            return;
        };
        let f = self
            .fields
            .get(src)
            .cloned()
            .expect("resolved source is live");
        let def = self
            .pack
            .phenomenon_def(f.def)
            .cloned()
            .expect("pack phenomenon");
        // The manipulator answers for what happens next; earlier contributors stay traceable.
        let mut contributors = f.contributors.clone();
        if contributors.len() < MAX_CONTRIBUTORS && !contributors.contains(&actor) {
            contributors.push(actor);
        }
        // A deliberate player action restarts lineage: the cascade limit counts automatic
        // reaction generations, so a legitimate new action can always restart an
        // interaction (R2 §8).
        let origin = caster;
        match t.verb {
            Verb::Vent => {
                let v = def.on_vent.expect("eligibility checked");
                self.end_field_as(src, crate::field::FieldEnd::Consumed);
                self.radial_effect(f.pos, v.radius, v.damage, v.impulse, None, origin, true);
                if let Some(r) = v.residue {
                    if let Some(id) = self.spawn_field(r, f.pos, origin) {
                        if let Some(nf) = self.fields.get_mut(id) {
                            nf.contributors = contributors;
                        }
                    }
                }
            }
            Verb::Fault | Verb::Carry => unreachable!("handled before single-source verbs"),
            Verb::Draw => {
                let d = def.on_draw.expect("eligibility checked");
                // A source (e.g. a pool) stays put: Draw pulls a fresh phenomenon out of it.
                let src = match d.spawn {
                    Some(p) => match self.spawn_field(p, f.pos, origin) {
                        Some(id) => id,
                        None => return,
                    },
                    None => src,
                };
                if let Some(nf) = self.fields.get_mut(src) {
                    nf.draw = Some(DrawMotion {
                        dest: t.dest,
                        speed: d.speed,
                        push: d.push,
                    });
                    nf.credited = actor;
                    nf.owner_team = caster.owner_team;
                    nf.contributors = contributors;
                    nf.lineage = 0;
                    nf.push = d.push;
                }
            }
        }
    }

    /// Earth Fault: shove actors touching the rupture away from its axis (impulse / mass),
    /// damage them (slot order), and mark the rupture with its line phenomenon.
    fn rupture(&mut self, center: Vec2, aim: Vec2, r: crate::action::Rupture, origin: Origin) {
        let angle = aim.y.atan2(aim.x);
        let shape = crate::phenomena::Shape::Line {
            length: r.length,
            width: r.width,
        };
        self.ensure_grid();
        let max_r = self.max_radius;
        let ents = &self.entities;
        let mut hits: Vec<u32> = Vec::new();
        self.grid.query(center, shape.reach() + max_r, |i| {
            if let Some(e) = ents.by_index(i) {
                if shape.touches(center, angle, e.pos, e.radius())
                    && origin.owner_team != Some(e.team)
                {
                    hits.push(i);
                }
            }
        });
        hits.sort_unstable();
        for i in hits {
            let Some(id) = self.entities.id_at(i) else {
                continue;
            };
            let e = self.entities.get_mut(id).expect("live");
            if e.motion != crate::entity::Motion::Static && r.impulse > 0.0 {
                let dir = shape.away(center, angle, e.pos);
                e.vel += dir * (r.impulse / e.stats.get(crate::stats::StatId::Mass));
            }
            if r.damage > 0 {
                self.deal_damage(crate::world::Hit {
                    target: id,
                    amount: r.damage,
                    owner: origin.owner,
                    owner_team: origin.owner_team,
                    credited: origin.credited,
                    meter: true,
                });
            }
        }
        if let Some(p) = r.spawn {
            self.spawn_field_oriented(p, center, angle, origin);
        }
    }

    /// Air Carry capture: eligible fields within `select_range` of the caster inside a
    /// 90-degree sector around the aim, nearest first (spawn serial on ties), at most
    /// `CARRY_MAX`.
    fn carry_targets(
        &self,
        actor: EntityId,
        aim: Vec2,
        m: crate::action::Manipulate,
    ) -> Vec<FieldId> {
        let Some(e) = self.entities.get(actor) else {
            return Vec::new();
        };
        let half_cos = 45f32.to_radians().cos();
        let mut found: Vec<(f32, u64, FieldId)> = self
            .fields
            .iter()
            .filter_map(|(id, f)| {
                let d = self.pack.phenomenon_def(f.def)?;
                let rel = f.pos - e.pos;
                let dist = rel.length();
                let inside =
                    dist <= m.select_range && (dist < 1e-6 || rel.dot(aim) / dist >= half_cos);
                (d.tags.intersects(m.eligible) && d.on_carry.is_some() && inside)
                    .then_some((dist, f.serial, id))
            })
            .collect();
        found.sort_by(|a, b| a.0.total_cmp(&b.0).then(a.1.cmp(&b.1)));
        found
            .into_iter()
            .take(CARRY_MAX)
            .map(|(_, _, id)| id)
            .collect()
    }
}
