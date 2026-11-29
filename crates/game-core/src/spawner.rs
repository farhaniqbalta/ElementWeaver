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
}

impl EncounterState {
    pub(crate) fn hash_into(&self, mix: &mut impl FnMut(u64)) {
        mix(self.def as u64);
        mix(self.start);
        mix(self.seq);
        mix(self.spawned);
        mix(self.dropped);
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
    /// Every wave has run and nothing is pending.
    pub waves_done: bool,
    /// Waves done and no spawned actor is alive.
    pub cleared: bool,
}

impl World {
    /// Start (or restart) an encounter and select a pressure profile. The world must have
    /// been built from the encounter's map. Returns false (and changes nothing) otherwise.
    pub fn start_encounter(&mut self, encounter: usize, pressure: Option<usize>) -> bool {
        let pack = std::sync::Arc::clone(&self.pack);
        let Some(def) = pack.encounters().get(encounter) else {
            return false;
        };
        if self.map != Some(def.map) || pressure.is_some_and(|p| p >= pack.pressures().len()) {
            return false;
        }
        self.pressure = pressure;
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
        });
        true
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
        let colliders: Vec<_> = self.active_colliders().copied().collect();
        let mut taken = 0;
        while taken < enc.pending.len() && budget > 0 && live < def.live_cap {
            let p = enc.pending[taken];
            if p.due > tick {
                break;
            }
            taken += 1;
            let g = &def.groups[p.group as usize];
            let id = self.spawn_actor(g.archetype, p.pos);
            let (w, h) = (self.cfg.width, self.cfg.height);
            if let Some(e) = self.entities.get_mut(id) {
                e.group = Some(p.group);
                place_clear(e, &colliders, w, h);
                e.prev_pos = e.pos;
            }
            enc.spawned += 1;
            live += 1;
            budget -= 1;
        }
        enc.pending.drain(..taken);
        self.encounter = Some(enc);
    }

    /// Live encounter actors of `team` (benchmarks and pressure metrics).
    pub fn live_on_team(&self, team: TeamId) -> usize {
        self.entities.iter().filter(|(_, e)| e.team == team).count()
    }
}

/// Move a freshly spawned actor inside the arena and out of static colliders.
fn place_clear(e: &mut crate::entity::Entity, colliders: &[crate::map::Collider], w: f32, h: f32) {
    let r = e.radius();
    for _ in 0..3 {
        for c in colliders {
            if let Some(d) = c.push_out(e.pos, r) {
                e.pos += d;
            }
        }
        e.pos.x = e.pos.x.clamp(r, (w - r).max(r));
        e.pos.y = e.pos.y.clamp(r, (h - r).max(r));
    }
}
