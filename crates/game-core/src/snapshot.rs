//! Snapshot/event contract v9: flat, batched buffers for presentation consumers.
//! Layout is documented in docs/contracts/snapshot-v9.md; bump CONTRACT_VERSION on change.
//! All per-entity buffers list live entities in the same stable slot order.
//! Renderer-independent: renderer-specific layouts (e.g. Godot MultiMesh) live in the bridge.

use crate::entity::EntityId;
use crate::world::{Event, World};

pub const CONTRACT_VERSION: u32 = 9;
/// Element orb record (M6, all values f32): [serial, element, x, y, remaining]
/// Serials are u32, unique within a world: exact here below 2^24, and in event ints below
/// 2^31 (one is used per special-enemy defeat, so neither bound is reachable in play).
pub const OFFER_STRIDE: usize = 5;
/// Phenomena (fields) record, unchanged since v7 (all values f32; ids are exact below 2^24):
/// [index, generation, def, team(-1 none), x, y, prev_x, prev_y, extent, remaining,
///  age, drawing(0/1), angle, width]
/// extent = circle radius or line half-length; width = line width (0 for circles).
pub const FIELD_STRIDE: usize = 14;
/// [index, generation, archetype, team, health, max_health,
///  action(-1), phase(0 none, 1 windup, 2 active, 3 recovery), action_tick, element(-1), meter,
///  hitstop(ticks remaining)]
pub const INT_STRIDE: usize = 12;
/// [x, y, prev_x, prev_y, vx, vy, facing, radius, aim_x, aim_y, reach]
/// (aim = 0,0 when idle; reach = point-mode target distance along aim, else 0)
pub const FLOAT_STRIDE: usize = 11;
/// [type, a.index, a.generation, b.index, b.generation, c.index, c.generation, value]
/// Absent ids are encoded as (-1, -1).
pub const EVENT_STRIDE: usize = 8;

pub const EV_SPAWNED: i32 = 0;
pub const EV_DESPAWNED: i32 = 1;
pub const EV_DAMAGED: i32 = 2;
pub const EV_DIED: i32 = 3;
/// a = actor, b = (slot, element or -1), value = action
pub const EV_ACTION_STARTED: i32 = 4;
/// a = actor, b = (interrupted 0/1, -1), value = action
pub const EV_ACTION_ENDED: i32 = 5;
/// a = field (index, generation), value = phenomenon def
pub const EV_FIELD_SPAWNED: i32 = 6;
/// a = field, b = (consumed 0/1, -1), value = phenomenon def
pub const EV_FIELD_ENDED: i32 = 7;
/// a = actor, b = (on 0/1, -1), value = status
pub const EV_STATUS: i32 = 8;
/// a = field a, b = field b, c = (x, y) rounded world position, value = rule
pub const EV_REACTION: i32 = 9;
/// a = actor, b = source field (absent = standalone), c = (x, y), value = verb
pub const EV_MANIPULATE: i32 = 10;
/// b = (orb serial, -1), c = (x, y) rounded, value = element
pub const EV_OFFER_DROPPED: i32 = 11;
/// a = taking actor (else absent), b = (orb serial, reason: 0 expired, 1 taken,
/// 2 evicted), c = (replaced element or -1, -1), value = element
pub const EV_OFFER_ENDED: i32 = 12;

pub fn write_entities(world: &World, ints: &mut Vec<i32>, floats: &mut Vec<f32>) {
    ints.clear();
    floats.clear();
    let pack = world.pack();
    for (id, e) in world.entities().iter() {
        let st = e.actions.as_ref();
        let cur = st.and_then(|a| a.current.as_ref());
        let phase = cur
            .and_then(|c| pack.action_def(c.action).and_then(|d| d.phase_at(c.t)))
            .map_or(0, |p| p as i32);
        ints.extend_from_slice(&[
            id.index as i32,
            id.generation as i32,
            e.archetype.0 as i32,
            e.team.0 as i32,
            e.health,
            e.max_health(),
            cur.map_or(-1, |c| c.action.0 as i32),
            phase,
            cur.map_or(0, |c| c.t as i32),
            cur.and_then(|c| c.element).map_or(-1, |el| el.0 as i32),
            st.map_or(0, |a| a.meter.round() as i32),
            e.hitstop as i32,
        ]);
        let aim = cur.map_or(crate::vec2::Vec2::ZERO, |c| c.aim);
        floats.extend_from_slice(&[
            e.pos.x,
            e.pos.y,
            e.prev_pos.x,
            e.prev_pos.y,
            e.vel.x,
            e.vel.y,
            e.facing,
            e.radius(),
            aim.x,
            aim.y,
            cur.map_or(0.0, |c| c.reach),
        ]);
    }
}

