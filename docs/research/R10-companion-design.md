# R10 — Companion design

Research proposal dated 2026-11-29. Decision classifications are for owner review.

## 1. Executive summary

Test one temporary autonomous Water primer in M8. It lays a recognizable side-lane trail the player can combine with or ignore. The companion gets a stable support role and uses the same actions, effects and reactions as other actors. It yields to player-prepared effects so the player still owns the timing and success of a planned chain.

Test automatic recovery within a summon with two timer policies. The first keeps lifetime running during the downed interval. The second pauses remaining lifetime subject to a hard elapsed limit. Keep the default cap at one, including the downed state. Allow a player to pass up the summon, complete the same encounters solo and discover ordinary reactions from solo or environmental opportunities.

## 2. Research questions

1. What can a scripted companion add to positioning, discovery and elemental combinations within the existing five input slots?
2. Which roles communicate a distinct contribution and preserve player control over setup, execution and payoff?
3. When should automatic recovery occur relative to temporary expiry, pathing, targeting and committed effects?
4. How can pickups, shop grants and later upgrades remain optional without turning into sources of compulsory power or maintenance?
5. What is the smallest credible M8 test of agency, readability, deterministic lifecycle and horde performance?

## 3. Applicable owner preferences and decisions

- **OWNER-APPROVED** Addendum 001 sets summon by pickup/drop or shop, temporary data-defined duration, fully autonomous scripted control, fixed signature element and data-defined defaults of one active companion and friendly fire off. The adopted design requires shared actor actions, deterministic state and damage, team reactions, contributor provenance, and deterministic enemy selection among allies. Downed/revive details are deferred in the addendum. [Adopted addendum](../requirements-addendum-001-companion.md)
- **OWNER-APPROVED** The current owner brief specifies optional companions with distinct roles and automatic recovery. How this interacts with the summon timer remains open. R1-A01/A03/A08 and R2-D01–D04/D06–D08 retain intrinsic combat and voluntary replay, positioning, spatial combination, persistent products, the provisional two-element standard and discovery through play. [Approved baseline](00-approved-decisions.md), [owner vision](00-owner-vision.md)
- **DOCUMENTED** PR #6 proposes a primer first, role-dependent ally detonations and a short grace window following player priming. Its open status and proposal markings keep the grace policy and personality framework under review. Its text leaves recovery open. [S10-09](https://github.com/farhaniqbalta/ElementWeaver/pull/6)
- **DOCUMENTED** M8 plans an archetype, one deterministic controller, following/leashing, hazard avoidance, grant paths, lifecycle hook, events and benchmark. The recommended phasing below puts the first player-facing pickup in M8 and validates a shop grant through a test fixture if the actual shop arrives in M10b. [Current M8 scope](../milestones/M8-companion.md), [M10b](../milestones/M10b-economy-run-save.md)

## 4. Methodology and limitations

Targeted desk research checked first-party descriptions, changelogs, one original game companion study, one original observational study and a player discussion. The PR #6 connector returned the open branch metadata and patch. See §20 for what each source verifies. **EVIDENCE** denotes original empirical findings, **DOCUMENTED** a first-party or project account, **OBSERVED** a directly inspected artifact characteristic, **COMMUNITY** a self-selected report, **INFERENCE** a transfer judgment, **HYPOTHESIS** a testable Element Weaver prediction, and **OWNER-APPROVED** an explicit baseline decision.

The game references involve different combat, camera, difficulty, persistence and progression. Public patch notes establish specific changes. Survey results reflect a recruited sample and recalled play. No comparator was played, no original companion behavior was implemented, and no playtest, replay run or hardware benchmark was conducted for R10.

## 5. Findings

