# M4 horde slice brief

The owner approved the initial enemy scope and pressure comparison in the research review. This brief records the design handoff for the owner and designer. GitHub confirmed PR #5 merged into `main` at `41a470ad12ae09860dde2eefb9d8f3b66072a4ae`. The M3b integration prerequisite is satisfied. M4 implementation still requires explicit authorization.

## Approved scope

- Start with a fragile melee swarm and a scarce melee rusher with a clear directional windup and recovery. Use one open graybox and two approach patterns. Add a third role only if playtesting shows the first two fail to produce different choices.
- Use one forgiving default and one optional harder playtest profile. Build pressure through warning windows, attack overlap, approach timing, usable escape space and quick recovery or retry. Keep the player kit and approximate crowd size comparable across profiles so the playtest can identify what pressure changed.
- Run the 300- and 500-enemy engineering workloads separately from designed encounters. Use the established M4 characterization and preserve the sustained M7 acceptance gate.

## Owner-approved destruction refinement

Add a spectacle-oriented **dense vulnerable horde** using the same two enemy roles, graybox and hit primitives. Keep aggression bounded independently of population and test exits and body blocking. Size the crowd by visible attack coverage, arena and device playability. Preserve the forgiving default and harder comparison. The density variant tests destruction rather than serving as a third pressure profile. [R4.1 and seven experiment protocols](../R04.1-mass-destruction.md#formative-experiments)

## Scope and exit criteria

| Area | Scope | Evidence at exit |
| --- | --- | --- |
| Designed encounters | Small swarm, swarm with rusher, multiple approach lanes and the dense vulnerable clear. Reuse the two approach patterns, existing M3b actions and placeholder contact, displacement, defeat and threat cues. | On the physical M1 iPad Pro, players can tell when to sweep the crowd, move or dodge the rusher, and recognize the next safe opportunity to cast. Compare default and harder variants with matched kit, arena and equivalent seeds. A normal cast feels satisfying on its own. The dense variant delivers a visibly larger payoff without recurring loss of control, missed threats or sustained stress that undermines the forgiving default. Observe repeated clears and unpressured replay, and record aim, escape choices, fatigue and failure cases. |
| Horde simulation | Validated map data, shared multi-goal navigation, deterministic target selection, simple bounded spawns and local queries. Test a narrow windup interruption if the base hit response needs it. | Tests exercise multi-goal routing, target ties, geometry updates, caps under churn and deterministic replay. |
| Reference hardware | Script the attack-capable 300-enemy workload, 500-enemy stress and a concentrated-crowd case. Capture release build, input script, device settings, workload and enabled overlays. | Record frame p50/p99/max, sim tick p99, overlay and feedback costs and any evident bottlenecks. Use the results as the M4 baseline and retain the full sustained workload gate at M7. |

Use Circle/Arc coverage and tunable knockback on survivors. Render optional defeat waves and traces from immediate death state. Defer gameplay cascades, new crowd forces and advanced physics. The owner approved the gameplay acceptance criteria. Exact tuning and experiment results remain open. Final external designer review is pending. [M4 milestone](../../milestones/M4-horde-slice.md) · [Horde research](../R04-horde-combat.md) · [Validation V01–V02 and V13](gameplay-validation-plan.md)