/// Live phenomena in stable slot order.
pub fn write_fields(world: &World, out: &mut Vec<f32>) {
    out.clear();
    let pack = world.pack();
    for (id, f) in world.fields().iter() {
        let (extent, width) = match pack.phenomenon_def(f.def).map(|d| d.shape) {
            Some(crate::phenomena::Shape::Circle { radius }) => (radius, 0.0),
            Some(crate::phenomena::Shape::Line { length, width }) => (length * 0.5, width),
            None => (0.0, 0.0),
        };
        out.extend_from_slice(&[
            id.index as f32,
            id.generation as f32,
            f.def.0 as f32,
            f.owner_team.map_or(-1.0, |t| t.0 as f32),
            f.pos.x,
            f.pos.y,
            f.prev_pos.x,
            f.prev_pos.y,
            extent,
            f.remaining as f32,
            f.age as f32,
            f.draw.is_some() as u8 as f32,
            f.angle,
            width,
        ]);
    }
}

/// Live element orbs in serial order.
pub fn write_offers(world: &World, out: &mut Vec<f32>) {
    out.clear();
    for o in world.offers() {
        out.extend_from_slice(&[
            o.serial as f32,
            o.element.0 as f32,
            o.pos.x,
            o.pos.y,
            o.remaining as f32,
        ]);
    }
}

fn id_pair(id: EntityId) -> [i32; 2] {
    if id == EntityId::NONE {
        [-1, -1]
    } else {
        [id.index as i32, id.generation as i32]
    }
}

