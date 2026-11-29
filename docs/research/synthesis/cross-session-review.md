# Cross-session review

The candidate direction preserves all 18 approved R1/R2 decisions. Several playtest choices have real tensions. They are recorded as new proposals and can change without reopening the baseline. Scope refers to research and design. See [tracker](../00-research-tracker.md) for session review status.

## Conflicts, evidence and resolution

| Tension | Sessions and baseline | Synthesis and remaining alternative |
| --- | --- | --- |
| Relaxation vs pressure | R3/R4/R8, R1-A01/A02/A03 | Use recovery beats, clear exits and limits on concurrent enemy commitments. Vary crowd arrangement independent of difficulty. Keep explicit pressure variants where they solve distinct needs. Reject hidden reactive scaling as default. |
| Small roster vs variety | R4/R8, PR #6 proposes three melee archetypes | Prototype two chase/melee roles and use alternate lanes or timing first. Third role conditional on an uncovered problem. Ranged and expressive reactive enemies later. |
| Casting flow vs setup and strong payoffs | R3/R5/R7, R1-A04/A05/A06 | Common inputs and generally mobile ordinary actions. Select directional commitments and show effects that can be used as part of combat. Compare peak charge separately. No mana or arbitrary delay. |
| Surprise vs opaque controls | R5/R7/R9/R11, R2-D01/D07/D08/D09 | Hide rule lists. Tell the player what their action targeted and what happened with consistent non-colour feedback. Journal records observed outcomes. If unclear, improve cues before considering prompts. |
| Two slots vs chains | R5/R6/R7/R9/R10, R2-D06 | Pair-only opportunities for solo experimentation, with environment as optional extra participant. Three slots tested after viable touch layout. Companions cannot be required. |
| Provisional repeat vs current heavy | R3/R5/R7, R1-A05 and ADR 0007 | Compare at matched cadence and preserve explicit manual intention. Hold-to-heavy remains the current control. No addition of wait time to classify a fast Strike. |
| Free sandbox vs progression | R3/R6/R8, R1-A08 | M6.5 uses configurable reward-free scenarios. Survival can add run-only behaviours after measuring baseline. No permanent stats or mandatory farming assumed. |
| Early environment vs M9 | R5/R8/R9, R2-D10 | One ambient Water source before slice. Secondary ignition or breakable container only if it tests a distinct question using available primitives. Visibility and topology remain M9 possibilities. |
| Team chaining vs ownership | R5/R9/R10/R11, companion addendum and PR #6 grace sketch | Water primer offers setup without consuming prepared player effects. A future autonomous finisher needs a grace window, player reservation and execution-time revalidation. Separate credit roles where rule semantics differ. |
| Recovery vs temporary duration | R10, current owner and companion addendum | Implement neither candidate until reviewed. Compare an expiry-first running clock and a paused active clock under a hard elapsed cap. Both recover automatically while summon remains eligible. |
| Spectacle vs clarity and thermal headroom | R4/R5/R7/R9/R10/R11, R1-A06 and existing workload | Protect authoritative danger and target semantics. Vary decoration in Godot. Profile dense and sustained workloads and re-gate chosen production presentation. Native iPad Core Haptics are unavailable. |
| Immediate fun vs new content scope | All, R1-A08 | M6.5 gates further scope through repeatable intrinsic play. One arena and representative patterns first. Use strong player preferences to distinguish usability, boredom and tuning. |

## Targeted designer review

R4.1 strengthens the felt-power test without expanding M4's roster or pressure profiles. The [M4 acceptance criteria](gameplay-validation-plan.md#m4-mass-destruction-acceptance) require satisfying ordinary casts and a dense clear that visibly changes the arena while movement and threat cues still work. Actual death state is immediate in every presentation test.

At M6.5, pair interaction and deliberate product movement demonstrate the first two discovery levels. A third level requires a further gameplay transformation with its own tactical outcome. The reward-free playtest must be completed and logged even if the qualitative result falls short. An explicit owner scope exception records the bounded follow-up separately and leaves the shortfall visible. [Designer review resolution](designer-review-resolution.md)

## PR #6 reconciliation

| Proposal at reviewed head | Disposition in this package |
| --- | --- |
| Combat-first identity and qualitative gates | Retain direction. Add reward-free protocol and explicit M4 encounter quality criteria beside engineering. Exact test duration remains tunable. |
| Small horde roster, stagger and poise | Prioritize two roles and compare interruption/vulnerability. Defer a general poise resource until a validated need. |
| Elemental identity and M6 swaps | Retain. Require participant-role semantics, bounded queues and explicit full-loadout choices and effect continuity. Compare meter policies and expanded capacity. |
| M6.5 content, then M7+ | Retain milestone and require three distinct discovery levels with ambient source and quick reset. M6.5 content and setup path can become the player-facing sandbox foundation. |
| M8 primer and grace | Retain primer. Restrict autonomous consumption more strongly for the initial role. A separate finisher can test the grace proposal later. Adopt owner automatic recovery as a requirement for any viable lifecycle option. |
| M9 sources and lighting | Keep minimum source trial earlier. Review mechanical light before implementing targeting and AI gating. |
| M10b bounded behavioural hooks | Preserve constrained options with run-only choices. Start with one demonstrated hook. Compare economy presentation after testing the actual choices. |
| M11 onboarding, camera, feedback and accessibility | Retain app work and bring testable settings and cue clarity forward. Avoid requiring production art for early feel checks. |

