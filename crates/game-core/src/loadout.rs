//! Loadout: carried opaque elements + active index, attachable to any actor. Swapping is
//! instant and free (M6-D02).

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

    /// Make element `index` active; false if there is none. Committed actions and placed
    /// effects keep their own element.
    pub fn select(&mut self, index: usize) -> bool {
        let ok = index < self.elements.len();
        if ok {
            self.active = index;
        }
        ok
    }

    /// Select the next carried element; false when there is nothing to switch to.
    pub fn cycle(&mut self) -> bool {
        let n = self.elements.len();
        n > 1 && self.select((self.active + 1) % n)
    }

    /// Put `e` at `index`, keeping the active index; false for a bad index or an element
    /// already carried.
    pub fn replace(&mut self, index: usize, e: ElementId) -> bool {
        let ok = index < self.elements.len() && !self.elements.contains(&e);
        if ok {
            self.elements[index] = e;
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
