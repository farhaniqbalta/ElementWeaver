//! Generational entity store. Ids stay valid-or-detectably-stale across reuse.

use crate::action::ActionState;
use crate::loadout::Loadout;
use crate::pack::{Archetype, ArchetypeId, TeamId};
use crate::stats::{StatId, Stats};
use crate::vec2::Vec2;
use serde::Deserialize;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct EntityId {
    pub index: u32,
    pub generation: u32,
}

impl EntityId {
    /// "No entity" (e.g. environment-owned hits, system commands).
    pub const NONE: EntityId = EntityId {
        index: u32::MAX,
        generation: u32::MAX,
    };
}

/// How an actor moves: a core behaviour primitive chosen per archetype in pack data.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
#[repr(u8)]
pub enum Motion {
    /// Accelerates toward its commanded move intent (player, companions, AI actors).
    Steered = 0,
    /// Constant velocity, reflects off arena bounds (bench/test filler).
    Ballistic = 1,
    /// Never moves; immovable in collisions (dummies, obstacles-as-actors).
    Static = 2,
}

#[derive(Clone, Debug)]
pub struct Entity {
    pub archetype: ArchetypeId,
    pub team: TeamId,
    pub motion: Motion,
    pub pos: Vec2,
    /// Position at the start of the last tick, for render interpolation.
    pub prev_pos: Vec2,
    pub vel: Vec2,
    /// Radians; follows velocity while moving.
    pub facing: f32,
    /// Desired move direction, length <= 1 (set by Move commands).
    pub move_intent: Vec2,
    pub health: i32,
    pub stats: Stats,
    pub loadout: Option<Loadout>,
    /// Present when the archetype has at least one action slot.
    pub actions: Option<ActionState>,
    /// Remaining hitstop ticks: no movement and no action progress while > 0.
    pub hitstop: u32,
    /// M6.5d: the tick a field's hold lets it go (it attacks nothing before it; plain hitstop
    /// keeps an active hitbox live, as melee impacts need).
    pub held_until: u64,
    /// AI controller state (archetypes with an `ai` block).
    pub brain: Option<Brain>,
    /// Encounter spawn group that created this actor (live cap and per-group limits).
    pub group: Option<u16>,
    /// Active statuses (M5), in application order.
    pub statuses: Vec<crate::field::ActiveStatus>,
}

/// Per-actor AI state. Authoritative (hashed): it decides future commands.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Brain {
    pub target: Option<EntityId>,
    /// Tick at which the target is next re-read from the flow field.
    pub retarget_at: u64,
    /// Target the current attack was admitted against. It holds the admission
    /// reservation for the attack's whole commitment (windup + active), even if `target`
    /// changes meanwhile; cleared once the attack is no longer committed.
    pub attack_target: Option<EntityId>,
}

impl Entity {
    pub fn from_archetype(id: ArchetypeId, def: &Archetype, pos: Vec2) -> Self {
        let stats = Stats::new(def.base_stats);
        Self {
            archetype: id,
            team: def.team,
            motion: def.motion,
            pos,
            prev_pos: pos,
            vel: Vec2::ZERO,
            facing: 0.0,
            move_intent: Vec2::ZERO,
            health: stats.get(StatId::MaxHealth).round() as i32,
            stats,
            loadout: (def.loadout_capacity > 0).then(|| {
                let mut l = Loadout::new(def.loadout_capacity);
                for &e in &def.elements {
                    l.grant(e);
                }
                l
            }),
            actions: def.slots.iter().any(Option::is_some).then(|| ActionState {
                simple_attack: true,
                slots: def.slots.clone(),
                ..Default::default()
            }),
            hitstop: 0,
            held_until: 0,
            brain: def.ai.as_ref().map(|_| Brain::default()),
            group: None,
            statuses: Vec::new(),
        }
    }

    pub fn radius(&self) -> f32 {
        self.stats.get(StatId::Radius)
    }

    pub fn max_health(&self) -> i32 {
        self.stats.get(StatId::MaxHealth).round() as i32
    }

    /// Render position interpolated from the previous to the current tick, alpha in [0, 1].
    pub fn render_pos(&self, alpha: f32) -> Vec2 {
        self.prev_pos.lerp(self.pos, alpha)
    }
}

struct Slot {
    generation: u32,
    entity: Option<Entity>,
}

