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
        let Some(src) = t.source else {
            if let Some(b) = m.standalone {
                self.radial_effect(t.dest, b.radius, b.damage, b.impulse, None, caster);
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
                self.end_field(src, true);
                self.radial_effect(f.pos, v.radius, v.damage, v.impulse, None, origin);
                if let Some(r) = v.residue {
                    if let Some(id) = self.spawn_field(r, f.pos, origin) {
                        if let Some(nf) = self.fields.get_mut(id) {
                            nf.contributors = contributors;
                        }
                    }
                }
            }
            Verb::Draw => {
                let d = def.on_draw.expect("eligibility checked");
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
                }
            }
        }
    }
}
