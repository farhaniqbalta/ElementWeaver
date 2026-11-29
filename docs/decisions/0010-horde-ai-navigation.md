# 0010 — Horde AI, navigation, admission and maps (M4)

**Status:** **Adopted** by the owner on 2026-11-30, including the ADR 0008 hitstop amendment and the two collision passes. This follows the external engineering approval of PR #7 at `75c2f8f`. Tuning values remain provisional. Preserves ADRs [0006](0006-actors-teams-attribution.md), [0007](0007-input-action-semantics.md) and [0008](0008-combat-feedback-ownership.md). All values are pack data and remain open tuning.

## Decisions
1. **Maps are gameplay-pack data** (schema v3).
   - A map defines the world size, static AABB and circle colliders, spawn points and source placements.
   - Maps live in `pack.json`, so the pack fingerprint covers them. The world records its map index and per-collider enabled flags; both are hashed.
   - Walkability is derived per movement class (`nav_classes[].clearance`).
   - The viewport no longer defines the arena.
2. **AI issues ordinary commands from inside the core.**
   - Each tick runs: external commands, then the spawner, then the think pass, then the action update.
   - The think pass reads state and emits `Move`, `SlotPress` and `SlotRelease` per AI actor in slot order. They go through the same `apply` path and validation as touch input.
   - AI commands are not queued, so a replay needs only the external command log.
   - AI aims are always **non-zero** (a direction at its target). This means:
     - no auto-aim scan runs per enemy attack;
     - a windup direction stays committed, because AI never sends `SlotAim`.
3. **Shared multi-source flow fields.**
   - There is one field per (attacking team, movement class). Goals are live opposing combatants (actors with action slots on another team): the player now, allied companions later.
   - Integer Dijkstra over the nav grid (bucket queue): 10 orthogonal, 14 diagonal, no corner cutting.
   - **Stable ties.** Goals are ranked by entity slot order. Each cell keeps the lexicographic minimum (cost, rank). The flow direction is the lowest-cost neighbour, first in a fixed neighbour order.
   - An actor pressed into an unwalkable cell uses its cheapest walkable neighbour, else the straight-line nearest goal.
   - **Full rebuild** only when a goal's cell or the obstacles change.
4. **Targeting and movement.**
   - An actor keeps its target until `retarget_ticks` pass or the target is gone, then takes its cell's nearest goal.
   - It moves straight at the target when the segment is clear of obstacles (analytic test with its clearance), else along the field.
   - When the target is unreachable (no finite path cost from its cell or a steppable neighbour), it holds instead of pushing into a wall. Direct pursuit without a field direction happens only at the goal cell.
   - In attack range **with a usable path** it holds position.
   - **Clear-path rule (PR #7 review).** An attack whose AI has `attack_needs_clear_path` (default true: bites, lunges) is requested only when the segment to the target is obstacle-free. An actor in range but blocked navigates around the obstacle instead. Data can set `false` for future abilities that intentionally pass obstacles. There is no universal "no attacks through walls" rule.
5. **Attack admission** bounds pressure independently of population.
   - In-range, ready actors request an attack. Requests are granted nearest-first (slot order on ties).
   - The target must have fewer than `max_attackers` committed attackers (windup or active).
   - **Reservations follow the admitted target (PR #7 review).** On admission the target is captured in `Brain::attack_target` (hashed) and holds the reservation for the attack's whole commitment, even if the actor retargets during windup. It is released when the attack is no longer committed (completed or cancelled), when the admitted target is gone, or when the attacker dies.
   - The role must be under its `role_caps` limit against that target.
   - `attack_gap_ticks` must have passed since the last admitted start on that target. Per-target last-admission ticks are hashed.
   - Denied actors wait in place. Body blocking still happens and is measured (`pressure_metrics`: enemies near the target and blocked directions).
6. **Bounded deterministic spawning.**
   - Waves expand into a pending queue bounded at 2 × `live_cap`; overflow is dropped and counted.
   - Due requests spawn in (due tick, sequence) order within `live_cap` and `max_spawns_per_tick`; the rest wait.
   - Spawn positions are pushed clear of colliders and then **validated**. A position still blocked after correction (for example, a gap narrower than the actor) is rejected deterministically and counted (`rejected`). Rejections consume spawn budget, so work stays bounded.
   - **Encounter transitions (PR #7 review).** `start_encounter` tears down the previous encounter first, despawning its actors in slot order (Despawned events, no deaths or credit), so no actor keeps a group index from another definition. A rejected start (unknown encounter, wrong map, bad pressure) changes nothing.
   - **Clearance vs collision radius.** A nav class's clearance must be at least the base radius of every AI archetype using it (pack validation), so walkable cells always fit the actor. Runtime radius modifiers are not re-validated.
   - Encounter state (group timers, queue, counters) is hashed.
7. **Damage versus obstacles (current semantics, documented for review).** Core hitboxes (arc and circle) do **not** test static colliders. Any hitbox reaching an actor damages it, including the player's strikes and the Ultimate's area through walls. Enemy attacks through walls are prevented by the AI clear-path rule above, not by the hit test. An obstacle-aware hit model is outside M4; revisit with M5 projectiles and fields, or M9 arena work.
8. **Death stays immediate.** `Died` and despawn happen on the lethal tick, removing threat, targeting, hitboxes and admission counts. Decorative defeat is presentation-only (ADR 0008).
9. **Collision (behaviour change; owner-adopted 2026-11-30)** runs two order-independent circle-separation passes per tick (one pass left dense crowds visibly interpenetrating), then static push-out. It doubles the separation cost: the historical bouncer sweep is ~40–60% slower per tick at high counts.

## ADR 0008 amendment: attacker hitstop once per action instance
**Adopted by the owner on 2026-11-30.** It changes M3b behaviour that the owner passed under the earlier rule; the pilot includes a re-feel step.

The attacker now freezes only on its action instance's **first** landed hit; hits on that same tick share the freeze. Targets are unchanged: every landed hit still freezes its target and applies knockback.
- **Why:** the horde300 workload found a lock. New targets kept entering a long active hitbox (Ultimate) during the attacker's hitstop. Each landed hit refreshed the freeze before the action could advance, so the player stayed frozen indefinitely.
- **Effect on M3b behaviour:** single-target strikes are unchanged, and the M3b action tests pass unchanged. A sweep that hits a second target on a later active tick no longer adds a second attacker freeze.
- **Test:** `stream_of_new_targets_cannot_lock_attacker_in_hitstop` (mutation-checked).

## Review status
- **External engineering review:** PR #7 was approved at `75c2f8f`, with no merge-blocking findings. The P1 findings are resolved and the P2 resolutions are accepted for M4. Scalability concerns are carried to M7 (see [work/0013](../work/0013-m4-horde-slice.md#deferred-technical-debt-for-m7)).
- **Owner (2026-11-30):** adopted this ADR, the attacker-hitstop amendment and the two collision passes. Enemy health, timings, pressure profiles and fixture compositions stay **provisional** until gameplay acceptance.

## Measured
Full rebuild of the 75×50 graybox field: ~75 µs on the Mac and ~245 µs on the iPad (release). See [bench/m4](../bench/m4-horde.md).

## Revisit if
- Rebuild cost or frequency threatens the M7 sim budget (incremental or windowed rebuilds, fewer classes).
- Playtests show admission waiting reads as passive, or body blocking removes escape space. Options are open tuning: wait distance, crowd yielding, or overlap rules.
- M8 companions need goal weighting beyond nearest-with-cooldown.
