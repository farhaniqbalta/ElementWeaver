//! Authoritative command ordering: commands apply at their target tick, in (tick, submit order).

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum CommandKind {
    /// Player move intent; clamped to unit length when applied. Persists until replaced.
    Move { x: f32, y: f32 },
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Command {
    /// Tick at whose start the command applies. Late commands apply on the next tick.
    pub tick: u64,
    pub kind: CommandKind,
}

#[derive(Default)]
pub struct CommandQueue {
    pending: Vec<(u64, u64, CommandKind)>,
    seq: u64,
}

impl CommandQueue {
    pub fn push(&mut self, cmd: Command) {
        self.pending.push((cmd.tick, self.seq, cmd.kind));
        self.seq += 1;
    }

    /// Pending commands as (tick, kind) in application order, for state hashing.
    pub fn pending(&self) -> impl Iterator<Item = (u64, CommandKind)> + '_ {
        let mut v: Vec<_> = self.pending.iter().collect();
        v.sort_by_key(|&&(t, s, _)| (t, s));
        v.into_iter().map(|&(t, _, k)| (t, k))
    }

    /// Remove and return all commands due at or before `tick`, in stable order.
    pub fn drain_due(&mut self, tick: u64, out: &mut Vec<CommandKind>) {
        out.clear();
        self.pending.sort_by_key(|&(t, s, _)| (t, s));
        let n = self.pending.partition_point(|&(t, _, _)| t <= tick);
        out.extend(self.pending.drain(..n).map(|(_, _, k)| k));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn due_commands_in_tick_then_submit_order() {
        let mut q = CommandQueue::default();
        let mv = |x| CommandKind::Move { x, y: 0.0 };
        q.push(Command {
            tick: 5,
            kind: mv(1.0),
        });
        q.push(Command {
            tick: 3,
            kind: mv(2.0),
        });
        q.push(Command {
            tick: 3,
            kind: mv(3.0),
        });
        q.push(Command {
            tick: 9,
            kind: mv(4.0),
        });
        let mut out = Vec::new();
        q.drain_due(5, &mut out);
        assert_eq!(out, vec![mv(2.0), mv(3.0), mv(1.0)]);
        q.drain_due(8, &mut out);
        assert!(out.is_empty());
        q.drain_due(9, &mut out);
        assert_eq!(out, vec![mv(4.0)]);
    }
}
