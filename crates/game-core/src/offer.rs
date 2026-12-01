//! Element orbs (M6): dropped where a special enemy dies, taken only by an explicit
//! claim. Orbs are not actors or fields: nothing moves, hits or reacts with them.

use crate::entity::EntityId;
use crate::pack::ElementId;
use crate::vec2::Vec2;
use crate::world::{Event, World};

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Offer {
    /// Never reused within a world, so a stale claim can't take a newer orb.
    pub serial: u32,
    pub element: ElementId,
    pub pos: Vec2,
    /// Ticks left; the orb expires when it reaches 0.
    pub remaining: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum OfferEnd {
    Expired = 0,
    Taken = 1,
    Evicted = 2,
}

impl World {
    /// Live orbs in serial order.
    pub fn offers(&self) -> &[Offer] {
        &self.offers
    }

    /// Squared distance to `offer` if `actor` may claim it: alive, carries a loadout
    /// without that element, and stands within `offer_radius`.
    fn claim_distance(&self, actor: EntityId, offer: &Offer) -> Option<f32> {
        let e = self.entities.get(actor)?;
        let carried = e.loadout.as_ref()?.elements();
        let d = (offer.pos - e.pos).length_squared();
        let r = self.pack.rules().offer_radius;
        (d <= r * r && !carried.contains(&offer.element)).then_some(d)
    }

    /// The orb the UI should offer `actor`: nearest claimable, then oldest.
    pub fn eligible_offer(&self, actor: EntityId) -> Option<Offer> {
        self.offers
            .iter()
            .filter_map(|o| self.claim_distance(actor, o).map(|d| (d, *o)))
            .min_by(|a, b| a.0.total_cmp(&b.0).then(a.1.serial.cmp(&b.1.serial)))
            .map(|(_, o)| o)
    }

    pub(crate) fn drop_offer(&mut self, element: ElementId, pos: Vec2) {
        if self.offers.len() >= self.pack.rules().max_offers as usize {
            let old = self.offers.remove(0);
            self.events
                .push(ended(old, OfferEnd::Evicted, EntityId::NONE, None));
        }
        let serial = self.next_offer;
        self.next_offer += 1;
        self.offers.push(Offer {
            serial,
            element,
            pos,
            remaining: self.pack.rules().offer_lifetime_ticks,
        });
        self.events.push(Event::OfferDropped {
            serial,
            element,
            pos,
        });
    }

    /// Replace `actor`'s element `index` with the orb's. A refused claim changes nothing.
    pub(crate) fn take_offer(&mut self, actor: EntityId, serial: u32, index: usize) {
        let Some(i) = self.offers.iter().position(|o| o.serial == serial) else {
            return;
        };
        let offer = self.offers[i];
        if self.claim_distance(actor, &offer).is_none() {
            return;
        }
        let Some(l) = self
            .entities
            .get_mut(actor)
            .and_then(|e| e.loadout.as_mut())
        else {
            return;
        };
        let old = l.elements().get(index).copied();
        if l.replace(index, offer.element) {
            self.offers.remove(i);
            self.events.push(ended(offer, OfferEnd::Taken, actor, old));
        }
    }

    pub(crate) fn age_offers(&mut self) {
        let events = &mut self.events;
        self.offers.retain_mut(|o| {
            o.remaining -= 1;
            if o.remaining == 0 {
                events.push(ended(*o, OfferEnd::Expired, EntityId::NONE, None));
            }
            o.remaining > 0
        });
    }
}

fn ended(o: Offer, reason: OfferEnd, actor: EntityId, replaced: Option<ElementId>) -> Event {
    Event::OfferEnded {
        serial: o.serial,
        element: o.element,
        reason,
        actor,
        replaced,
    }
}
