//! Stub loadout (M3a): carried opaque elements + active index, attachable to any actor.
//! Pickups, drops, swap rules and timing arrive in M6.

use crate::pack::ElementId;

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Loadout {
    elements: Vec<ElementId>,
    capacity: u8,
    active: usize,
}

impl Loadout {
    pub fn new(capacity: u8) -> Self {
        Self {
            elements: Vec::new(),
            capacity,
            active: 0,
        }
    }

    /// Adds an element; refused (false) when full.
    pub fn grant(&mut self, e: ElementId) -> bool {
        if self.elements.len() >= self.capacity as usize {
            return false;
        }
        self.elements.push(e);
        true
    }

    /// The element actions bind at wind-up start (M3b).
    pub fn active(&self) -> Option<ElementId> {
        self.elements.get(self.active).copied()
    }

    /// Change the active element. M3b uses it only to test element binding; swap rules,
    /// timing and the Swap commands arrive in M6.
    pub fn select(&mut self, index: usize) -> bool {
        let ok = index < self.elements.len();
        if ok {
            self.active = index;
        }
        ok
    }

    pub fn active_index(&self) -> usize {
        self.active
    }
    pub fn elements(&self) -> &[ElementId] {
        &self.elements
    }
    pub fn capacity(&self) -> u8 {
        self.capacity
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn grant_respects_capacity() {
        let mut l = Loadout::new(2);
        assert_eq!(l.active(), None);
        assert!(l.grant(ElementId(3)));
        assert!(l.grant(ElementId(1)));
        assert!(!l.grant(ElementId(0)));
        assert_eq!(l.elements(), &[ElementId(3), ElementId(1)]);
        assert_eq!(l.active(), Some(ElementId(3)));
    }
}