pub fn encode_events(events: &[Event], out: &mut Vec<i32>) {
    out.clear();
    let none = EntityId::NONE;
    for ev in events {
        // Action events carry two plain ints in the `b` pair instead of an id.
        let raw_b = match *ev {
            Event::ActionStarted { slot, element, .. } => {
                Some([slot.0 as i32, element.map_or(-1, |e| e.0 as i32)])
            }
            Event::ActionEnded { interrupted, .. } => Some([interrupted as i32, -1]),
            Event::FieldEnded {
                consumed, reason, ..
            } => Some([consumed as i32, reason as i32]),
            Event::StatusChanged { on, .. } => Some([on as i32, -1]),
            Event::OfferDropped { serial, .. } => Some([serial as i32, -1]),
            Event::OfferEnded { serial, reason, .. } => Some([serial as i32, reason as i32]),
            _ => None,
        };
        let (t, a, b, c, value) = match *ev {
            Event::Spawned { id, archetype } => (EV_SPAWNED, id, none, none, archetype.0 as i32),
            Event::Despawned { id, archetype } => {
                (EV_DESPAWNED, id, none, none, archetype.0 as i32)
            }
            Event::Damaged {
                target,
                owner,
                credited,
                amount,
            } => (EV_DAMAGED, target, owner, credited, amount),
            Event::Died { id, credited } => (EV_DIED, id, credited, none, 0),
            Event::ActionStarted { actor, action, .. } => {
                (EV_ACTION_STARTED, actor, none, none, action.0 as i32)
            }
            Event::ActionEnded { actor, action, .. } => {
                (EV_ACTION_ENDED, actor, none, none, action.0 as i32)
            }
            // Field ids share the (index, generation) id encoding.
            Event::FieldSpawned {
                field, def, parent, ..
            } => (
                EV_FIELD_SPAWNED,
                EntityId {
                    index: field.index,
                    generation: field.generation,
                },
                parent.map_or(none, |f| EntityId {
                    index: f.index,
                    generation: f.generation,
                }),
                none,
                def.0 as i32,
            ),
            Event::FieldEnded { field, def, .. } => (
                EV_FIELD_ENDED,
                EntityId {
                    index: field.index,
                    generation: field.generation,
                },
                none,
                none,
                def.0 as i32,
            ),
            Event::OfferDropped { element, .. } => {
                (EV_OFFER_DROPPED, none, none, none, element.0 as i32)
            }
            Event::OfferEnded { actor, element, .. } => {
                (EV_OFFER_ENDED, actor, none, none, element.0 as i32)
            }
            Event::StatusChanged { actor, status, .. } => {
                (EV_STATUS, actor, none, none, status.0 as i32)
            }
            Event::Manipulate {
                actor,
                verb,
                source,
                ..
            } => (
                EV_MANIPULATE,
                actor,
                source.map_or(none, |f| EntityId {
                    index: f.index,
                    generation: f.generation,
                }),
                none,
                verb as i32,
            ),
            Event::Reaction { rule, a, b, .. } => (
                EV_REACTION,
                EntityId {
                    index: a.index,
                    generation: a.generation,
                },
                EntityId {
                    index: b.index,
                    generation: b.generation,
                },
                none,
                rule as i32,
            ),
        };
        // Reaction events carry their position in the `c` pair.
        let raw_c = match *ev {
            Event::Reaction { pos, .. }
            | Event::Manipulate { pos, .. }
            | Event::OfferDropped { pos, .. } => Some([pos.x.round() as i32, pos.y.round() as i32]),
            Event::OfferEnded { replaced, .. } => Some([replaced.map_or(-1, |e| e.0 as i32), -1]),
            // v9: action-instance serials, field provenance and end positions.
            Event::ActionStarted { serial, .. } | Event::ActionEnded { serial, .. } => {
                Some([serial as i32, -1])
            }
            Event::FieldSpawned { action, .. } => Some([action.map_or(-1, |a| a as i32), -1]),
            Event::FieldEnded { pos, .. } => Some([pos.x.round() as i32, pos.y.round() as i32]),
            _ => None,
        };
        out.push(t);
        out.extend_from_slice(&id_pair(a));
        out.extend_from_slice(&raw_b.unwrap_or(id_pair(b)));
        out.extend_from_slice(&raw_c.unwrap_or(id_pair(c)));
        out.push(value);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::testing::{archetype, test_world};
    use crate::vec2::Vec2;
    use crate::world::Hit;

    #[test]
    fn entity_buffers_align() {
        let mut w = test_world();
        let b = archetype(&w, "bouncer");
        for _ in 0..3 {
            w.spawn_random(b);
        }
        let p = w.spawn_actor(archetype(&w, "player"), Vec2::new(10.0, 20.0));
        w.step();
        let (mut ints, mut floats) = (Vec::new(), Vec::new());
        write_entities(&w, &mut ints, &mut floats);
        let n = w.entities().len();
        assert_eq!(ints.len(), n * INT_STRIDE);
        assert_eq!(floats.len(), n * FLOAT_STRIDE);
        let o = 3; // player is the 4th live entity
        let e = w.entity(p).unwrap();
        assert_eq!(
            &ints[o * INT_STRIDE..(o + 1) * INT_STRIDE],
            &[
                p.index as i32,
                p.generation as i32,
                0,
                0,
                100,
                100,
                -1,
                0,
                0,
                -1,
                0,
                0
            ]
        );
        assert_eq!(floats[o * FLOAT_STRIDE + 7], e.radius());
    }

    #[test]
    fn events_encode_ids_and_absent_ids() {
        let mut w = test_world();
        let p = w.spawn_actor(archetype(&w, "player"), Vec2::new(100.0, 100.0));
        let d = w.spawn_actor(archetype(&w, "dummy"), Vec2::new(300.0, 100.0));
        let mut ev = Vec::new();
        w.drain_events(&mut ev);
        w.deal_damage(Hit {
            target: d,
            amount: 50,
            owner: EntityId::NONE,
            owner_team: None,
            credited: p,
            meter: true,
        });
        w.drain_events(&mut ev);
        let mut out = Vec::new();
        encode_events(&ev, &mut out);
        assert_eq!(out.len(), 3 * EVENT_STRIDE);
        let (di, dg) = (d.index as i32, d.generation as i32);
        let (pi, pg) = (p.index as i32, p.generation as i32);
        assert_eq!(&out[0..8], &[EV_DAMAGED, di, dg, -1, -1, pi, pg, 50]);
        assert_eq!(&out[8..16], &[EV_DIED, di, dg, pi, pg, -1, -1, 0]);
        assert_eq!(out[16], EV_DESPAWNED);
    }

    #[test]
    fn v9_provenance_encodes_in_the_spare_pairs() {
        use crate::field::{FieldEnd, FieldId};
        let (f, g) = (
            FieldId {
                index: 3,
                generation: 2,
            },
            FieldId {
                index: 5,
                generation: 1,
            },
        );
        let a = EntityId {
            index: 1,
            generation: 0,
        };
        let def = crate::phenomena::PhenomenonId(7);
        let act = crate::action::ActionId(4);
        let ev = [
            Event::ActionStarted {
                actor: a,
                action: act,
                slot: crate::action::SlotId(2),
                element: None,
                serial: 41,
            },
            Event::ActionEnded {
                actor: a,
                action: act,
                interrupted: true,
                serial: 41,
            },
            Event::FieldSpawned {
                field: g,
                def,
                action: Some(41),
                parent: Some(f),
            },
            Event::FieldSpawned {
                field: g,
                def,
                action: None,
                parent: None,
            },
            Event::FieldEnded {
                field: f,
                def,
                consumed: false,
                reason: FieldEnd::Blocked,
                pos: Vec2::new(120.4, 79.6),
            },
        ];
        let mut out = Vec::new();
        encode_events(&ev, &mut out);
        let r = |i: usize| &out[i * EVENT_STRIDE..(i + 1) * EVENT_STRIDE];
        assert_eq!(r(0), &[EV_ACTION_STARTED, 1, 0, 2, -1, 41, -1, 4]);
        assert_eq!(r(1), &[EV_ACTION_ENDED, 1, 0, 1, -1, 41, -1, 4]);
        assert_eq!(r(2), &[EV_FIELD_SPAWNED, 5, 1, 3, 2, 41, -1, 7]);
        assert_eq!(r(3), &[EV_FIELD_SPAWNED, 5, 1, -1, -1, -1, -1, 7]);
        assert_eq!(r(4), &[EV_FIELD_ENDED, 3, 2, 0, 2, 120, 80, 7]);
    }

    #[test]
    fn offer_buffer_and_events_encode() {
        let mut w = test_world();
        let p = w.spawn_actor(archetype(&w, "player"), Vec2::new(100.0, 100.0));
        let [fire, water, earth] = ["fire", "water", "earth"].map(|n| w.pack().element(n).unwrap());
        w.set_loadout(p, &[water, fire]);
        let c = w.spawn_actor(archetype(&w, "carrier_earth"), Vec2::new(140.4, 99.6));
        let (mut events, mut ints, mut offers) = (Vec::new(), Vec::new(), Vec::new());
        w.drain_events(&mut events);
        let team = w.entity(p).map(|e| e.team);
        w.deal_damage(Hit {
            target: c,
            amount: 1000,
            owner: p,
            owner_team: team,
            credited: p,
            meter: false,
        });
        write_offers(&w, &mut offers);
        assert_eq!(offers.len(), OFFER_STRIDE);
        assert_eq!(offers, [0.0, earth.0 as f32, 140.4, 99.6, 1800.0]);
        w.drain_events(&mut events);
        encode_events(&events, &mut ints);
        let e = earth.0 as i32;
        assert_eq!(
            &ints[ints.len() - EVENT_STRIDE..],
            &[EV_OFFER_DROPPED, -1, -1, 0, -1, 140, 100, e]
        );
        w.submit(crate::command::Command {
            tick: w.tick(),
            actor: p,
            kind: crate::command::CommandKind::AcceptOffer {
                serial: 0,
                replace: 1,
            },
        });
        w.step();
        w.drain_events(&mut events);
        encode_events(&events, &mut ints);
        let row = ints
            .chunks(EVENT_STRIDE)
            .find(|r| r[0] == EV_OFFER_ENDED)
            .unwrap();
        let (i, g) = (p.index as i32, p.generation as i32);
        assert_eq!(row, &[EV_OFFER_ENDED, i, g, 0, 1, fire.0 as i32, -1, e]);
        write_offers(&w, &mut offers);
        assert!(offers.is_empty());
        assert_eq!(CONTRACT_VERSION, 9);
    }
}
