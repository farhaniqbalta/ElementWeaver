//! Generational entity store. Ids stay valid-or-detectably-stale across reuse.

use crate::vec2::Vec2;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct EntityId {
    pub index: u32,
    pub generation: u32,
}

/// Entity archetype. Gameplay content (elements, abilities) stays data-driven;
/// this only selects the core movement behaviour.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum Kind {
    Player = 0,
    /// Constant-velocity mover that reflects off arena bounds (bench / test filler).
    Bouncer = 1,
}

#[derive(Clone, Debug)]
pub struct Entity {
    pub kind: Kind,
    pub pos: Vec2,
    /// Position at the start of the last tick, for render interpolation.
    pub prev_pos: Vec2,
    pub vel: Vec2,
    /// Radians; follows velocity while moving.
    pub facing: f32,
    pub radius: f32,
    pub max_speed: f32,
    /// Velocity change per second toward the desired velocity (momentum).
    pub accel: f32,
    /// Desired move direction, length <= 1 (set by commands).
    pub move_intent: Vec2,
}

impl Entity {
    pub fn new(kind: Kind, pos: Vec2) -> Self {
        Self {
            kind,
            pos,
            prev_pos: pos,
            vel: Vec2::ZERO,
            facing: 0.0,
            radius: 8.0,
            max_speed: 300.0,
            accel: 3000.0,
            move_intent: Vec2::ZERO,
        }
    }
}

impl Entity {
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
        let a = es.insert(Entity::new(Kind::Bouncer, Vec2::ZERO));
        assert!(es.remove(a).is_some());
        let b = es.insert(Entity::new(Kind::Bouncer, Vec2::ZERO));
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
            .map(|_| es.insert(Entity::new(Kind::Bouncer, Vec2::ZERO)))
            .collect();
        es.remove(ids[1]);
        let seen: Vec<u32> = es.iter().map(|(id, _)| id.index).collect();
        assert_eq!(seen, vec![0, 2, 3]);
    }
}
