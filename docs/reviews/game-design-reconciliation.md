# Game-design reconciliation

## Revisions and inputs

GitHub branch heads were verified before editing. The main baseline is `41a470ad12ae09860dde2eefb9d8f3b66072a4ae` (merged PR #5), the [PR #6](https://github.com/farhaniqbalta/ElementWeaver/pull/6) proposal is `54165e28374636d728c29f8b3cb9686acaa47500`, and the approved research branch is `c5564c74f821f9516fa3fdc1781f5da2f4ef65e6`. PR #6 targets main and was open with a worklog conflict. The local `reconcile/game-design` branch resolves the conflict and preserves both source histories. The original proposal remains available at its pinned revision.

Inputs were the [requirements and architecture](../requirements.md), companion addendum, ADRs, contract and milestone documents, the [M3b closure](../work/0011-m3b-closure.md), physical-device benchmark records and every PR #6 changed file. The repository baseline had no root README, separate contribution guide, repository agent instructions or standalone architecture file. Research inputs were the [owner vision](../research/00-owner-vision.md), [approved decisions](../research/00-approved-decisions.md), [tracker](../research/00-research-tracker.md), [R4.1](../research/R04.1-mass-destruction.md), all [synthesis documents and follow-up briefs](../research/README.md) and individual reports where needed. The final sign-off and authorized scope come from the owner instructions for this reconciliation. Earlier research notices preserve their original review status.

## PR #6 disposition

| Changed file and proposal | Disposition and current decision |
| --- | --- |
| Addendum 002: combat-first roguelite identity, improvisation, stealing and progression | **Supersede** the roguelite framing and compulsory acquisition/progression. **Retain** accessible fluid combat, discovery and early feel. The [GDD](../game-design.md) prioritizes relaxing destruction, free sandbox and endless survival. |
| M4: designed encounters, three initial roles, poise | **Retain** separate engineering workloads. **Supersede** three default roles with swarm and rusher; the third requires evidence. **Defer** general poise and stagger. **Refine** with the dense vulnerable fixture and formal gameplay acceptance. |
| M5: four identities, resolver, tactical reactions, thresholds and pending telegraph state | **Retain** distinct identities, readable outcomes, semantic events, fixed primitives and signature precedence. **Refine** through R5.1 and R11.1, bounded detection and role-sensitive attribution. **Defer** the optional efficiency report and particular costs, fixed identities or pending-state design until justified. |
| M6: frictionless swapping, default overlap, drop gesture | **Retain** swap continuity and physical-touch validation. **Refine** with active/pending cues, intentional replacement and two-versus-three testing. **Requires owner decision** on final capacity and acquisition defaults after comparison. |
| M6.5: slice and fixed-duration playtest | **Retain** the pre-expansion slice. **Refine** with early environment, three discovery levels, independent discovery and reward-free replay. **Remove** the fixed 15-minute universal criterion. |
| M7: horde gate, pacing, additional roster | **Retain** sustained thresholds, representative combat and encounter variety. **Refine** with labelled stand-in team load and actual companion and production re-gates. **Defer** broad roster expansion. |
| M8: primer, AI personalities and grace | **Retain** agency protection and shared magic. **Refine** to a provisional Water primer that preserves player setups. **Defer** personalities, autonomous finishers and grace timing. **Requires owner decision** on automatic recovery and temporary expiry. |
| M9: sources, hazards and readability | **Retain** affordances and overlap readability. **Refine** by moving the narrow source prototype before M6.5 and expanding proven use in M9. **Requires owner decision** and ADR for visibility restrictions. |
| M10a: composition, pressure and scaling | **Retain** tactical encounter pacing. **Refine** with first-class sandbox, bounded voluntary survival and R8.1 before design lock. **Defer** numerical curves. |
| M10b: build diversity, behavioural hooks, run-only and meta | **Retain** preference for behaviour changes and deterministic save/transactions. **Refine** to candidate run-only upgrades with a small closed hook set if needed. **Requires owner decision** on persistence, lateral unlocks and economy. |
| M11: onboarding, touch, feedback and production | **Retain** app scope with gradual discovery and accessibility. **Refine** by bringing testable usability forward and requiring measured production selection and a sustained re-gate. |
| ADR 0005: append M6.5 to prior sequence | **Supersede** the schedule through the [roadmap](../roadmap.md) and ADR 0009. Preserve the original ADR and mark the affected policy. |
| ADR 0009: qualitative gates, exception and playtest length | **Retain** qualitative gates alongside engineering. **Refine** M4 and M6.5 and track experiment completion, experience evidence and bounded owner exceptions independently. An exception cannot waive R1-A08. |
| Worklog and dated game-design review | **Retain** the review as history and index it here. **Refine** the worklog around completed M0–M3b, the current roadmap and pending authorization. |

## Boundaries and open decisions

The [decision register](../design-decisions.md) preserves the 18 owner-approved R1/R2 items and later approvals, distinguishes required prototypes from final choices, and records review windows. The archived reports and briefs remain evidence. The authoritative requirements and addenda own product and engineering constraints; the game design owns the experience; the roadmap owns sequencing.

There is no approved architecture exception. Rust remains authoritative with fixed-step deterministic replay, validated packs, controller-agnostic commands, captured ownership/team/credit, thin bridge, batched snapshots and semantic events. Presentation owns bounded decorative effects. M4 preserves immediate death and reuses M3b primitives. M5 plans bounded spatial rules and separate design justification for new primitives. The current contract labels are snapshot/event v4 and gameplay pack v2. Future versions will be chosen when implementing actual changes.

Open decisions include spells and chain content, final input and loadout behaviour, Ultimate access, companion recovery/expiry, gameplay illumination, survival escalation and economy, production art and renderer, and exact local tuning after gameplay pilots. Workshop briefs are scheduled at their approved dependency points. M4 implementation awaits explicit authorization.

## Validation and review coverage

- Independent creative/gameplay cross-check covered the GDD, register, milestones M4 and M6.5, and roadmap against the approved decisions and R4.1. Independent traceability review covered the GDD, register and roadmap, and prompted the explicit optional-challenge direction and a direct link to the reward-free gate.
- The reconciliation author checked the final architecture, later milestone dependencies, requirements/addenda, workshop timing and numeric thresholds. The later-milestone contributor authored those milestones. A separate final architecture and dependency review was unavailable.
- The local Markdown link and anchor scan found no broken links. Historical contract links now point to verified Git objects at their original revisions. All 65 registered research decision IDs resolve, including all 18 approved R1/R2 decisions. The archive differs from its research head only by its index status notice.
- `scripts/check.sh` exited successfully, including Rust checks in both feature sets and production/dev Godot smoke tests. Godot emitted local log and certificate diagnostics without failing the smoke runs.
- The diff relative to the verified main baseline is documentation-only. M1/M2/M3b benchmarks and milestone closure remain historical evidence. No new device benchmarks, playtests or future workshops were run in this reconciliation.
