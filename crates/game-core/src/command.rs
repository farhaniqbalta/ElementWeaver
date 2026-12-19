//! Authoritative command ordering: commands apply at their target tick, in (tick, submit order).
//! Player touch input and AI controllers produce the same commands; `actor` says who acts.

use crate::action::SlotId;
use crate::entity::EntityId;
use crate::pack::{ArchetypeId, ElementId};
use crate::stats::{ModOp, Modifier};

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum CommandKind {
    /// Move intent for `actor`; clamped to unit length. Persists until replaced.
    Move { x: f32, y: f32 },
    /// Debug/system: spawn an archetype (actor ignored; use EntityId::NONE).
    Spawn {
        archetype: ArchetypeId,
        x: f32,
        y: f32,
    },
    /// Debug: `actor` deals `amount` damage to `target` (team filter applies).
    Damage { target: EntityId, amount: i32 },
    /// Debug/upgrade: add a stat modifier to `actor`.
    AddModifier { modifier: Modifier },
    /// Debug/upgrade: remove `actor`'s modifiers from `source`.
    RemoveModifiers { source: u32 },
    /// Debug: grant a stub element to `actor`'s loadout (refused when full).
    GrantElement { element: ElementId },
    /// Press an action slot. `aim` (x, y) zero = auto-aim; otherwise manual direction.
    SlotPress {
        slot: SlotId,
        aim_x: f32,
        aim_y: f32,
    },
    /// Release an action slot (ends hold upgrades).
    SlotRelease { slot: SlotId },
    /// Manual aim update while a slot is held (drag): re-aims that slot's action if it is
    /// still in windup, and a pending buffered press for it.
    SlotAim {
        slot: SlotId,
        aim_x: f32,
        aim_y: f32,
    },
    /// Swap to loadout index `index`.
    SelectElement { index: u8 },
    /// Swap to the next carried element. The core computes it, so two taps are two swaps.
    CycleElement,
    /// Take orb `serial`, giving up the element at loadout index `replace`.
    AcceptOffer { serial: u32, replace: u8 },
    /// Turn the archetype's `simple` rule on or off for `actor` (M6.4e). A change drops held
    /// slots, the buffered press and the combo.
    SetSimpleAttack { on: bool },
    /// Bind `action` to `actor`'s spell slot `slot` (control, manipulate or ultimate; M6.5a).
    /// Other slots and unknown actions are ignored. Cooldowns, the running action and the
    /// loadout are untouched.
    EquipSpell {
        slot: SlotId,
        action: crate::action::ActionId,
    },
    /// Release all held slots, drop the input buffer and zero the move intent
    /// (app pause/resume, focus loss).
    ClearInput,
    /// System: enable or disable a map collider (index into the map's colliders).
    /// Navigation rebuilds from the new walkability. Unknown indexes are ignored.
    SetObstacle { index: u16, enabled: bool },
}

impl CommandKind {
    /// Feed every field into a hasher, for the world state hash.
    pub fn hash_into(&self, mix: &mut impl FnMut(u64)) {
        let id = |mix: &mut dyn FnMut(u64), e: EntityId| {
            mix(((e.index as u64) << 32) | e.generation as u64)
        };
        match *self {
            CommandKind::Move { x, y } => {
                mix(0);
                mix(x.to_bits() as u64);
                mix(y.to_bits() as u64);
            }
            CommandKind::Spawn { archetype, x, y } => {
                mix(1);
                mix(archetype.0 as u64);
                mix(x.to_bits() as u64);
                mix(y.to_bits() as u64);
            }
            CommandKind::Damage { target, amount } => {
                mix(2);
                id(mix, target);
                mix(amount as u32 as u64);
            }
            CommandKind::AddModifier { modifier: m } => {
                mix(3);
                mix(m.stat as u64);
                mix(matches!(m.op, ModOp::Mul) as u64);
                mix(m.value.to_bits() as u64);
                mix(m.source as u64);
            }
            CommandKind::RemoveModifiers { source } => {
                mix(4);
                mix(source as u64);
            }
            CommandKind::GrantElement { element } => {
                mix(5);
                mix(element.0 as u64);
            }
            CommandKind::SlotPress { slot, aim_x, aim_y } => {
                mix(6);
                mix(slot.0 as u64);
                mix(aim_x.to_bits() as u64);
                mix(aim_y.to_bits() as u64);
            }
            CommandKind::SlotRelease { slot } => {
                mix(7);
                mix(slot.0 as u64);
            }
            CommandKind::ClearInput => mix(8),
            CommandKind::SlotAim { slot, aim_x, aim_y } => {
                mix(9);
                mix(slot.0 as u64);
                mix(aim_x.to_bits() as u64);
                mix(aim_y.to_bits() as u64);
            }
            CommandKind::SelectElement { index } => {
                mix(10);
                mix(index as u64);
            }
            CommandKind::SetObstacle { index, enabled } => {
                mix(11);
                mix(index as u64);
                mix(enabled as u64);
            }
            CommandKind::CycleElement => mix(12),
            CommandKind::AcceptOffer { serial, replace } => {
                mix(13);
                mix(serial as u64);
                mix(replace as u64);
            }
            CommandKind::SetSimpleAttack { on } => {
                mix(14);
                mix(on as u64);
            }
            CommandKind::EquipSpell { slot, action } => {
                mix(15);
                mix(slot.0 as u64);
                mix(action.0 as u64);
            }
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Command {
    /// Tick at whose start the command applies. Late commands apply on the next tick.
    pub tick: u64,
    pub actor: EntityId,
    pub kind: CommandKind,
}

#[derive(Default)]
pub struct CommandQueue {
    pending: Vec<(u64, Command)>,
    seq: u64,
}

impl CommandQueue {
    pub fn push(&mut self, cmd: Command) {
        self.pending.push((self.seq, cmd));
        self.seq += 1;
    }

    /// Pending commands in application order, for state hashing.
    pub fn pending(&self) -> impl Iterator<Item = &Command> + '_ {
        let mut v: Vec<_> = self.pending.iter().collect();
        v.sort_by_key(|(s, c)| (c.tick, *s));
        v.into_iter().map(|(_, c)| c)
    }

    /// Remove and return all commands due at or before `tick`, in stable order.
    pub fn drain_due(&mut self, tick: u64, out: &mut Vec<Command>) {
        out.clear();
        self.pending.sort_by_key(|(s, c)| (c.tick, *s));
        let n = self.pending.partition_point(|(_, c)| c.tick <= tick);
        out.extend(self.pending.drain(..n).map(|(_, c)| c));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn due_commands_in_tick_then_submit_order() {
        let mut q = CommandQueue::default();
        let mv = |tick, x| Command {
            tick,
            actor: EntityId::NONE,
            kind: CommandKind::Move { x, y: 0.0 },
        };
        q.push(mv(5, 1.0));
        q.push(mv(3, 2.0));
        q.push(mv(3, 3.0));
        q.push(mv(9, 4.0));
        let mut out = Vec::new();
        q.drain_due(5, &mut out);
        assert_eq!(out, vec![mv(3, 2.0), mv(3, 3.0), mv(5, 1.0)]);
        q.drain_due(8, &mut out);
        assert!(out.is_empty());
        q.drain_due(9, &mut out);
        assert_eq!(out, vec![mv(9, 4.0)]);
    }
}
