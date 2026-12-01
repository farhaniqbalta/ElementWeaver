# M6 — Element loadout and acquisition

**Status:** **closed by the owner on 2026-12-01** ([M6-CL](../design-decisions.md#m6-cl)). The checkpoint protocol is unrun, so this is not gameplay acceptance. The two-versus-three comparison ([M6-D01](../design-decisions.md#m6-d01)) and the pickup-gesture comparison ([ADR 0012](../decisions/0012-m6-pickup-comparison-exception.md)) are unrun under owner exceptions. [Open items](../work/0019-m6-loadout.md#closure-2026-12-01)

Build on the M3b command and action semantics, M4 combat fixtures and M5 elemental identities. Keep **two equipped elements as the provisional baseline** (R2-D06) and compare three with equivalent combat opportunities and pressure. Maintain viable ordinary combat and creative pair opportunities without requiring environmental sources or a companion. Complete the narrow environmental prototype with M5 before the vertical slice. [Approved decisions](../research/00-approved-decisions.md)

## Required scope

- Extend the per-actor ordered loadout with data-defined capacity and an active index. Make switching intentional and visible, including distinct active and pending element feedback. Keep indexed command input, planned as `SwapTo(i)` and `Cycle`, with no element IDs or direct grant/equip mutation in the bridge.
- Keep selection usable under horde pressure without intrusive inventory. An unaccepted offer leaves the current loadout intact. At capacity, replacement requires explicit player choice.
- Bind element at action commitment. Preserve combo continuity and the element, owner (ID and generation), team and attribution of committed or channeled effects across swap, death or despawn. Specify recovery and cancel eligibility and order of buffered presses versus swaps. Exact cooldown, cost and touch placement are tuning questions.
- Validate acquisition eligibility, capacity, lifetime and bounded despawn of offers, with deterministic ordering of simultaneous claims. Prototype occasional acquisition from special enemies. Compare deliberate offers and other eligible pickup gestures before deciding pickup, drop or replacement UI, frequency or default policy.
- Extend the current [snapshot/event v8](../contracts/snapshot-v8.md) as required for loadout state, pickups and swap or acquisition events. Select the version after M5 interface changes are known. `SelectElement` is the M3b prototype, not the final acquisition contract.

## Exit evidence

- Test capacity and explicit replacement, pickup contention, bounded expiry, special-enemy offers, swap eligibility and mid-combo continuity, effect ownership and persistence after swap/death/despawn, and deterministic replay.
- Playtest with physical iPad ergonomics under representative horde pressure. Compare two versus three equipped elements and held-repeat versus the current hold-to-heavy Strike at comparable cadence, preserving manual intention and immediate Strike response (R1-A05). Try typical supported and handheld use. Observe mis-swaps, accidental casts, aiming and dodging, fatigue, and pause/input clearing. Record differences and retain the provisional baseline pending decision. [ADR 0007](../decisions/0007-input-action-semantics.md)
- Verify the environment-assisted option separately from useful source-free pair play. Rerun the M4 horde benchmark on the reference device.
