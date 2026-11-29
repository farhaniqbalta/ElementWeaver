# Milestone plan review — 2026-11-29

Six parallel reviewers each covered one of the original M3–M8 milestones (M8 also reviewed the whole sequence). Every finding below is applied in [ADR 0005](../decisions/0005-replan-after-review.md) and the new milestone files.

## Cross-cutting findings
| # | Finding | Raised in reviews of | Applied in |
| --- | --- | --- | --- |
| 1 | Combat is hardcoded to "the player": `CommandKind::Move` has no actor, and there's no team, owner or credit | all | M3a |
| 2 | Pack loader is scheduled in M4, but M3 actions are data-defined | M3, M4 | M3a |
| 3 | Horde benchmark is too late; static obstacles and map data have no milestone | M6, M7 | M4 horde slice |
| 4 | No stat/modifier layer until M8, so every system would need rework | M8 | M3a |
| 5 | Contract never grows beyond spawn/despawn; semantic events are missing | M3, M4, M5, M8 | each milestone bumps the contract |
| 6 | Element binding in M3 has no element source | M3, M5 | M3a stub loadout |
| 7 | Resolver underspecified (risk of a disguised pair table); no force primitive; no determinism keys; redirection placed in arena | M4, M7 | M5 |
| 8 | Benchmark workload and pass/fail undefined; renderer caveat leaves the gate open | M6 | M4 spec v0, M7 gate |
| 9 | No save/RunState; no app shell (settings, tiers, accessibility); no debug tooling | M8 | M10b, M11, M3a |
| 10 | Exit criteria too thin and not testable everywhere | all | named tests in each milestone |

## Notable per-milestone items
- **M3:**
  - write an input-semantics ADR first (hold/charge, aim, ticks, dodge i-frames);
  - Control and Manipulate get placeholder effects until fields exist;
  - the iPad check measures input latency.
- **M4:**
  - a cross-tick re-trigger loop (A+B→C, then C+A→B) needs lineage plus cooldown, not just a depth limit;
  - work over budget is deferred, never dropped;
  - validation rejects ambiguous priority ties.
- **M5:**
  - the loadout model itself was undefined (list + active index vs per-slot map);
  - pickup contention and eligibility;
  - no grant API in the bridge.
- **M6:**
  - `World::query_radius` allocates on each call, which is a hot path under per-enemy queries;
  - thermal logging and a memory-flatness check.
- **M7:**
  - hazards should be flow-field cost layers;
  - spawners and containers share one destructible primitive;
  - the visibility representation needs an ADR.
- **M8:**
  - decide run-only vs meta-progression;
  - iOS background kill requires save/restore.

## Companion-specific flags (all reviewers)
Actor-agnostic actions, team and credit, nearest-ally targeting, credit for team reactions, companion loadout and pickup eligibility, friendly-fire flag, hazard avoidance through cost layers, inclusion in the benchmark, scripted AI only. Captured in [addendum 001](../requirements-addendum-001-companion.md).
