# 0033 · M6.2 · Presentation follows the core's decisions

**Branch:** `m6.2-isometric` (PR #29, which replaced #27). **Review:** "PR #27 — Fix Presentation Synchronization" (second review before `main`).

## Problem

The Godot VFX drivers rebuilt gameplay decisions the core had already made, and in several cases rebuilt them wrongly:

| Driver | What was guessed | How it went wrong |
| --- | --- | --- |
| Air Carry | the captured field: nearest carryable field in a 45° cone within 300 px | linked to another field than the one the core carried |
| Earth Fault | the rupture: a `fault_line` within 20 px of aim + 160 px while `earth_fault` ran | a Cataclysm seam near that spot (in an earlier slot) became the Fault, and the real rupture was dropped |
| Monument Drive | the wall: the `monument_wall` in the monument's slot, next generation | a reused slot's unrelated wall adopted a collapsing monument |
| Water heavy bolts | the end: "consumed" plus last position + one step | splashed short of or past where the bolt ended |
| All drivers | the action instance: a new name, or the action tick going back | the same action started again inside one multi-tick frame was not a new instance (one veil, strike, chain or channel instead of two) |
| Fire Vent | the source: a hot field that vanished near the caster on the active tick | a nearby patch that ran out on the same tick took the flashover |
| Fire F03 | the wave: the first unclaimed `fire_wave` | followed another wave (a carried one) |
| Water Draw / ult | whether the cast took water; a new ult instance | taken from "some field is drawing"; a repeated ult kept its old storm |

## Change

**Contract v9** (`docs/contracts/snapshot-v9.md`): unused event pairs only, so no strides, buffers or commands change.
- `action_started` / `action_ended` carry the instance's **action serial** (`c0`). The serial is unique per world and restarts with each world.
- `field_spawned` carries the **spawning action serial** (`c0`) and the **parent field** (`b`, Monument → wall).
- `field_ended` carries the **end reason** (`b1`) and the **end position** (`c`).

**Core** (`world.rs`, `field.rs`, `reaction.rs`, `manipulate.rs`, `snapshot.rs`, `action.rs`):
- `ActionInstance::serial` comes from `World::next_action_serial`.
- `World::spawning_action` and `spawning_parent` are set only around an action's outputs and Manipulate, and around a settle's replacement spawn.
- `FieldEnd` holds the reason, and `end_field_as` records it. `Field::stopped` marks a projectile stopped at a wall. The public `end_field(id, consumed)` is unchanged.
- None of this is read by a rule or hashed.

**Godot:**
- `main.gd` `_add_decisions` reads the frame's events once. It adds `serial`, `manips` (the player's Manipulate results, each tagged with its instance), `spawned` (cause, parent, `mine`) and `ended` (reason, position) to the player record the drivers already get. This is a plain filtered list, not a dispatcher. The bridge is unchanged.
- The drivers no longer guess:
  - Air: instances from the serial; the Carry target from the event.
  - Earth: instances; Fault from the cause; the Monument wall from the parent; heavy adoption only of the player's monument.
  - Fire: instances; the F03 wave from its cause; Vent from the event.
  - Water: chain, heavy and dodge instances; the Draw pulse from the Draw event; the ult storm per instance; the bolt splash from the end reason and position.
- Removed: `_carry_target` with `CARRYABLE`/`CARRY_RANGE`, `FAULT_AT`/`FAULT_NEAR`/`_rejected`/`_fault_serial`, the slot-generation guess, `HOT`/`VENT_RANGE`/`VENT_AT`/`_claimed`/`_vented`, and the bolt "last position + one step" shortcut.

## Evidence (Mac)

- **Gameplay and determinism unchanged:**
  - Probe: all 17 benchmark workloads, seed 7, state hash at ticks 300, 600 and 900, plus a hash of every event's type, subject id and value. Gameplay content only: the old b/c slots are not in this hash.
  - Run on `c8be5f3` (stashed) and on this change: **identical** for all 17 lines.
  - The probe was a throwaway example and is not committed.
- **Rust** (`monument.rs`, `snapshot.rs`): a settled wall names its slab as parent and the slab names its drive; a slab stopped by a bastion ends *blocked* where it stopped; running out ends *expired*; a single-hit slab ends *hit* at its target; three drives give serials 0, 1, 2, each end names its instance, and a new world restarts at 0; the v9 encoding.
  - Mutation check: breaking the parent, the stopped flag or the serial increment fails the matching test.
- **Godot driver tests**, each failing on the pre-change driver and passing now:
  - Air: a repeated strike in one multi-tick frame gives a second veil; Carry links the field the core captured, not the nearer one; a reused serial after reset still starts.
  - Earth: the rupture, not a seam in an earlier slot on the same spot; a reused slot's wall is its own stone; a repeated strike is a second effect.
  - Fire: F03 follows its own wave, not a decoy; Vent flashes at the named source, not a patch that ran out on the same tick.
  - Water: a repeated strike starts a new chain; a new heavy instance restarts the channel; only the bolt that hit splashes, at the core's end position (a wall-stopped bolt fades).
  - Hitstop (same serial, held tick), interrupted channels and world reset are covered by the existing cases, now on serials.
- **End to end:** `earth_main_test` adds a real Fault cast, which shows one Fault on its rupture. The existing main tests (Monument settling into one wall, combos, channels, world change) pass on the v9 bridge.
- The rendered depth composition test (`depth_composition_test.gd`, windowed on the Mac) passes: the isometric depth composition is unchanged.
- `scripts/check.sh`: pass (fmt, clippy for both feature sets, Rust tests for both feature sets, every headless Godot suite for production and dev).

## Limitations

- An action that starts **and ends** between two frames still draws nothing: `action_started` carries no aim, and drivers create effects only for the instance the snapshot shows.
- `mine` relies on event order: an instance's `action_started` precedes its outputs. A player field spawned in the same frame as a *later* player instance starting is still attributed correctly. Ownership is not in `field_spawned`; enemies do not cast Fault, Monument or the F03 wave.
- Carry draws one link: the event names the first captured field. Other fields carried in the same cast get no link.
- The Draw blob's destination is still the player's aim point, which is the point the core draws to; the field's draw destination is not in the contract.
- The iPad was not touched; the next device bench reports contract v9.
- PR #30 (`m6.2a-effect-warm-up`) branches from before this. Rebasing it is an API change, not only a text conflict:
  - it conflicts in `main.gd` and `water_view.gd`, where `show_motion` lost its `events` argument and `water_chain.step` gained `serial`;
  - its warm-up feeds the drivers made-up player records, which must now carry `serial`, `manips`, `spawned` and `ended`, or the drivers error.
- Two intended visible changes:
  - a heavy bolt's splash appears where the core ended it, and a bolt stopped at a wall fades instead of splashing;
  - a standalone Vent flashes where the core's burst landed, which can differ from the aim point.
