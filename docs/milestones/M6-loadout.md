# M6 — Loadout, stealing & swapping
Scope:
- **Loadout model (extends the M3a stub):**
  - ordered carried elements, with capacity from pack data, plus an active index;
  - `SwapTo(i)` and `Cycle` commands;
  - inputs never name element ids;
  - any actor can have one.
- Pickups and drops, each rule a data-configurable default:
  - auto-pickup on overlap vs a command;
  - what happens when full (refuse, replace or drop);
  - a manual drop command;
  - pickup lifetime and despawn (bounded);
  - stable order when contention happens in the same tick;
  - pickup-eligibility rule (which teams or actors may pick up).
- Enemies carry one element defined in pack data and drop it on death.
- **Swap timing:**
  - allowed in recovery and cancel windows (pack data);
  - channeled and multi-hit effects keep the element bound at start;
  - swap cooldown and cost come from pack data.
- Committed effects keep their element and owner (`EntityId` + generation) after their owner swaps, dies or despawns.
- No grant or equip API in the bridge: commands only (rule 9).
- Contract v5: loadout, pickups, plus pickup, drop and swap events. A debug view.

Exit:
- Tests:
  - swap continuity mid-combo;
  - effect persistence and attribution after owner swap, death or despawn;
  - same-tick contention;
  - capacity rules;
  - drops from a stub enemy;
  - replay hash.

iPad check:
- Swap touch playtest.
- M4 horde benchmark re-run.

## Design direction (addendum 002)
- **[A]** Frictionless stealing and switching **during combat pressure**. No inventory screens mid-encounter.
- **[P]** Steal on overlap (auto-pickup) by default. Switching via the M3b chip prototype (two elements next to Strike), refined with playtest data. Manual drop is off the primary screen (long-press or a secondary gesture).
- **[A]** Combo continuity and committed effects are preserved (already tested in M3b).
- **[T]** Pickup radius, swap cooldown or cost, chip placement.
- Touch validation is under real horde pressure (M4 encounter), not in an empty sandbox.
