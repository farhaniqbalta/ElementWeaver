//! Bounded deterministic encounter spawning.
//!
//! Waves expand into pending spawn requests (bounded queue). Each tick, due requests
//! spawn in (due tick, sequence) order while the encounter's live count is under
//! `live_cap` and the per-tick budget lasts; the rest wait (deferred, never reordered).
//! A request that would overflow the queue is dropped and counted.

use crate::encounter::Pattern;
use crate::pack::TeamId;
use crate::vec2::Vec2;
use crate::world::World;

#[derive(Clone, Debug, PartialEq)]
pub struct GroupState {
    pub next_at: u64,
    /// Waves still to run; u32::MAX = unlimited.
    pub waves_left: u32,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Pending {
    pub due: u64,
    pub seq: u64,
    pub group: u16,
    pub pos: Vec2,
}

#[derive(Clone, Debug, PartialEq)]
pub struct EncounterState {
    pub def: usize,
    pub start: u64,
    pub groups: Vec<GroupState>,
    /// Sorted by (due, seq).
    pub pending: Vec<Pending>,
    pub seq: u64,
    pub spawned: u64,
    pub dropped: u64,
    /// Due requests whose position stayed blocked after collision correction.
    pub rejected: u64,
}

impl EncounterState {
    pub(crate) fn hash_into(&self, mix: &mut impl FnMut(u64)) {
        mix(self.def as u64);
        mix(self.start);
        mix(self.seq);
        mix(self.spawned);
        mix(self.dropped);
        mix(self.rejected);
        mix(self.groups.len() as u64);
        for g in &self.groups {
            mix(g.next_at);
            mix(g.waves_left as u64);
        }
        mix(self.pending.len() as u64);
        for p in &self.pending {
            mix(p.due);
            mix(p.seq);
            mix(p.group as u64);
            mix(p.pos.x.to_bits() as u64);
            mix(p.pos.y.to_bits() as u64);
        }
    }
}

/// Snapshot of encounter progress for UI and benchmarks.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct EncounterStatus {
    pub live: u32,
    pub pending: u32,
    pub spawned: u64,
    pub dropped: u64,
    pub rejected: u64,
    /// Every wave has run and nothing is pending.
    pub waves_done: bool,
    /// Waves done and no spawned actor is alive.
    pub cleared: bool,
}

impl World {
    /// Start (or restart) an encounter and select a pressure profile. The world must have
    /// been built from the encounter's map. Returns false (and changes nothing) otherwise.
    ///
    /// Transition policy: the previous encounter is torn down first. Its live actors are
    /// despawned in slot order (Despawned events, no deaths or credit), so no actor keeps
    /// a group index from the previous encounter definition.
    ///
    /// It is also the reset boundary for element orbs: teardown despawns carriers without
    /// dropping any, and live orbs are cleared **without** `OfferEnded` events (consumers
    /// read the orb list). Orb serials carry on, so a claim on a cleared orb is refused.
    pub fn start_encounter(&mut self, encounter: usize, pressure: Option<usize>) -> bool {
        let pack = std::sync::Arc::clone(&self.pack);
        let Some(def) = pack.encounters().get(encounter) else {
            return false;
        };
        if self.map != Some(def.map) || pressure.is_some_and(|p| p >= pack.pressures().len()) {
            return false;
        }
        let leftovers: Vec<crate::entity::EntityId> = self
            .entities
            .iter()
            .filter(|(_, e)| e.group.is_some())
            .map(|(id, _)| id)
            .collect();
        for id in leftovers {
            self.despawn(id);
        }
        self.offers.clear();
        self.pressure = pressure;
        if def.sources {
            self.spawn_sources();
        }
        self.encounter = Some(EncounterState {
            def: encounter,
            start: self.tick,
            groups: def
                .groups
                .iter()
                .map(|g| GroupState {
                    next_at: self.tick + g.at as u64,
                    waves_left: if g.times == 0 { u32::MAX } else { g.times },
                })
                .collect(),
            pending: Vec::new(),
            seq: 0,
            spawned: 0,
            dropped: 0,
            rejected: 0,
        });
        true
    }

    /// Spawn the map's environment sources (pack `environment` by source kind) as
    /// environment-owned phenomena, once per world. Returns how many were spawned.
    pub fn spawn_sources(&mut self) -> usize {
        if self.sources_spawned {
            return 0;
        }
        self.sources_spawned = true;
        let pack = std::sync::Arc::clone(&self.pack);
        let Some(map) = self.map() else {
            return 0;
        };
        let list: Vec<_> = map
            .sources
            .iter()
            .filter_map(|s| pack.environment_for(&s.kind).map(|p| (p, s.pos)))
            .collect();
        let mut n = 0;
        for (p, pos) in list {
            n += self
                .spawn_field(p, pos, crate::field::Origin::ENVIRONMENT)
                .is_some() as usize;
        }
        n
    }

    pub fn encounter_status(&self) -> Option<EncounterStatus> {
        let enc = self.encounter.as_ref()?;
        let live = self
            .entities
            .iter()
            .filter(|(_, e)| e.group.is_some())
            .count() as u32;
        let done = enc.groups.iter().all(|g| g.waves_left == 0);
        Some(EncounterStatus {
            live,
            pending: enc.pending.len() as u32,
            spawned: enc.spawned,
            dropped: enc.dropped,
            rejected: enc.rejected,
            waves_done: done && enc.pending.is_empty(),
            cleared: done && enc.pending.is_empty() && live == 0,
        })
    }

