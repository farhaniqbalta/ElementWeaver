# R8 — Free combat sandbox and endless survival

## 1. Executive summary

Build the two priority modes around the same satisfying combat. Sandbox gives the player immediate setup, reset and encounter control. Survival schedules readable pressure and provides voluntary stopping points. Prototype the sandbox experience in M6.5, test survival without upgrades first, and treat progression as an optional additional source of variation.

## 2. Research questions

What makes experimentation compelling as an actual mode? How can endless play remain varied with bounded resources and flexible sessions? Which fixtures can M6.5 carry forward, and what evidence distinguishes pressure, boredom and a satisfying decision to stop?

## 3. Applicable owner preferences and approved decisions

**OWNER-APPROVED** R1-A01/A02/A06/A08 and R2-D02/D06/D07/D10 support flowing combat with peaks, a capable base kit, reward-free validation, world-space combinations, provisional two slots, hidden recipes and an early environment subset. Sandbox and survival are owner priorities. [Baseline](00-approved-decisions.md)

## 4. Methodology and evidence limitations

Inspected official patch notes, a developer mode preview, two player discussion threads and the project proposals. Game references establish concrete structures and failure cases. Individual comments and developer blog claims cannot establish player preference or longevity for Element Weaver. Recommendations derive from R3/R4/R6 and require testing.

## 5. Relevant research findings

- **DOCUMENTED** Hopoo's Simulacrum preview describes endless waves, regular boss encounters, occasional mutators and item choices. A later patch records cases where failure to spawn stalled the mode and describes bounded credits and a skip condition. Wave advance needs its own liveness test. S08-01/02.
- **DOCUMENTED** poncle's 1.0 Endless Mode cycles its wave schedule and scales health, spawn frequency/quantity and damage. The mode had an unlock gate in that version. S08-03.
- **DOCUMENTED** Landfall exposes creation of custom sandbox battles. Immediate player control over encounter setup is a useful pattern, with an action-oriented UI and less authoring scope here. S08-04.
- **EVIDENCE** The reward literature separates interest and free-choice behaviour. For this project, account for whether someone stays to achieve a displayed goal or voluntarily replays an enjoyable encounter. S06-01.

## 6. Comparative game analysis

| Reference | Useful model | Transfer limit |
| --- | --- | --- |
| Totally Accurate Battle Simulator | A selected setup is itself fun to rerun. | Unit creators, workshop and content uploads solve a different need. |
| Risk of Rain 2 Simulacrum | Scheduled identity shifts and recognizable beats punctuate long play. | Small safe zones, hard failure and item dependence can be poorly suited to a relaxing orthogonal mode. |
| Vampire Survivors Endless | Cycling a familiar schedule cheaply creates duration and comparison. | Static repetitions and broad statistical ramps can feel solved or turn enemies into health walls. |

## 7. Successful design patterns

**INFERENCE** Provide a satisfying initial preset, then enable setup changes at a safe moment. Use fast retry to make a hypothesis cheap to test. Give modes explicit affordances: start or spawn in sandbox, recover and choose whether to continue in survival. A stable seed helps players reproduce a discovery. Fresh presets encourage new spatial opportunities at equivalent strength.

## 8. Failure modes and player complaints

**COMMUNITY** Two Steam threads include players describing builds that outscaled the visible pressure and uncertainty about leaving an endless run and keeping results. These posts inform questions about liveness, meaningful late choices and communicating exit. They provide no prevalence estimate. S08-05/06.

**DOCUMENTED** Simulacrum spawn-edge bugs stalled waves. S08-02.

**HYPOTHESIS** An empty arena and exhaustive editor can overwhelm newcomers. Multiple grind-tied unlocks can delay access to experimentation. Overlapping ranged or displacement threats may turn a nominally relaxing mode into a sustained accuracy test. A long no-threat plateau can feel equally solved. Observe both.

## 9. Candidate design alternatives

| Choice | Alternatives | Prototype |
| --- | --- | --- |
| Sandbox entry | Empty tool room, one ready preset, or campaign unlock | Ready preset and a one-tap clear state. |
| Sandbox control | Compact presets, bounded composition controls, full level editor | Presets first. Add selected controls after observing demand. |
| Survival clock | Continuous timer and soft lulls, complete waves with breathing intervals, linked short sets | Linked sets of short encounter beats. Compare continuous lulls with voluntary resume between sets. |
| End | Defeat alone, voluntary exit, or fixed final wave | Endless with defeat or voluntary end after a completed set. Save/resume and a short preset can coexist later. |

## 10. Trade-off analysis

The preset reduces startup cost at the risk of implying one prescribed experiment. A clear-reset function and several optional setups communicate open play. A safe intermission supports short sessions and hands, but stopping after each wave can hurt flow. Schedule small breathing windows automatically and offer voluntary rest at set boundaries. Periodic arithmetic scaling is cheap and comparable across runs, while composition and arena condition changes cost authored content and testing. Reuse archetypes in different entry geometries before adding more.

## 11. Recommended direction for Element Weaver

**Free combat sandbox.** Available from the start. Offer starter encounters and an empty reset. Choose among supported elements and use the normal two-slot baseline by default. Offer an explicit expanded-capacity experiment preset. Select crowd preset, source availability and pressure at safe setup points, with working default values. Controls include spawn/restart, clear, loadout, and optional safe practice. Preserve normal restrictions, lifetimes and reaction limits for validation. A full mode may offer training affordances such as lower damage with clear labels and no progression requirement. Sandbox exercise remains reward-free apart from discoveries the optional journal can remember.

