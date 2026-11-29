# 0009 — Gameplay quality gates

**Status:** Adopted for this reconciled baseline. Supersedes the milestone sequencing policy in [ADR 0005](0005-replan-after-review.md) where the [roadmap](../roadmap.md) adds validation and workshop dependencies. Reconciles the original PR #6 quality-gate proposal.

Evaluate gameplay on the physical reference iPad with production-feasible placeholders and enough input and feedback quality to evaluate the intended experience. Gameplay evidence complements automated correctness, replay, device and performance requirements. Preserve [ADR 0006](0006-actors-teams-attribution.md), [ADR 0007](0007-input-action-semantics.md) and [ADR 0008](0008-combat-feedback-ownership.md). Presentation may stage decorative consequences. It must reflect authoritative threat removal and preserve targeting and synchronization.

| Gate | Evidence |
| --- | --- |
| M3b combat feel | Closed in the [M3b playtest](../playtests/M3b-2026-11-29.md). |
| [M4 horde combat](../milestones/M4-horde-slice.md) | Ordinary impact, readable positional choices, approachable pressure, dense destruction and unpressured replay opportunities. Designed encounters use playtest-calibrated populations. The 300/500 engineering characterization uses distinct workloads. |
| [M5 elemental identities](../milestones/M5-elements-reactions.md) | Distinct ordinary actions and Manipulate uses, readable reproducible interactions with distinct tactical purposes. R5.1 precedes implementation. |
| [M6.5 core experience](../milestones/M6.5-vertical-slice.md) | Three discovery levels, independent discovery and a mandatory equivalent-capability reward-free study ([R1-A08](../design-decisions.md#r1-a08)). Gate substantial expansion here. R11.1 precedes validation. |
| [M10 mode engagement](../milestones/M10a-waves-endless.md) | Establish reward-free mode quality and observe voluntary continuation, fresh decisions and fatigue. R8.1 precedes survival design lock. |

## Recording and exceptions

Record the build and device, participant count, protocol, observations, failures, deviations, limitations and follow-up under `docs/playtests/` and link from the worklog. Pilot to calibrate directional criteria and evaluation thresholds before formal evaluation. Report usability barriers individually.

Track these independent outcomes under [DR-D03](../design-decisions.md#dr-d03).

1. **Required experiment** completed, partial or unrun. R1-A08 is mandatory. An exception cannot waive it or convert partial or unrun work into completion.
2. **Intended experience** supported, inconclusive or missed. Report supporting and contrary observations. A completed experiment leaves this judgment open.
3. **Owner-approved scope exception** if applicable. Record the original gate result, bounded continuation, risks, follow-up investigation, retest trigger and explicit approval. This authorizes only the named work. Engineering and performance gates still apply.

Complete the M6.5 reward-free experiment before considering an exception that would permit dependent expansion. A missed or inconclusive gate otherwise triggers focused rework and retest before dependent work.