    pub fn encounter_index(&self) -> Option<usize> {
        self.encounter.as_ref().map(|e| e.def)
    }

    pub fn pressure_index(&self) -> Option<usize> {
        self.pressure
    }

    pub(crate) fn run_spawner(&mut self) {
        let Some(mut enc) = self.encounter.take() else {
            return;
        };
        let pack = std::sync::Arc::clone(&self.pack);
        let def = &pack.encounters()[enc.def];
        let map = &pack.maps()[def.map];
        let tick = self.tick;
        let max_pending = def.live_cap as usize * 2;
        let mut alive = vec![0u32; def.groups.len()];
        let mut live = 0u32;
        for (_, e) in self.entities.iter() {
            if let Some(g) = e.group {
                alive[g as usize] += 1;
                live += 1;
            }
        }
        let mut queued = vec![0u32; def.groups.len()];
        for p in &enc.pending {
            queued[p.group as usize] += 1;
        }

        // Expand due waves into pending requests.
        let mut added = false;
        for (gi, g) in def.groups.iter().enumerate() {
            let st = &mut enc.groups[gi];
            while st.waves_left > 0 && st.next_at <= tick {
                let wave_tick = st.next_at;
                if st.waves_left != u32::MAX {
                    st.waves_left -= 1;
                }
                if g.every == 0 {
                    st.waves_left = 0;
                } else {
                    st.next_at += g.every as u64;
                }
                if g.max_alive > 0 && alive[gi] + queued[gi] >= g.max_alive {
                    continue; // skip this wave: the group is at its limit
                }
                let center = Vec2::new(map.width / 2.0, map.height / 2.0);
                let n_points = g.points.len() as u32;
                for k in 0..g.count {
                    let (delay, base) = match g.pattern {
                        Pattern::Front => {
                            // Points share the count; each point gets an even spread.
                            let pi = k % n_points;
                            let per = g.count.div_ceil(n_points);
                            let j = k / n_points;
                            let p = map.spawn_points[g.points[pi as usize]].pos;
                            let fwd = (center - p).normalize_or(Vec2::new(1.0, 0.0));
                            let side = Vec2::new(-fwd.y, fwd.x);
                            let u = if per > 1 {
                                j as f32 / (per - 1) as f32 - 0.5
                            } else {
                                0.0
                            };
                            (0, p + side * (u * g.width))
                        }
                        Pattern::Lanes => {
                            let pi = k % n_points;
                            let p = map.spawn_points[g.points[pi as usize]].pos;
                            (pi as u64 * g.stagger as u64, p)
                        }
                    };
                    let a = self.rng.range(0.0, std::f32::consts::TAU);
                    let r = g.jitter * self.rng.next_f32().sqrt();
                    let pos = base + Vec2::from_angle(a) * r;
                    if enc.pending.len() >= max_pending {
                        enc.dropped += 1;
                        continue;
                    }
                    enc.pending.push(Pending {
                        due: wave_tick + delay,
                        seq: enc.seq,
                        group: gi as u16,
                        pos,
                    });
                    enc.seq += 1;
                    queued[gi] += 1;
                    added = true;
                }
            }
        }
        if added {
            enc.pending.sort_by_key(|p| (p.due, p.seq));
        }

        // Spawn due requests within the live cap and the per-tick budget.
        let mut budget = def.max_spawns_per_tick;
        let colliders = self.active_colliders();
        let mut taken = 0;
        while taken < enc.pending.len() && budget > 0 && live < def.live_cap {
            let p = enc.pending[taken];
            if p.due > tick {
                break;
            }
            taken += 1;
            budget -= 1; // rejected requests also consume budget: work stays bounded
            let g = &def.groups[p.group as usize];
            let r = pack
                .archetype_def(g.archetype)
                .map_or(1.0, |a| a.base_stats[crate::stats::StatId::Radius as usize]);
            let pos = place_clear(p.pos, r, &colliders, self.cfg.width, self.cfg.height);
            // Validate the corrected position; a still-blocked spot (e.g. a gap narrower
            // than the actor) is rejected deterministically, never spawned inside a wall.
            if colliders.iter().any(|c| c.overlaps(pos, r - 0.5))
                || self.map().is_some_and(|m| !m.playable(pos))
            {
                enc.rejected += 1;
                continue;
            }
            let id = self.spawn_actor(g.archetype, pos);
            if let Some(e) = self.entities.get_mut(id) {
                e.group = Some(p.group);
            }
            enc.spawned += 1;
            live += 1;
        }
        enc.pending.drain(..taken);
        self.encounter = Some(enc);
    }

    /// Live encounter actors of `team` (benchmarks and pressure metrics).
    pub fn live_on_team(&self, team: TeamId) -> usize {
        self.entities.iter().filter(|(_, e)| e.team == team).count()
    }
}

/// Spawn position for radius `r` near `pos`: inside the arena and pushed out of static
/// colliders (three passes). The caller validates the result.
fn place_clear(mut pos: Vec2, r: f32, colliders: &[crate::map::Collider], w: f32, h: f32) -> Vec2 {
    for _ in 0..3 {
        for c in colliders {
            if let Some(d) = c.push_out(pos, r) {
                pos += d;
            }
        }
        pos.x = pos.x.clamp(r, (w - r).max(r));
        pos.y = pos.y.clamp(r, (h - r).max(r));
    }
    pos
}
