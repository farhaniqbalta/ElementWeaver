# Game-design review — gaps, implications, risks (2026-11-29)

**Historical PR #6 proposal.** See the [reconciliation report](game-design-reconciliation.md) for its disposition and the [roadmap](../roadmap.md) for the current plan.

**Inputs:** the game-design review of M3a–M11. **Outputs:**
- [addendum 002](../requirements-addendum-002-game-design.md): direction, tagged [A]/[P]/[T]/[U];
- [ADR 0009](../decisions/0009-gameplay-quality-gates.md): gameplay gates;
- milestone "Design direction" sections and the new [M6.5](../milestones/M6.5-vertical-slice.md).

M3b items (sections 2–4) are implemented in PR #5; see ADR 0007/0008 and work/0010 there.

## 1. Conflicts and gaps vs the existing plan
| # | Gap | Resolution |
| --- | --- | --- |
| 1 | The plan had no gameplay acceptance criteria at all, only tests, the iPad check and benchmarks. | ADR 0009 gates at M3b, M5, M6.5 and M10. |
| 2 | Requirements frame the product as a "roguelite" first. | Addendum 002 §1: a combat game with roguelite progression. |
| 3 | M4 was purely a scalability slice; enemies were "chase + melee". | Designed encounter kept separate from the stress workload; data-defined archetypes; minimal set proposed. |
| 4 | No enemy hit reaction or stagger anywhere. | M4 [P] `poise`/stagger, deferred from M3b because it needs enemy actions. |
| 5 | M5 required reactions to *exist and resolve*, not to be distinct or readable. | M5 identity, tactical-purpose and readability direction; M5 gate. |
| 6 | No checkpoint validated fun before expanding systems (M7–M10). | New **M6.5** vertical slice with a core-enjoyment gate. |
| 7 | M7 difficulty was implicitly count-based. | Variety and pacing; count and health are not the main difficulty levers. |
| 8 | Companion AI had no rule protecting player setups. | M8 [P] personalities, a primer first, no detonating player primes inside a grace window. |
| 9 | Upgrades were stat modifiers only (M3a resolver). | M10b [P] bounded behaviour hooks. |
| 10 | Combat feel was effectively deferred to the production presentation. | ADR 0008 feedback foundation in M3b, extended per milestone; M11 must not postpone feel validation. |
| 11 | No onboarding. | M11 onboarding and gradual discovery. |

No conflict was found with the architecture rules (requirements §10) or ADRs 0001–0006. The direction fits the existing boundaries.

## 2. Architectural implications
- **Enemy archetypes (M4):** behaviour becomes data (an archetype references actions plus a behaviour profile), using the actor-agnostic commands from M3a. A small set of core behaviour primitives (chase, keep-distance, charge) is needed, the same way `Motion` is. No scripting.
- **Poise/stagger (M4):** a per-actor stat plus a rule in `deal_damage` that interrupts windup. It touches contract v5 (a stagger event).
- **Reaction readability (M5):** semantic `reaction.<id>` events were already planned. Telegraphs before harmful outcomes need a short "pending reaction" state, which is extra state in the hash and snapshot.
- **Companion personalities (M8):** weight tables in pack data feeding one AI controller, plus a "primed by" grace timestamp on fields (owner and lineage already planned in M5).
- **Behaviour hooks (M10b):** a fixed enum of effect kinds attached to upgrades, evaluated at defined points (on hit, on action start, on reaction). It must stay closed and data-only to avoid scripting creep.
- **Gameplay gates:** a process change only (playtest records in `docs/playtests/`). No code.

## 3. Implementation risks
| Risk | Mitigation |
| --- | --- |
| Gameplay gates are subjective and could stall milestones. | Fixed criteria. The owner can accept with recorded follow-ups (ADR 0009). |
| Archetype behaviours grow into per-enemy code. | Behaviour primitives plus data only. A new archetype must be addable through data (same exit test style as actions and elements). |
| Balancing "no universally superior reaction" by hand doesn't scale. | Data costs and lifetimes. The optional headless efficiency report (flag below). |
| An M6.5 failure forces rework of M4–M6. | That is the purpose of M6.5: rework happens there, before M7–M10 build on top. |
| Feedback presentation cost at horde scale. | `feedback.gd` loops over every entity per frame (flash lookup, trails, bars). That's fine at 300, but it must be bounded before M7 (see below). |

## 4. Recommendations with disproportionate complexity or performance cost
| Recommendation | Concern | Proposal |
| --- | --- | --- |
| Aim targeting of fields, projectiles and sources | Low. The resolver is one function. | Do it in M5/M9 when those entities exist. |
| Per-entity presentation hitstop separate from the core | A second timing model. | **Rejected.** Hitstop is core-owned (ADR 0008). |
| Full feedback on every horde hit (flash, sound, trail) | GDScript per-entity loops plus audio voice spam at 300+ enemies. | Bound it: the bridge gives a "damaged/acting this frame" list instead of full snapshots; a voice cap and per-frame sound budget; camera impulse only for player hits (already done). Measure in M4 along with the existing overlay profiling item. |
| Headless reaction-efficiency report | Useful, but could become a balancing framework. | **Optional.** A test-time report only, no runtime system. Owner decides at M5. |
| Five companion personalities | Each needs AI tuning. | Ship **primer only** first (as the review prefers). The others are data later. |
| Eight enemy archetypes | Each needs behaviour, telegraphs and tuning. | M4: 3 melee archetypes ([P]). Add the others only when an encounter role needs them (M7). |
| Behaviour-changing upgrades | Risk of a scripting system. | A closed set of hook kinds, extended by ADR when justified. |

## 5. Change report
| File | Change |
| --- | --- |
| `requirements-addendum-002-game-design.md` | **New.** Identity, pillars, cross-cutting rules, per-milestone summary, tunables, open decisions. |
| `decisions/0009-gameplay-quality-gates.md` | **New.** Four gates and how they're recorded. |
| `milestones/M6.5-vertical-slice.md` | **New** checkpoint between M6 and M7. |
| `milestones/M4…M11` | "Design direction" sections, tagged. Gates are referenced, not duplicated. |
| `decisions/0005-replan-after-review.md` | M6.5 added to the sequence table. |
| `WORKLOG.md` | Index links to M6.5, addendum 002 and ADR 0009, plus the entry. |

## 6. Approval boundary
- No M4+ implementation starts until the owner and designer approve this direction, in particular every **[P]** and **[U]** item in addendum 002.
- M3b (PR #5) completes separately: the iPad check plus the combat-feel gate playtest.
