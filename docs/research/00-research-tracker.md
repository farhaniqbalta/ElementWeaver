# Research tracker

Research run 2026-11-29. See [owner vision](00-owner-vision.md) for the pinned main, M3b and design revisions. The original R1/R2 reports were available and reviewed. **COMPLETE** describes the research deliverable, including its review. Gameplay hypotheses await the playtests and benchmarks in the [validation plan](synthesis/gameplay-validation-plan.md).

| Session | Status | Dependencies | Assigned researcher | Output | Source verification | Cross-review | Remaining issue |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R3 | COMPLETE | R1/R2 | engagement | [R3](R03-relaxing-power-fantasy.md) | Opened primary papers, docs and discussion | Magic researcher and orchestrator | Default pressure and replay protocol need review and testing |
| R4 | COMPLETE | R3 | engagement | [R4](R04-horde-combat.md) | Opened developer references, comparison and discussion, reviewed local plans | Orchestrator | M4 roster and conditional tank, attacking crowd/device tests |
| R5 | COMPLETE | R1/R2 | magic | [R5](R05-element-design.md) | Opened developer and research sources, checked pinned contracts | Orchestrator | Element identities, target semantics, Ultimate and capacity comparisons |
| R6 | COMPLETE | R3, R5 | orchestrator | [R6](R06-progression.md) | Opened primary, community and full paper | Engagement researcher, revised and reconciled | Permanent limits, drop cadence and economy tests |
| R7 | COMPLETE | R5 | magic | [R7](R07-touchscreen-ergonomics.md) | Opened HCI, vendor and firsthand reports. Checked pinned code and device record | Orchestrator | Repeat, ergonomics and targeting device tests |
| R8 | COMPLETE | R3, R4, R6 | orchestrator | [R8](R08-sandbox-survival.md) | Opened developer previews, patch notes and original threads | Engagement researcher, revised after R4 | Set boundary, variation and mode liveness experiments |
| R9 | COMPLETE | R1/R2 | world | [R9](R09-world-environment.md) | Opened developer, research, visual reference and discussion pages | Magic researcher and orchestrator | Source prototype and mechanical illumination choice |
| R10 | COMPLETE | R5, R9 | world | [R10](R10-companion-design.md) | Opened research and developer references, checked adopted/project proposal scope | Orchestrator | Automatic recovery versus expiry, tested ally value |
| R11 | COMPLETE | R4, R5, R7, R9, R10 | orchestrator | [R11](R11-visual-spectacle.md) | Opened empirical work, developer and vendor docs and pinned benchmark | Engagement researcher, reconciled with final upstream findings | Sustained device load, readability, renderer and art pipeline |

## Review checkpoints

1. Initialized shared baseline and terminology. Checked GitHub metadata and both pinned PR heads.
2. Started R3/R5/R9 in parallel and distributed their findings as scope dependencies became available.
3. Drafted dependent sessions. R8 and R11 started source work early and revised recommendations against the finished dependencies.
4. Cross-reviewed every session. Independent assignments covered R3/R6/R8/R9/R11. The orchestrator reviewed the other reports after agent capacity ended. Revisions are tracked in the [review trail](synthesis/cross-session-review.md#review-trail).
5. Reconciled PR #6, indexed the sources and checked the package for all 20 sections per report, all seven synthesis files, 40 registered decisions, source ID resolution, local Markdown links and research-only Git scope.

## Resume after owner review

The owner approved both pre-M4 scope questions. The [M4 scope brief](synthesis/m4-scope-brief.md) captures the approved directions and candidate exit criteria. GitHub confirmed PR #5 merged into `main` at `41a470ad12ae09860dde2eefb9d8f3b66072a4ae`. M4 still awaits explicit implementation authorization. Later decision windows and their prerequisite evidence are tracked in the [decision register](synthesis/decision-register.md) and [roadmap proposal](synthesis/roadmap-proposal.md).

## Post-research designer review

Reviewed research baseline `21a9eed8af306e65fc7e936f69f7ace81bdbd91d`. GitHub reconfirmed main at merged PR #5 commit `41a470ad12ae09860dde2eefb9d8f3b66072a4ae` and PR #6 open at `54165e28374636d728c29f8b3cb9686acaa47500`. Original session reports and the 18 approved R1/R2 decisions are preserved. Use the consolidated decision register for current status.

| Item | State | Output and dependency |
| --- | --- | --- |
| R4.1 | COMPLETE for research and independent review | [Mass destruction](R04.1-mass-destruction.md) extends R1/R3/R4/R11. Device trials await M4. |
| Targeted synthesis | OWNER APPROVED · DESIGNER REVIEW PENDING | [Resolution log](synthesis/designer-review-resolution.md) and [M4 brief](synthesis/m4-scope-brief.md) record approval of M4 destruction acceptance, M6.5 discovery and gate policy. |
| R5.1 | ACCEPTED (creative workshop) · prototype direction approved 2026-11-30 ([R51-D01–D07](../design-decisions.md#r51-workshop-review-2026-11-30)) | [Brief](followups/R05.1-creative-magic-workshop.md) · [Results, shortlist and questionnaire](R05.1-creative-magic-workshop.md) (2026-11-30). Precedes the M5 implementation decision. |
| R11.1 | DEFERRED · brief ready | [Spectacle workshop](followups/R11.1-magical-spectacle.md), alongside M5 design before M6.5 validation. |
| R8.1 | DEFERRED · brief ready | [Survival escalation](followups/R08.1-survival-power-escalation.md), after M6.5 before survival design lock. |

After final external designer sign-off, reconcile PR #6 and update the authoritative milestones through separately authorized work. M4 implementation requires explicit authorization.
