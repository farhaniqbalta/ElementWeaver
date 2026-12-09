//! AI think pass (ADR 0010). Runs inside the core each tick after external commands and
//! spawning, before the action update. It reads world state, then issues the same
//! `Command`s touch input produces (ADR 0006), applied in actor slot order.
//!
//! Per AI actor:
//! 1. **Target:** keep the current target until `retarget_at` or until it is gone, then
//!    take the flow field's nearest goal at the actor's position.
//! 2. **Move:** straight at the target when the segment is clear of obstacles, else
//!    along the shared flow field (holding when the target is unreachable). Actors in
//!    attack range with a usable path hold position. An attack that needs a clear path
//!    (`attack_needs_clear_path`, the default) is never requested through an obstacle:
//!    the actor navigates around it instead. A projectile attack ignores solid phenomena
//!    (Stone Bastion) here: its shot stops on the wall (M61-D14).
//! 3. **Attack admission:** in-range, ready actors request an attack. Requests are granted
//!    nearest-first (slot order on ties) while the target has fewer than
//!    `max_attackers` committed (windup or active) attackers, the role is under its cap,
//!    and `attack_gap_ticks` have passed since the last admitted start on that target.
//!    The admitted target is captured (`Brain::attack_target`) and holds the reservation
//!    for the whole commitment, even if the actor retargets during windup.
//!    A granted actor presses its attack slot with a non-zero aim at the target, so the
//!    windup direction is committed and no auto-aim scan runs.

use crate::action::Phase;
use crate::ai::Pressure;
use crate::command::{Command, CommandKind};
use crate::entity::EntityId;
use crate::nav::FlowField;
use crate::pack::TeamId;
use crate::vec2::Vec2;
use crate::world::World;
use std::sync::Arc;

struct Request {
    actor: EntityId,
    target: EntityId,
    role: u8,
    dist: f32,
    aim: Vec2,
}

impl World {
    /// Make sure flow fields exist and are current for every (team, nav class) used by a
    /// live AI actor. Full rebuild when goal cells or obstacles changed.
    fn update_nav(&mut self) {
        let pack = Arc::clone(&self.pack);
        let mut needed: Vec<(TeamId, u8)> = Vec::new();
        for (_, e) in self.entities.iter() {
            if let Some(ai) = e
                .brain
                .and(pack.archetype_def(e.archetype).and_then(|a| a.ai.as_ref()))
            {
                let k = (e.team, ai.nav_class);
                if !needed.contains(&k) {
                    needed.push(k);
                }
            }
        }
        if needed.is_empty() {
            return;
        }
        let (w, h) = (self.cfg.width, self.cfg.height);
        let cell = self.map().map_or(32.0, |m| m.nav_cell);
        let map = self.map.map(|mi| &pack.maps()[mi]);
        let fixed = self.map_colliders();
        let moving = self.solid_colliders();
        let mut goals: Vec<(EntityId, usize)> = Vec::new();
        for (team, class) in needed {
            let slot = match self
                .nav
                .iter()
                .position(|(t, c, _)| *t == team && *c == class)
            {
                Some(i) => i,
                None => {
                    let clearance = pack.nav_classes()[class as usize].clearance;
                    self.nav
                        .push((team, class, FlowField::new(w, h, cell, clearance)));
                    self.nav.len() - 1
                }
            };
            let field = &mut self.nav[slot].2;
            if field.epoch() != self.obstacle_epoch {
                field.derive_walkable_split(
                    w,
                    h,
                    &fixed,
                    &moving,
                    &|p| map.is_some_and(|m| !m.playable(p)),
                    self.obstacle_epoch,
                );
            }
            goals.clear();
            for (id, o) in self.entities.iter() {
                if o.team != team && o.actions.is_some() {
                    goals.push((id, field.cell_of(o.pos)));
                }
            }
            if field.needs_rebuild(&goals) {
                let t = std::time::Instant::now();
                field.rebuild(&goals);
                let us = t.elapsed().as_secs_f32() * 1e6;
                let d = &mut self.diagnostics;
                d.nav_rebuilds += 1;
                d.nav_rebuild_us_last = us;
                d.nav_rebuild_us_max = d.nav_rebuild_us_max.max(us);
                d.nav_rebuild_us_total += us as f64;
            }
        }
    }