**Endless survival.** Use finite authored encounter motifs in deterministic seeded rotations. Vary chaff streams, direction, entry timing, special target or source arrangement. Keep a clear lane, visible warning and regular recovery intervals even as opportunity and challenge grow. Higher-pressure presets or later optional modifiers are explicit. Escalate staggered demand, overlapping zones within a threat budget, enemy role mixes and spectacle opportunities. Bound health, live resource counts and reinforcement queues. End a completed set with clear stop or continue options. Preserve a completed-set result if enabled, then end that run with no temporary build carried over. Durable resume of a still-running session is a distinct M10b feature. Support temporary power choices later where evidence justifies them. Personal bests and encounter records are optional self-comparison, with no daily obligations or rewards for choosing discomfort.

Replay hypotheses are curiosity about a new setup, skillful reuse of a known discovery, or an encounter that feels different after a changed element. No infinite novelty claim follows from endless time.

## 12. Concrete gameplay scenarios

- The player starts a ready arena, sees a rush from one side, places a damaging field, then uses an environmental Water source to cause a visible change. Reset the seed, switch element pair and replay the same arrival.
- In survival, an open crowd sweep follows a distinct priority-target encounter. A pause allows exploration. Next set uses the same chaff plus a telegraphed charger aimed along a readable lane. The player ends voluntarily after the set and can see the result.
- A spawn point becomes unavailable. The system places a legal fallback. If all bounded attempts fail, settle or discard the unspawnable pending entries in stable order and complete cleanup of any active enemies. Advance with a skipped-wave marker. Omit clear rewards and qualifying-wave credit for that skipped wave while preserving records of earlier complete sets. Log the reason for tuning.

## 13. Architectural implications

Share validated map/encounter definitions and legitimate actor commands. Development-only spawn/grant APIs remain isolated. A run stores seed, encounter progress, queued reinforcement state and meaningful decisions for replay and eventual save/restore. Bound active enemy/effect counts, scheduled work and spawn retries. Revalidate transitions with no valid spawn, last target inaccessible, app pause and exhausted budgets. Authored variation needs no general director or procedural map engine.

## 14. Milestone implications

M6.5 uses one authored arena, four draft elements, normal two-equipped baseline, minimal archetypes, short escalating scenarios, an early source test, a quick reset and repeatable presets. Validate independently discovered interactions and voluntary replay using R03-E05 in [R3 experiments](R03-relaxing-power-fantasy.md#15-experiments). Preserve kit and discovery while disabling all advancement incentives. The journal can remember an observed discovery silently. Suppress advancement prompts during the test. The proposed 15-minute session is a test protocol candidate. Preserve reusable content and reset/configuration paths to support production sandbox later. M10a establishes modes, survival transitions, bounded roles and stop/resume design. M10b adds economy and save integrity after reward-free testing.

## 15. Proposed gameplay experiments

| Test | Contrast and control | Evidence to seek |
| --- | --- | --- |
| Reward-free replay | Match seed variants, power and known controls. Compare open replay with or without minor reward presentation while keeping capabilities equal. | Voluntary retry, delayed return and a specific named experiment or enjoyable moment. Record novelty and demand bias. |
| Sandbox entry | Ready preset versus empty arena. Same configuration capabilities. | Time to meaningful cast, self-directed experimentation, and ease of recovering from a wrong setup. |
| Survival variety | Contrast straight stat ramps and authored composition rotations with equal approximate starting threat. | Later changes in positioning/magic without lengthened time-to-kill or stress spikes. Match practice and power curve. |
| Session structure | Continuous lulls versus safe set boundaries. Same encounters and options to leave. | Find a natural stop or resume with clear understanding of what is retained. Control hand fatigue and interruptions. |

## 16. Dependencies and cross-session considerations

R3 supplies the pressure and engagement model. R4 keeps target density separate from simultaneous threats. Reuse its fragile chaser and scarce wind-up committer through different lane and arrival configurations. Ranged pressure can wait for M7. R6 keeps run power optional for testing and modes accessible. R5/R7 govern swap and targeting costs. R9 contributes the early source. R11 protects effects and telegraphs at multiple quality levels.

## 17. Recommended decisions

| ID | Status | Decision and alternatives | Rationale, evidence and confidence | Dependency / impact / approval |
| --- | --- | --- | --- | --- |
| R08-D01 | ADOPT RECOMMENDED | First-class sandbox with ready presets, quick reset and direct element access. Alternative debug-only lab or extensive editor. | R1-A08, S08-04. High alignment, medium outcome confidence. | R3/R4/R6, M6.5→M10a. Shared data and safe player commands. Owner approval before product scope, with prototype scope reviewed before M6.5. |
| R08-D02 | PROTOTYPE AND COMPARE | Authored rotating survival sets, capped intensity and explicit voluntary stop. Compare continuous pressure and static cycles. | S08-01/02/03/05/06 document structure, stalls and reports of muted escalation. Medium. | R3/R4, M10a; wave liveness, replay and continuation policy. Approval after testing. |
| R08-D03 | ADOPT RECOMMENDED | Gate content expansion on genuinely reward-free voluntary replay at M6.5. Compare eventual rewards with equal combat capability. | Implements R1-A08. S06-01 indirect. High alignment. | R6, M6.5 exit. Confirm gate operationalization with owner and designer. |

## 18. Remaining uncertainties

We have no tested lulls, suitable set duration or reliable evidence about how much arena control is useful. The amount of variety a small content pack can sustain is unknown. Whether to save an in-progress sandbox or just its configuration is deferred.

## 19. Questions requiring owner approval

Should production survival default to safe checkpoint breaks or automatic breathing windows with an explicit end choice, after the comparison? Approve the M6.5 player-facing prototype scope and reward-free gate before the slice. Neither requires resolution before M4.

## 20. References and verified source links

[P01–P04, S06-01 and S08-01–06 in the source index](sources/source-index.md).