## Duplicated recommendations

- R3/R4/R8 separately converge on stable pressure and breathers. Use one encounter pacing policy and validate horde density separately.
- R5/R7/R9 carry manual intention, explicit target affordances and stable selection. One aim resolver and action vocabulary can support these.
- R3/R6/R8 share reward-free assessment. Use one M6.5 protocol and one later survival validation rather than treating progression as a second intrinsic enjoyment gate.
- R5/R9/R10 reuse a Water source, semantic attribution and the same spatial interaction path. Avoid companion-specific reactions and separate environmental subsystems where existing primitives fit.
- R4/R7/R9/R10/R11 require readable threats and durable confirmations. Use one hierarchy and protect the same cues across effects tiers.

## Risks and claims requiring measurement

- Conditional reaction work can spike before a queue exists. Bound detection, candidate generation, deferred validation and processing. A depth cap alone is insufficient.
- Shared navigation can still encounter dense local neighbours or costly rebuilds. Preserve multi-goal, concentrated-crowd and spawn-churn tests.
- Placeholder feedback has per-entity loops and per-damage identity lookup. Earlier bouncer results excluded actions and feedback.
- A two-element baseline, legible field selection, satisfying repeat casting, optional companion synergy, useful source density and survival rotation are hypotheses. References provide precedents and failure cases.
- M7's representative workload mentions an active companion before M8. Measure stand-in team load with clearly labelled scope, then re-run with real behaviour and its actual effects.
- Dynamic adjustment, scriptable reactions, global visibility dependence and deep procedural generation multiply interaction cases. Omit them from the initial candidate unless evidence changes the need.
- Mechanic documentation and game comparisons do not establish cause, expected effect size or modern behaviour beyond the checked material. Community threads provide candidate failure cases and no prevalence estimates. No demand for claimed sustained performance is met by desktop or short-burst data.

## Rejected or deferred during review

Reject compulsory grind, universal elemental counter tables, stealth difficulty rubber-banding, autocomplete of discoveries, unconditional automatic detonations, two concurrent production renderers, and gameplay effects tied to presentation quality. Defer expanded discipline count, heavy physical simulation, full geometry destruction, procedural arena layouts, deep permanent power and a comprehensive companion roster. Each adds substantial tuning, play or workload scope before the base combat is known to hold up.

## Review trail

R3/R6/R8 were compared against the approved reward-free and capable-start decisions. R5/R7/R9/R10 were checked against element binding, owner control and source timing. R4/R11 were checked against the M3b benchmark workload, the planned M4 versus M7 gates and device evidence. External source metadata and verification scope are in the [deduplicated source index](../sources/source-index.md). Specific changes and independent reviewer results are recorded below as they are incorporated.

| Session | Review and substantial change |
| --- | --- |
| R3 | Independent review by the magic researcher verified key null-result and control examples. The power test now separates first exposure from practice and counterbalances the first variant. |
| R4 | Orchestrator compared proposed and main milestones, M3b actions and cited examples. Retained two roles, conditional tank and separation of M4 characterization from M7 acceptance. |
| R5 | Orchestrator checked the actual action resolver and representative source claims. Replaced early ranged content with a test-only projectile fixture, clarified asymmetric participant eligibility and aligned the early Water basin. |
| R6 | Independent engagement review checked progression references, including the full Deci et al. paper. Matched expected drop opportunities and separated journal recording from reward prompts. |
| R7 | Orchestrator compared code with ADR 0007 and closure limitations, then checked HCI and Apple guidance. Retained device tests for same-slot release and projected chip overlap as hypotheses. |
| R8 | Independent engagement review checked developer precedents and mode consequences. Clarified end, result recording, save/resume, wave skip and advancement controls. |
| R9 | Independent magic review checked weather, encounter and environment claims. Added repeatable source renewal and explicit visibility scope difference. |
| R10 | Orchestrator checked companion and aim-assist examples against adoption scope. Clarified recovery fallback, intentional trigger attribution and companion-free coverage. |
| R11 | Independent engagement review checked the experimental contrast and historical M3b figures. Added representative stress parts, the companion chronology conflict, identity semantics and exact planned M7 thresholds. |

Three specialized researchers drafted six reports and provided independent reviews where available. The orchestrator drafted R6/R8/R11 and independently reviewed the remaining delegated reports. Agent capacity ended after the listed independent reviews. The work continued with orchestrator review and final consistency checks.

For the targeted revision, an independent reviewer checked R4.1, the M4 brief, M6.5 discovery and gate plan, roadmap, deferred briefs and selected sources and core paths. The revision now records actual attack overlap, body blocking and realized hit counts, separates lethal visual motion from survivor knockback, and records the source-assisted chain separately from source-free pair viability. [Designer review resolution](designer-review-resolution.md)