    /// The flow field AI actors of `team` with `class` follow (debug views, tests).
    pub fn flow_field(&self, team: TeamId, class: u8) -> Option<&FlowField> {
        self.nav
            .iter()
            .find(|(t, c, _)| *t == team && *c == class)
            .map(|(_, _, f)| f)
    }

    fn active_pressure(&self) -> Pressure {
        match self.pressure {
            Some(p) => self.pack.pressures()[p].clone(),
            None => Pressure::unbounded(self.pack.roles().len()),
        }
    }

    pub(crate) fn think(&mut self) {
        self.update_nav();
        let pack = Arc::clone(&self.pack);
        let pressure = self.active_pressure();
        let tick = self.tick;
        // The boundary capsules are tested only for segments that come near the rim: a
        // 500-strong crowd would otherwise run 180 capsule tests each, every tick.
        let (colliders, band) = self.colliders_and_band();
        // A wall that stops projectiles (solid phenomenon) does not hold back an attack
        // that launches one: its shots hit the wall instead (M61-D14).
        let (map_colliders, _) = self.map_colliders_and_band();
        let map = self.map.map(|mi| &pack.maps()[mi]);
        let mut cmds = std::mem::take(&mut self.ai_cmds);
        cmds.clear();
        let mut requests: Vec<Request> = Vec::new();
        // (target, role) -> committed attackers, from current action state.
        let mut committed: Vec<(EntityId, u8, u32)> = Vec::new();

        for idx in 0..self.entities.capacity() as u32 {
            let Some(id) = self.entities.id_at(idx) else {
                continue;
            };
            let e = self.entities.by_index(idx).expect("live");
            let (Some(brain), Some(ai)) = (
                e.brain,
                pack.archetype_def(e.archetype).and_then(|a| a.ai.as_ref()),
            ) else {
                continue;
            };
            let cur = e.actions.as_ref().and_then(|a| a.current.as_ref());
            let attacking = cur.is_some_and(|c| {
                c.slot == ai.attack_slot
                    && matches!(
                        pack.action_def(c.action).and_then(|d| d.phase_at(c.t)),
                        Some(Phase::Windup) | Some(Phase::Active)
                    )
            });
            // Reservations follow the admitted target, never the (retargetable) current one.
            let mut b = brain;
            // Released when the attack completes or is cancelled (no longer committed), when
            // the admitted target is gone, and implicitly when the attacker dies.
            if !attacking
                || b.attack_target
                    .is_some_and(|t| self.entities.get(t).is_none())
            {
                b.attack_target = None;
            }
            if let (true, Some(t)) = (attacking, b.attack_target) {
                match committed
                    .iter_mut()
                    .find(|(ct, r, _)| *ct == t && *r == ai.role)
                {
                    Some(c) => c.2 += 1,
                    None => committed.push((t, ai.role, 1)),
                }
            }
            let field = self
                .nav
                .iter()
                .find(|(t, c, _)| *t == e.team && *c == ai.nav_class)
                .map(|(_, _, f)| f);

            // 1. Target.
            let valid = b.target.and_then(|t| self.entities.get(t)).is_some();
            if !valid || tick >= b.retarget_at {
                b.target = field.and_then(|f| f.goal_at(e.pos));
                b.retarget_at = tick + pressure.retarget_ticks as u64;
            }
            // 2. Move (and 3. request).
            let mut intent = Vec2::ZERO;
            if let Some(t) = b.target.and_then(|t| self.entities.get(t)) {
                let d = t.pos - e.pos;
                let dist = d.length();
                let gap = dist - t.radius() - e.radius();
                let dir = d.normalize_or(Vec2::from_angle(e.facing));
                let r = e.radius() * 0.9;
                let blocked = |cs: &[crate::map::Collider]| {
                    cs.iter().any(|c| c.blocks_segment(e.pos, t.pos, r))
                        || (!band.is_empty()
                            && !map.is_some_and(|m| m.chord_far_from_rim(e.pos, t.pos, r))
                            && band.iter().any(|c| c.blocks_segment(e.pos, t.pos, r)))
                };
                let clear = !blocked(&colliders);
                let shoots = pack
                    .archetype_def(e.archetype)
                    .and_then(|a| a.slots.get(ai.attack_slot.0 as usize).copied().flatten())
                    .and_then(|a| pack.action_def(a))
                    .is_some_and(|d| {
                        d.outputs.iter().any(|o| {
                            o.speed > 0.0
                                && pack
                                    .phenomenon_def(o.phenomenon)
                                    .is_some_and(|p| p.projectile.is_some())
                        })
                    });
                let attack_clear = if shoots {
                    !blocked(&map_colliders)
                } else {
                    clear
                };
                if gap <= ai.attack_range && (attack_clear || !ai.attack_needs_clear_path) {
                    let ready = e.actions.as_ref().is_some_and(|st| {
                        st.current.is_none()
                            && pack
                                .archetype_def(e.archetype)
                                .and_then(|a| {
                                    a.slots.get(ai.attack_slot.0 as usize).copied().flatten()
                                })
                                .is_some_and(|a| st.ready_at(a) <= tick)
                    });
                    if ready {
                        requests.push(Request {
                            actor: id,
                            target: b.target.expect("checked"),
                            role: ai.role,
                            dist,
                            aim: dir,
                        });
                    }
                } else if clear {
                    intent = dir;
                } else {
                    // Blocked: follow the field toward a reachable position. Direct pursuit
                    // only at the goal cell; hold when the target is unreachable.
                    intent = match field.and_then(|f| f.dir_at(e.pos)) {
                        Some(d) => d,
                        None if field.is_none_or(|f| f.reachable(e.pos)) => dir,
                        None => Vec2::ZERO,
                    };
                }
            }
            if e.move_intent != intent {
                cmds.push(Command {
                    tick,
                    actor: id,
                    kind: CommandKind::Move {
                        x: intent.x,
                        y: intent.y,
                    },
                });
            }
            if let Some(e) = self.entities.by_index_mut(idx) {
                e.brain = Some(b);
            }
        }

        // 3. Admission, nearest first, slot order on ties.
        requests.sort_by(|a, b| {
            a.dist
                .total_cmp(&b.dist)
                .then(a.actor.index.cmp(&b.actor.index))
        });
        self.last_admit
            .retain(|(t, _)| self.entities.get(*t).is_some());
        for r in &requests {
            let total: u32 = committed
                .iter()
                .filter(|c| c.0 == r.target)
                .map(|c| c.2)
                .sum();
            let role: u32 = committed
                .iter()
                .find(|c| c.0 == r.target && c.1 == r.role)
                .map_or(0, |c| c.2);
            let cap = pressure
                .role_caps
                .get(r.role as usize)
                .copied()
                .unwrap_or(u32::MAX);
            let last = self
                .last_admit
                .iter()
                .find(|(t, _)| *t == r.target)
                .map(|&(_, at)| at);
            let gap_ok = last.is_none_or(|at| tick >= at + pressure.attack_gap_ticks as u64);
            if total >= pressure.max_attackers || role >= cap || !gap_ok {
                continue;
            }
            let e = self.entities.get(r.actor).expect("requester alive");
            let ai = pack
                .archetype_def(e.archetype)
                .and_then(|a| a.ai.as_ref())
                .expect("ai");
            let slot = ai.attack_slot;
            cmds.push(Command {
                tick,
                actor: r.actor,
                kind: CommandKind::SlotPress {
                    slot,
                    aim_x: r.aim.x,
                    aim_y: r.aim.y,
                },
            });
            cmds.push(Command {
                tick,
                actor: r.actor,
                kind: CommandKind::SlotRelease { slot },
            });
            match committed
                .iter_mut()
                .find(|c| c.0 == r.target && c.1 == r.role)
            {
                Some(c) => c.2 += 1,
                None => committed.push((r.target, r.role, 1)),
            }
            if let Some(b) = self
                .entities
                .get_mut(r.actor)
                .and_then(|e| e.brain.as_mut())
            {
                b.attack_target = Some(r.target);
            }
            match self.last_admit.iter_mut().find(|(t, _)| *t == r.target) {
                Some(l) => l.1 = tick,
                None => {
                    self.last_admit.push((r.target, tick));
                    self.last_admit
                        .sort_by_key(|(t, _)| (t.index, t.generation));
                }
            }
        }
        for c in &cmds {
            self.apply(*c);
        }
        self.ai_cmds = cmds;
    }
}