#[derive(Default)]
pub struct Entities {
    slots: Vec<Slot>,
    free: Vec<u32>,
    live: usize,
}

impl Entities {
    pub fn insert(&mut self, e: Entity) -> EntityId {
        self.live += 1;
        if let Some(index) = self.free.pop() {
            let slot = &mut self.slots[index as usize];
            slot.entity = Some(e);
            EntityId {
                index,
                generation: slot.generation,
            }
        } else {
            self.slots.push(Slot {
                generation: 0,
                entity: Some(e),
            });
            EntityId {
                index: self.slots.len() as u32 - 1,
                generation: 0,
            }
        }
    }

    pub fn remove(&mut self, id: EntityId) -> Option<Entity> {
        let slot = self.slots.get_mut(id.index as usize)?;
        if slot.generation != id.generation {
            return None;
        }
        let e = slot.entity.take()?;
        slot.generation = slot.generation.wrapping_add(1);
        self.free.push(id.index);
        self.live -= 1;
        Some(e)
    }

    pub fn get(&self, id: EntityId) -> Option<&Entity> {
        let slot = self.slots.get(id.index as usize)?;
        (slot.generation == id.generation)
            .then_some(slot.entity.as_ref())
            .flatten()
    }

    pub fn get_mut(&mut self, id: EntityId) -> Option<&mut Entity> {
        let slot = self.slots.get_mut(id.index as usize)?;
        if slot.generation != id.generation {
            return None;
        }
        slot.entity.as_mut()
    }

    pub fn len(&self) -> usize {
        self.live
    }

    pub fn is_empty(&self) -> bool {
        self.live == 0
    }

    /// Number of slots (live + free); slot indices are < this.
    pub fn capacity(&self) -> usize {
        self.slots.len()
    }

    /// Every slot's (generation, occupied) in slot order, including vacant slots.
    /// Vacant generations decide the ids future spawns receive, so they are hashed state.
    pub fn slot_states(&self) -> impl Iterator<Item = (u32, bool)> + '_ {
        self.slots
            .iter()
            .map(|s| (s.generation, s.entity.is_some()))
    }

    /// Free-list in pop order (last element is reused next). Decides future slot reuse.
    pub fn free_list(&self) -> &[u32] {
        &self.free
    }

    /// Live entities in stable slot order.
    pub fn iter(&self) -> impl Iterator<Item = (EntityId, &Entity)> {
        self.slots.iter().enumerate().filter_map(|(i, s)| {
            s.entity.as_ref().map(|e| {
                (
                    EntityId {
                        index: i as u32,
                        generation: s.generation,
                    },
                    e,
                )
            })
        })
    }

    pub fn iter_mut(&mut self) -> impl Iterator<Item = &mut Entity> {
        self.slots.iter_mut().filter_map(|s| s.entity.as_mut())
    }

    /// Direct slot access for hot loops that already hold a valid index.
    pub fn by_index(&self, index: u32) -> Option<&Entity> {
        self.slots.get(index as usize)?.entity.as_ref()
    }

    /// Current id of a live slot.
    pub fn id_at(&self, index: u32) -> Option<EntityId> {
        let slot = self.slots.get(index as usize)?;
        slot.entity.as_ref().map(|_| EntityId {
            index,
            generation: slot.generation,
        })
    }

    pub fn by_index_mut(&mut self, index: u32) -> Option<&mut Entity> {
        self.slots.get_mut(index as usize)?.entity.as_mut()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stale_ids_are_rejected_after_reuse() {
        let mut es = Entities::default();
        let a = es.insert(crate::testing::entity_at(Vec2::ZERO));
        assert!(es.remove(a).is_some());
        let b = es.insert(crate::testing::entity_at(Vec2::ZERO));
        assert_eq!(a.index, b.index);
        assert_ne!(a.generation, b.generation);
        assert!(es.get(a).is_none());
        assert!(es.remove(a).is_none());
        assert!(es.get(b).is_some());
        assert_eq!(es.len(), 1);
    }

    #[test]
    fn iter_skips_dead_in_slot_order() {
        let mut es = Entities::default();
        let ids: Vec<_> = (0..4)
            .map(|_| es.insert(crate::testing::entity_at(Vec2::ZERO)))
            .collect();
        es.remove(ids[1]);
        let seen: Vec<u32> = es.iter().map(|(id, _)| id.index).collect();
        assert_eq!(seen, vec![0, 2, 3]);
    }
}