- **EVIDENCE** In an exploratory survey of 237 participants, Emmerich reports preferences for a distinct personality, autonomous behavior responsive to context, and support toward player goals. Responses also express reservations about dependency. An observational *Minecraft* study found varied player expectations around a human-operated prototype helper presented as AI. **INFERENCE** A consistent role and an immediately visible action cue give players a basis for learning when to rely on a companion. [S10-01](https://duepublico2.uni-due.de/servlets/MCRFileNodeServlet/duepublico_derivate_00070898/Diss_Emmerich.pdf), [S10-02](https://www.research.ed.ac.uk/en/publications/player-expectations-of-a-learning-ai-companion-in-minecraft/)
- **DOCUMENTED** *Diablo IV* distinguishes hired allies from Reinforcements triggered by selected actions or conditions. Its archetypes mix damage and utility, and using them earns separate progression. *Diablo III* documents different follower skills and transfers selected gear benefits to the player. **INFERENCE** Use recognizable conditions and distinct contributions. Benchmark both optionality and the risk of a dominant follower choice before introducing progression. [S10-03](https://news.blizzard.com/en-us/article/24128995/delve-deeper-into-nahantu-with-mercenaries-dark-citadel-and-more), [S10-04](https://news.blizzard.com/en-us/article/23647866/season-23-the-disciples-of-sanctuary-has-ended)
- **DOCUMENTED** *Hades* updated a summoned decoy's interaction with aim assist and changed movement-blocking companion rewards. **INFERENCE** A companion's secondary interactions with aim, pathing and hazard presentation need tests even when its primary attack works. [S10-05](https://www.supergiantgames.com/blog/hades-the-blood-price-update-patch-notes/), [S10-06](https://www.supergiantgames.com/blog/hades-long-winter-update-patch-notes/)
- **DOCUMENTED** Square Enix describes timed Torgal orders and other *Final Fantasy XVI* allies acting on their own. Santa Monica Studio announced an option to reduce *God of War Ragnarök* companion puzzle hints. **COMMUNITY** Some players described hints arriving before they had explored a puzzle, while others found the timing suitable. **INFERENCE** Autonomous help can preserve the player's next meaningful action by providing an opening and leaving time to use it. [S10-07](https://blog.playstation.com/2022/12/09/final-fantasy-xvi-releases-june-22-2023/), [S10-08](https://blog.playstation.com/2024/09/18/god-of-war-ragnarok-brings-a-host-of-new-features-to-pc-available-tomorrow/), [S10-10](https://www.reddit.com/r/GodofWarRagnarok/comments/yuoy7t/)

## 6. Comparative game analysis

| Reference | Verified precedent | Transfer judgment and limit |
| --- | --- | --- |
| *Diablo IV* | **DOCUMENTED** A hired ally has a distinct toolkit. A separate reinforcement can trigger on an authored player action or combat event. | Use a legible contextual trigger in the script and leave ally commands out of the touch layout. Permanent hiring, another slot and dedicated Rapport introduce obligations outside the M8 study. [S10-03](https://news.blizzard.com/en-us/article/24128995/delve-deeper-into-nahantu-with-mercenaries-dark-citadel-and-more) |
| *Diablo III* | **DOCUMENTED** Followers have different control or utility skills and can grant passive item benefits through Emanate. | Variety can come from recognizable positioning help. A gear or reward multiplier risks making a companion the rational default regardless of its behavior. [S10-04](https://news.blizzard.com/en-us/article/23647866/season-23-the-disciples-of-sanctuary-has-ended) |
| *Hades* | **DOCUMENTED** Temporary summoned roles include petrification and a decoy. Patches adjust unintended aim-assist and pathing interactions. | Distinct roles and one clear cue can fit quick action. Its player-triggered summon delivery differs from a persistent autonomous actor within a timed summon. [S10-05](https://www.supergiantgames.com/blog/hades-the-blood-price-update-patch-notes/), [S10-06](https://www.supergiantgames.com/blog/hades-long-winter-update-patch-notes/) |
| *Final Fantasy XVI* | **DOCUMENTED** Torgal can attack, heal and respond to timed orders. Other allied characters act independently. | Give players an intentional response to a legible companion action. Ordering Torgal is a different interaction model from the adopted autonomous companion. [S10-07](https://blog.playstation.com/2022/12/09/final-fantasy-xvi-releases-june-22-2023/) |
| *God of War Ragnarök* | **DOCUMENTED** A reduced puzzle-hint frequency option was added to the PC version. | The timing of help is a design parameter. Worded puzzle guidance differs from spatial horde reactions, so assess the analogy through a local playtest. [S10-08](https://blog.playstation.com/2024/09/18/god-of-war-ragnarok-brings-a-host-of-new-features-to-pc-available-tomorrow/) |

## 7. Successful patterns

- **INFERENCE** Give a role one opening and one fallback. The primer places a trail near the player's movement options and returns to follow if its action conflicts with a prepared cast. Its usefulness should transfer to a changed encounter angle.
- **INFERENCE** Telegraph the start and footprint of the companion contribution. Use a recognizable silhouette, motion and quiet source sound. Preserve the same Water affordance and add a small owner cue that also works without color. Merge repeated feedback and keep threat warnings prominent.
- **INFERENCE** Leave a decision after the companion's contribution. The player can use Fire on the trail, move its product with Air, lead enemies elsewhere or continue directly. An optional summon need not be used optimally to justify collecting it.
- **INFERENCE** Let the player recognize an available summon, accept it in the existing pickup interaction, or continue moving. Role and fixed element cues are sufficient at contact. Downed, recovered and expired states merit distinct feedback that does not monopolize the screen.
- **INFERENCE** Tie any later upgrade to a recognizable behavior trade. A crosswise sweep might offer a brief broad intercept while a longitudinal trail makes a longer lure line. Compare equal opportunity budgets first. Fixed elemental signature carries through either variant.

## 8. Failure modes and complaints

| Failure | Basis | Element Weaver check |
| --- | --- | --- |
| Companion acts before the player can finish an intended sequence. | **COMMUNITY** *Ragnarök* players report premature hints with mixed reactions. **DOCUMENTED** The studio added reduced frequency. | Seed a player prime, give the player time to dodge and aim, then attempt to finish it. Log preempted or displaced effects and ask whose action players understood as causing the result. [S10-08](https://blog.playstation.com/2024/09/18/god-of-war-ragnarok-brings-a-host-of-new-features-to-pc-available-tomorrow/), [S10-10](https://www.reddit.com/r/GodofWarRagnarok/comments/yuoy7t/) |
| Ally, loot or product steals targeting or alters navigation unexpectedly. | **DOCUMENTED** *Hades* changed ally auto-lock and movement blocked by companion rewards. | Exclude the allied actor from hostile aim assistance. Check intentional selection of an ally-owned product for compatible Manipulate, manual overrides, player dodge paths and enemy goal changes separately. [S10-05](https://www.supergiantgames.com/blog/hades-the-blood-price-update-patch-notes/), [S10-06](https://www.supergiantgames.com/blog/hades-long-winter-update-patch-notes/) |
| The ally clears mobs or absorbs boss pressure so cheaply that solo feels penalized. | **HYPOTHESIS** Damage, aggro splitting and tactical assist add together under dense pressure. | Compare solo and companion under the same threat budget. Track player-delivered kills and setup uses, damage taken and target-switch patterns alongside subjective agency. |
| Recovery reads as a chore, disappearance as a bug, or repeated downing extends the summon. | **HYPOTHESIS** Timer semantics and cap are unclear near expiry. | Force downing just before, at and after the relevant deadlines. Confirm state recognition, bounded occupation, recovery without any revive action and no avoidable return into damage. |
| Companion-only upgrades become a perceived tax. | **HYPOTHESIS** Persistent companion bonuses reward replacing a solo playstyle or grinding availability. | Test equal-choice alternatives with no economic advantage for selecting a companion. Compare using a meaningful sidegrade versus passive output and affinity accumulation. |

## 9. Alternatives

| Scope | Alternatives considered | Candidate |
| --- | --- | --- |
| First role | Primer, direct aggressor, guardian, controller, passive buff | Primer with one stable placement behavior and follow fallback. |
| Player interaction | Direct orders, standing tactics menu, fully scripted action with optional acquisition | Fully autonomous per addendum. Player decides whether to acquire and whether to act on a contribution. |
| Player preparation | All allied actions interact freely, finisher restricted by time and role, protected player preparation for primer | Protect player setups for M8. A future finisher can compare a conservative protection window with protection through completion of a reserved setup. |
| Recovery | Lifetime continues, pauses up to hard cap, recovery ends at wave boundary, manual rescue | Compare continued versus bounded paused lifetime. Wave-boundary recovery depends on mode cadence. Automatic recovery is the owner direction. |
| Upgrades | Companion-only levels and equipment, shared behavior modifier choices, fixed archetypes only | Fixed archetype in M8. Later compare a single behavioral sidegrade through the shared progression system. |

## 10. Trade-offs

| Tension | Candidate compromise |
| --- | --- |
| Proactive ally versus preserved setup | Place a clear, compatible prime in a nearby safe lane. Apply a permission check if a candidate would consume or move a protected preparation. Keep deliberate player interactions valid. |
| Hordes meant for the player versus autonomous damage | Low damage on the first primer and bounded opportunity intervals. Judge usefulness through openings taken and perceived partnership. |
| Temporary summon versus useful automatic recovery | Continuous timer gives clearer absolute duration and can expire before recovery. Bounded pause gives more chances to recover and adds timer and state complexity. |
| Visible contribution versus combat clutter | Give the companion a compact origin cue and recognizable field boundary. Keep reaction spectacle and enemy warnings in their existing priority order. |
| Multiple allies versus performance and encounter integrity | One companion for content validation. Data and performance tests should exercise cap handling and goal retargeting before any count increase. |

## 11. Recommended direction

M8 uses one optional fixed-Water primer with a low-output movement action that leaves a short Water trail beside a clear escape lane. The script follows, avoids hazards and places the trail only when there is a valid side angle inside the leash. It skips problematic casts and keeps up with the player. The spatial cue clearly offers a chance to prime. A subtle ally marker distinguishes provenance without changing Water's material cues.

| Later role hypothesis | Distinct contribution | Boundary to test |
| --- | --- | --- |
| Fire finisher | Telegraph a local heat burst into an eligible, available prime. | Higher risk of taking over the payoff. Only a distinct opt-in role after a successful primer trial, with explicit player-preparation rules. |
| Earth guardian | Break an approach with a small braced displacement when the player's outer lane is threatened. | Keep dodge routes available and boss telegraphs attached to the real threat. |
| Fire aggressor | Strike isolated enemies in a forward lane, with less setup utility. | Keep direct DPS and kills within the intended contribution budget. |
| Air controller | Turn an incoming hostile projectile or shift an unreserved field in a side lane. | Distinguish ally redirects from player ones and avoid cancelling a player-created attack angle. |

Use R5's emerging Fire heat vent, Water surge and trail, Earth braced fissure and Air turning behavior solely as illustrative inputs. One fixed Water source in R9 supports solo experiments and gives a consistent surface precedent. Companion presence extends opportunity to another lane. Companions are optional in sandbox and survival, where a player may opt into a repeatable test source or encounter pickup. A later role may illuminate a local area if M9 proves the mechanic. R9's authored illumination is the companion-free fallback.

PR #6's grace rule is a candidate for a future finisher. The primer should never intentionally detonate, consume or move a protected player preparation. Define protection using stable simulation facts such as ownership and prepared state, including a committed manipulation or a telegraphed player-owned prime. Measure accidental overlap from effects whose motion continues after release. Use smaller or non-consuming trial interactions if safe placement and a small eligibility policy cannot reliably preserve the setup. A future finisher should skip active player commitments even outside a minimum grace window, revalidate the same policy before execution and keep a visible cue. The player and valid opposing or environmental effects continue to use normal reaction eligibility.

## 12. Representative scenarios

| Time | Normal cooperation | Preserve a deliberate setup | Recover or end |
| --- | --- | --- | --- |
| 0–8 s | Player accepts the visible Water summon. The companion lays a trail along a side lane. | Player with Fire and Air places a heat patch near a convergence and saves it to Vent later. | A natural Water source remains accessible. The optional primer drops a small trail near a safe turn. |
| 8–19 s | Player angles Fire into the trail. The reaction has a consequence cue and, when significant, preserves the companion as contributor. | Primer rejects an intersecting trail path, then follows or places off to the side. The player sees the original heat patch and uses an Air gust to bring enemies closer. | A specialist downs the ally. It stops creating new effects and disappears from enemy target eligibility in the next authoritative targeting update. |
| 19–30 s | With Fire and Air equipped, the player uses Air on the resulting product or keeps casting elsewhere. Player controls timing and position. | The player finishes the intended chain or returns to attacks. The companion can add a separate future opportunity after repositioning. | If a safe recovery point and lifetime remain, the ally returns automatically with a brief cue. If expiry wins, a distinct end cue explains the outcome. The live trail follows its own lifetime. |
| Test | Does the player notice, use and repeat a complementary action without a hint? | Does the AI preserve preparations on simultaneous overlap, delayed reaction and player movement? | Is the player's continuous combat unaffected by revive obligations, and can the player tell downed from ended? |

## 13. Architecture

- Route pickup and shop-grant admission through the same validated, core-owned summon rule. The archetype defines opaque fixed element ID, role action, lifetime and cap. Reuse actor commands, team-aware actions and deterministic targeting. Keep bot behavior bounded with a stable candidate and tie-break order and reuse navigation. Downed counts against cap until recovery or terminal end. At cap, leave the pickup available and reject a shop purchase before spend until replacement has been deliberately designed. Validate simultaneous grants and commit one accepted transaction once.
- Use runtime authority for the companion's scripted decisions, spawn, lifecycle and consequences. In a replay, reproduce AI outputs from authoritative state and record enough inputs and state to verify command and event identity. Preserve detonator ownership and contributor provenance for intentional triggers. Keep source actor, team, trigger, contributors and credit independently available. Handle environment or passive contact and the choice of Ultimate meter credit in M5 reconciliation. A qualifying team outcome should emit one credit event under the eventual policy.
- Give the primer permission to create new opportunities. Use bounded footprint checks at action admission and revalidate any destructive or displacing ally reaction against the same prepared-state policy when delayed. Treat effective changes to eligibility as core state or deterministic derivation. Existing reaction rules, collision and friendly-fire defaults continue to govern the authorized outcome. Allied bodies and products need distinct aim-assist eligibility. Validate that repositioning, leashing or a return cannot place the ally in a reserved player lane or trap a dodge.
- Prototype a stable lifecycle order. At tick start, retire expired or invalid encounters, admit due recovery if alive and within limit, then apply cap-checked new grants. Expiry wins a recovery tie in both timed variants. Deterministically choose a reachable recovery point. If blocked, try bounded candidates and then a prevalidated fallback point on the open fightable footprint. Retry within the same deadline if no valid position exists and expose the outcome in the test record. Never require a player revive command. Resolve new lethal damage at the fixed damage phase and exclude the downed actor from subsequent new actions and goal updates. Resolve only one transition from aggregated same-tick lethal impacts. Preserve committed effects, their credit and their existing lifetimes when the owner goes down, ends, or resumes. Specify the interaction of windup and damage against M3b commitment semantics before implementation.
- In snapshots and hashes include authoritative state and deadlines, plus any data affecting targeting, recovery or grant order. Opponents use the M4 nearest-ally field and deterministic retarget cooldown. Test that an unavailable ally invalidates the targeting choice without repeated swapping or silently changing a committed boss attack. Godot consumes compact spawn, downed, recovered, ended and contribution events. It displays timings and reason changes without running gameplay decisions. [Addendum 001](../requirements-addendum-001-companion.md), [M8](../milestones/M8-companion.md)

## 14. Milestones

| Milestone | Proposed work and gate |
| --- | --- |
| M4/M5 | Preserve multiple actor/team correctness, same command path, deterministic retargeting, effect ownership and contributor semantics. Exercise player-like alternate actors through fixtures rather than introducing content. |
| M6.5 | Establish the intrinsic solo combat, representative environment and reward-free baseline. Store replayable solo control encounters for later M8 comparison. |
| M7 | Maintain the 300 active enemies at sustained 60 FPS target on M1 iPad Pro and characterize 500 active-enemy stress. Include alternate allied-goal test conditions and reserve measurement for companion effects at M8. |
| M8 | Implement minimum proposed study scope after owner review. One optional pickup-driven primer, cap one, core shop-grant fixture, protection and automatic-recovery comparisons, recognizable events and anti-disruption tests. Record replay and measure horde workload with ally active, downed, and returning. |
| M9/M10b | Explore optional illumination only after R9 visibility validation. Wire production shop grants and compare a shared behavioral sidegrade if the first role adds agency. Confirm milestone sequencing with owner. |

## 15. Experiments

All experiments are proposed. Hold encounters, player loadout, assist settings, source schedule and enemy threat budget comparable unless a row names a variable. Balance order and keep first discoveries in separate cohorts where feasible.

| Experiment | Conditions and task | Evidence and candidate acceptance |
| --- | --- | --- |
| R10-E01 — Solo versus primer | Compare the same open arena solo, with a protected Water primer, and with an unrestricted test-only primer. Use the same Water source and no permanent rewards. | Record voluntary repeat, distinct techniques, position choices, ignored/exploited trails, wanted/unwanted reactions and player-described agency. Advance the bounded primer only if it adds useful options while ordinary solo remains viable and prepared-effect disruption is avoided in defined cases. |
| R10-E02 — Setup ownership | Place a committed Fire prime, request ordinary movement/aim and simulate ally movement, concurrent contact and delayed pending reactions at the same location. Compare ownership-retaining cues with neutral effect cues. | Confirm no protected effect is consumed or moved by the candidate ally action. Check manual intention, reproducibility, product attribution and participant explanation in dense combat with audio muted or reduced effects. |
| R10-E03 — Recovery and expiry boundaries | Compare running lifetime with bounded paused lifetime. Force repeated downing, safe and blocked return points, effect ownership after end, and recovery due before/on/after expiry. Use equal timing settings where they share a meaning. | Log time inactive, total elapsed summon time, return behavior, extra interactions, interruption and state recall. Require autonomous recovery within the chosen policy, no cap bypass, exclusive recover/end transitions and stable replay hashes across seeds and snapshot restores. |
| R10-E04 — Recognizable and optional acquisition | Compare simply visible pickup role/element cues with a denser treatment. Offer the grant on a safe side path in both conditions. Simulate pickup and shop grants at cap and direct replacement unavailable. | Check whether players understand that the role is optional, can decline without route disruption, and avoid accidental acceptance. Headless tests require one accepted grant, retained pickup on rejection, and no duplicate debit or actor. |
| R10-E05 — Roles, benchmarks and later upgrades | Record M8 workloads with and without one primer, including a concentrated horde, repeated retarget, recovery, concurrent effects and reaction queues. Afterward compare a role-shaping sidegrade against the same archetype at equivalent power. | Re-run M1 iPad 300/500 workload checks, track rendered and simulation p99, memory and thermal behavior. A sidegrade earns scope if player behavior changes while the signature and agency budget stay clear. |

## 16. Dependencies with other sessions

- **R1/R2** Intrinsic enjoyment, actor-agnostic spatial reactions, protected player intent, continued access to normal casting and optional discovery record. Award credit and contributor semantics with M5.
- **R3/R4** Companion changes enemy approach direction, goal selection and specialist distraction. Check boss telegraph ownership and threat budgets with and without an ally.
- **R5/R6** Stable action vocabularies and discipline capabilities shape role options. Optional pickup/shop grants and future shared qualitative upgrades depend on progression. Core M8 tests can use fixture grants to keep the economy outside the agency comparison.
- **R7/R8** Avoid a sixth button. Coordinate existing pickup affordance, target assist filtering and solo mode control. Sandbox should support reproducible testing and survival should preserve solo completion routes.
- **R9/R11** Provide a companion-free environmental source and route. Distinguish ally identity, contribution, downed, recovered and ended feedback under densely overlapping VFX. Local light is a separate later study.

## 17. Recommended decisions

| ID and classification | Recommendation, rationale and alternatives | Basis and confidence | Dependency, impact and approval |
| --- | --- | --- | --- |
| R10-D01 **PROTOTYPE AND COMPARE** | One optional Water primer in M8, fixed element and data cap 1. Compare with solo and an unrestricted test role. The primer tests magical contribution with less direct damage than an aggressor. | **HYPOTHESIS** S10-01/S10-03, Addendum 001, PR #6, R5/R9. Medium feasibility, low/medium gameplay effect. | R5, R9 and M5 resolver. Pickup first with core shop-grant fixture. Owner review pending for archetype, sequence and first interaction. |
| R10-D02 **PROVISIONAL** | Protect player-prepared effects with stable simulation eligibility, active commitment priority and cueing. The grace-based finisher is a later comparison against a strict primer and full player reservation. | **INFERENCE** S10-05, S10-08/S10-10, R2 and PR #6. High on preserving intentional action, medium on footprint/eligibility approach. | R5/R7/R11 and M5 credit policy. M8 setup checks. Owner review pending for protection policy and any finisher. |
| R10-D03 **PROTOTYPE AND COMPARE** | Auto-recover on a deterministic timer while the summon is valid. Compare continuing lifetime with a bounded pause. Expiry wins ties. An automatic wave-boundary alternative fits only when cadence supports it. | **HYPOTHESIS** Owner recovery direction, temporary addendum and lifecycle requirements. High on deterministic outcomes, low on preferred clock. | M8 lifecycle and R8 modes. Owner direction supports automatic recovery. Timer, cap behavior and precedence await approval. |
| R10-D04 **PROVISIONAL** | Distinguish companion role and origin with readable cues, avoid allied actor auto-lock, preserve contributor credit and intrinsic solo utility. Compare neutral cues and noisier full effects. | **INFERENCE** S10-05/S10-06 and R1/R2. Medium on cue transfer. | M5 semantic events, R7 and R11. Required owner review for presentation/credit policy details. |
| R10-D05 **DEFER** | Test the first role before adding an archetype roster or upgrades. Later compare a shared behavior sidegrade with a fixed archetype. Separate companion equipment, Rapport or passive reward affinity would add progression pressure. | **INFERENCE** S10-03/S10-04 and owner preferences. Medium on scope. | R6/M10b, M8 results and count-cap workload checks. Owner approval pending for role variants and shared modifiers. |

## 18. Uncertainties

- The recovery window and lifetime that allow meaningful assistance without indefinite uptime in survival.
- Whether Water trail motion is the simplest safe role or a static safe-placed source better serves the first prototype.
- Which player states should reserve a field and whether delayed, moving or persistent effects make a narrow eligibility change necessary.
- Whether nearest-ally retargeting during dense horde or boss pressure produces enjoyable openings at one active companion.
- How much player-visible credit helps explain a reaction and when attribution should affect Ultimate meter, optional discoveries or later rewards.

## 19. Owner questions

1. Which initial recovery behavior should the first player-facing M8 version compare against, expiration on a running timer or a bounded pause while downed?
2. Is a deliberate later choice of a finisher worth prototyping if it can interact with older eligible preparations after a grace window?
3. Should summons encountered at cap remain available for later pickup, or should replacement become an explicit decision after the primer study?

## 20. References

Sources accessed 2026-11-29. Local adopted requirements and milestones appear in §3.

| ID | Title, author and publication date | Category and sessions | Supported claim and verification limit |
| --- | --- | --- | --- |
| S10-01 | Investigating the Social Player Experience: Social Effects in Digital Games, Katharina Emmerich, 2019 | Original empirical survey in dissertation, EVIDENCE, R10 | Opened Chapter 7 sample, Tables 10–11 and results. 237 recruited respondents and genre-skewed recall. Supports stated preferences, with causal and touch-arena transfer limits. [University of Duisburg-Essen](https://duepublico2.uni-due.de/servlets/MCRFileNodeServlet/duepublico_derivate_00070898/Diss_Emmerich.pdf) |
| S10-02 | Player expectations of a learning AI companion in Minecraft, Fraser Allison, Ewa Luger and Katja Hofmann, 2017-07-02 | Original observational study abstract, EVIDENCE, R10 | Opened institutional abstract. Reports multiple sources of expectations and varied attitudes in a Wizard of Oz study. Abstract, different tasks and method constrain transfer. [University of Edinburgh](https://www.research.ed.ac.uk/en/publications/player-expectations-of-a-learning-ai-companion-in-minecraft/) |
| S10-03 | Delve deeper into Nahantu with Mercenaries, Dark Citadel, and More, Blizzard Entertainment, 2024 gamescom announcement | Developer feature preview, DOCUMENTED, R10 | Opened archetypes, Hiring, Reinforcement and Rapport sections. Documents planned roles, conditions and separate progression. Claims stay within the published preview. [Blizzard News](https://news.blizzard.com/en-us/article/24128995/delve-deeper-into-nahantu-with-mercenaries-dark-citadel-and-more) |
| S10-04 | Season 23: The Disciples of Sanctuary, Blizzard Entertainment, 2021 Patch 2.7.0 | Developer patch documentation, DOCUMENTED, R10 | Opened Follower System Revamp and skills. Supports distinct effects and gear-granted Emanate. Usefulness, necessity and optimal builds unmeasured here. [Blizzard News](https://news.blizzard.com/en-us/article/23647866/season-23-the-disciples-of-sanctuary-has-ended) |
| S10-05 | Hades: The Blood Price Update Patch Notes Pt. 2, Supergiant Games, Patch 044 dated 2020-06-23 | Developer changelog, DOCUMENTED, R10 | Opened Keepsakes and verified the Skelly aim-assist change. Specific to Early Access and that summon. [Supergiant Games](https://www.supergiantgames.com/blog/hades-the-blood-price-update-patch-notes/) |
| S10-06 | Hades: The Long Winter Update Patch Notes, Supergiant Games, Patch 036 dated 2020-01-21 | Developer changelog, DOCUMENTED, R10 | Opened Keepsakes, Items and fixes. Supports petrification, companion reward pathing change and summon-trigger bug. Specific to Early Access. [Supergiant Games](https://www.supergiantgames.com/blog/hades-long-winter-update-patch-notes/) |
| S10-07 | Final Fantasy XVI releases June 22, 2023, Sunil Godhania (Square Enix), 2022-12-09 | Developer feature preview, DOCUMENTED, R10 | Opened A Hero's best friend and party sections. Verifies Torgal orders and independently acting party members. Claims stay within the official description. [PlayStation Blog](https://blog.playstation.com/2022/12/09/final-fantasy-xvi-releases-june-22-2023/) |
| S10-08 | God of War Ragnarök brings a host of new features to PC, available tomorrow, Grace Orlady (Santa Monica Studio), 2024-09-18 | Developer feature announcement, DOCUMENTED, R10 | Opened and checked Reduced puzzle hints option. Documents PC feature debut and announced console follow-up. It does not quantify player outcomes. [PlayStation Blog](https://blog.playstation.com/2024/09/18/god-of-war-ragnarok-brings-a-host-of-new-features-to-pc-available-tomorrow/) |
| S10-09 | Docs: game-design direction (M4–M11), M6.5 vertical slice, gameplay gates, farhaniqbalta, 2026-11-29 | Project PR proposal, DOCUMENTED / OBSERVED, R10 | Read connector metadata and patch at head `54165e28374636d728c29f8b3cb9686acaa47500`. Open and unmerged at access. The primer/grace ideas and M8 scope are proposals. [ElementWeaver PR #6](https://github.com/farhaniqbalta/ElementWeaver/pull/6) |
| S10-10 | Anyone else find the companion a little too helpful?!?, Reddit thread participants, 2022-11-14 | Player discussion, COMMUNITY, R10 | Opened and read differing accounts of puzzle-hint timing. Self-selected reports around launch and before the later setting, with no prevalence estimate. [r/GodofWarRagnarok](https://www.reddit.com/r/GodofWarRagnarok/comments/yuoy7t/) |
