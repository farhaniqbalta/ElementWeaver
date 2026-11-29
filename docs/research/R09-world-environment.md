# R9 — World and environment

Research proposal dated 2026-11-29. Decision classifications are for owner review.

## 1. Executive summary

Prototype a single open ruin where a natural elemental source gives players a reason to reposition and try a combination. Use the same authored footprint for a source-free control and a source-enabled variant. Include a second environment interaction only if it tests a distinct decision through capabilities already available. Keep full hazards, destruction, target visibility and regional production in M9, conditional on the M6.5 gameplay gate.

Dark post-collapse fantasy can come through abandoned infrastructure, regional materials and moments of illumination while the combat floor, threats and escape routes stay readable. Begin with fully readable atmospheric darkness. Compare mechanically relevant light as a local, optional opportunity later. Environmental discovery should extend an ordinary fight and reward a clever choice of position, angle or timing.

## 2. Research questions

1. What kinds of ruins can support a relaxing baseline, open horde fights and memorable regional differences?
2. When do natural sources, terrain or destructibles create a skill opportunity that players notice and choose during combat?
3. What should illumination reveal, and when does darkness make touch targeting or threat perception unreliable?
4. Which geometry, encounter variation and clues require authoring, and what can safely vary by seed?
5. What is the smallest test of environmental magic before M6.5, and what evidence would justify full M9 work?

## 3. Applicable owner preferences and decisions

- **OWNER-APPROVED** R1-A01/A03/A04/A06/A08 establish continuous combat, positioning and dodge mastery, ordinary casting without mana or element depletion, satisfying baseline combat with spectacle peaks, and a reward-free replayability gate.
- **OWNER-APPROVED** R2-D01–D04 establish a bounded hybrid design, spatial combinations, selected persistent interactive products, and deliberate advanced manipulation. R2-D06–D08 retain two equipped elements provisionally, hidden recipes and an optional discovery journal. R2-D10 approves a narrow environment prototype before M6.5.
- **DOCUMENTED** The owner prefers open arenas, horde destruction, natural sources, destructibles, optional companions, sandbox and endless survival. Post-collapse fantasy, mystery and regional contrast are candidates. Story remains secondary to play and production art is open.
- **DOCUMENTED** The M9 milestone calls for source, hazard, container, redirection, pathing and visibility checks, as well as a visibility ADR. The exact early subset, spatial rules and expansion timing below are proposals. [Approved decisions](00-approved-decisions.md), [owner vision](00-owner-vision.md), [M9](../milestones/M9-arena.md)

## 4. Methodology and limitations

Targeted desk research checked project documents, developer accounts, official updates and accessibility documentation, one original study and two community threads. Sources were opened and checked for the claims listed in §20. **EVIDENCE** denotes primary empirical findings, **DOCUMENTED** a first-party or project account, **OBSERVED** a directly inspected artifact characteristic, **COMMUNITY** a self-selected report, **INFERENCE** a transfer judgment, **HYPOTHESIS** a testable Element Weaver prediction, and **OWNER-APPROVED** a decision from the approved baseline.

The study used a platformer. Comparators span different camera views, input hardware, audiences and difficulty targets. Patch notes document changes and developer intent. Complaint threads describe individual experiences. Official media are curated. This session used no hands-on comparison play, original playtest, production art selection, prototype implementation or iPad measurement.

## 5. Findings

- **DOCUMENTED** Alex Preston describes *Hyper Light Drifter* using distinct regional palettes, landmarks, ambient music and aftermath visible in architecture and wreckage. Its low-text approach gives a concrete example of world history conveyed while traversing a play space. [S09-01](https://blog.playstation.com/2014/03/14/creating-the-world-of-hyper-light-drifter-on-ps4-and-ps-vita/)
- **DOCUMENTED** Nintendo describes rain affecting traversal and extinguishing a source of light and heat in *Breath of the Wild*. Petri Purho's *Noita* session describes a procedurally generated destructible world built on a falling-sand simulation with rigid bodies. **INFERENCE** A shared reaction rule can make the setting matter in Element Weaver with a few discrete participants. The two references illustrate different scopes of commitment. [S09-02](https://www.nintendo.com/ph/games/feature/zelda/index.html), [S09-03](https://www.gdcvault.com/play/1025695/Exploring-the-Tech-and-Design/)
- **DOCUMENTED** Supergiant altered floor-panel appearance, cover layout and dash gaps in *Hades* and reduced obscuration from the hit shroud. Naughty Dog documents an optional high-contrast rendering mode and traversal and combat audio cues in *The Last of Us Part II*. **INFERENCE** Environmental art, geometry and effects each require their own readability checks in the same crowded scene. [S09-04](https://www.supergiantgames.com/blog/hades-the-nighty-night-update-patch-notes/), [S09-05](https://blog.playstation.com/2020/06/09/the-last-of-us-part-ii-accessibility-features-detailed/)
- **DOCUMENTED** Michael Booth describes *Left 4 Dead* varying enemy and loot population across existing navigable spaces by designer-defined amounts. **EVIDENCE** Pedersen, Togelius and Yannakakis used 480 platformer sessions to model reported challenge, frustration and fun from level and play variables, with fun less accurately predicted than challenge or frustration in the reported simple model. **INFERENCE** Use seed diversity to test an arena's decisions and measure voluntary replay directly. [S09-06](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf), [S09-07](https://www.um.edu.mt/library/oar/handle/123456789/22955)

## 6. Comparative game analysis

| Reference | Verified precedent | Transfer judgment and limit |
| --- | --- | --- |
| *Hyper Light Drifter* | **DOCUMENTED** Regional landmarks, aftermath and wordless sequences. | Use one memorable landmark and visible traces of prior use per arena. The reference's tension and exploration pacing differ from relaxed horde play. [S09-01](https://blog.playstation.com/2014/03/14/creating-the-world-of-hyper-light-drifter-on-ps4-and-ps-vita/) |
| *Breath of the Wild* | **DOCUMENTED** Weather can modify familiar traversal and light. | Natural sources can share spell capabilities. General weather survival introduces another ongoing demand and can wait. [S09-02](https://www.nintendo.com/ph/games/feature/zelda/index.html) |
| *Noita* | **DOCUMENTED** Systemic destructible materials and rigid bodies. | Test legible material transitions and a second use for selected products. The reference's simulation has a different performance and readability profile. [S09-03](https://www.gdcvault.com/play/1025695/Exploring-the-Tech-and-Design/) |
| *Hades* | **DOCUMENTED** Floor traps, cover, urns and dashable gaps were changed across Early Access patches. | Test prop density, route visibility and hazard shape under effects and at dodge speed. Tight chambers set a different movement envelope. [S09-04](https://www.supergiantgames.com/blog/hades-the-nighty-night-update-patch-notes/) |
| *Left 4 Dead* | **DOCUMENTED** Timed, spatially constrained procedural population. | Vary entry direction and composition within a validated arena. Cooperative first-person intensity and off-screen spawns need separate adaptation to single-player touch. [S09-06](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) |
| *The Last of Us Part II* | **DOCUMENTED** Optional high-contrast display and distinct traversal and combat audio cues. | Protect interactive silhouettes and threat cues across atmospheric variants. Its camera and stealth rules give no basis for importing darkness behavior. [S09-05](https://blog.playstation.com/2020/06/09/the-last-of-us-part-ii-accessibility-features-detailed/) |

## 7. Successful patterns

- **INFERENCE** Design a broad movement loop and a cross route around a small number of anchors. Provide room to gather a horde, peel away and line up a cast. Offer narrower angles as opportunities with visible bypasses. Role clarity matters more than the number of props.
- **INFERENCE** Make a source express a capability through its ordinary behavior. Shallow water ripples within a recognizable edge. Damp stone leads the eye to its outlet. Fire contact changes the surface and produces a readable response. A player can infer what interacted and still discover the rule by doing.
- **INFERENCE** A destructible earns space when its state changes one decision. A cistern release creates a temporary reaction location. A breakable barricade changes a route. Avoid combining the two purposes in the first object so players can attribute the result.
- **INFERENCE** Give each region one distinct movement or interaction decision and preserve the readable cues for the same material. A wet courtyard can concentrate enemies near water while a wind-scoured terrace offers long lateral dodge routes. The fight still starts with familiar inputs.
- **INFERENCE** Compose a clue as a landmark or trace of use. A broken channel leading to a basin tells the player something about the ruin and anchors a source. Place optional narrative observations in approach or recovery moments. The optional discovery journal can record an outcome after use without delivering its recipe in advance.

## 8. Failure modes and complaints

| Failure | Basis | Element Weaver check |
| --- | --- | --- |
| Floor hazard, horde and telegraph leave too little usable space. | **COMMUNITY** A *Hades* Early Access post describes stacked lava, fireballs and enemies as overwhelming. Other participants describe the same biome as learnable. | Compare reachable escape routes across actual threat overlaps and ask players what constrained the dodge. [S09-08](https://steamcommunity.com/app/1145360/discussions/0/2261312148325469269/) |
| Enemies, scenery and spectacular effects mask one another. | **COMMUNITY** A separate *Hades* thread describes corner silhouettes and flashy effects in enclosed spaces, with mixed responses. **DOCUMENTED** A developer in that thread acknowledges overlap as a concern. | Track whether players see the threat and separately whether they react in time. Repeat under glare and at different display brightness levels. [S09-09](https://steamcommunity.com/app/1145360/discussions/0/2632849569465672565/) |
| Darkness feels like unreliable aim or unfair damage. | **HYPOTHESIS** An enemy crosses a light edge during an assisted cast or attacks through a shadowed route. | Test entry and exit at action commitment. Keep danger cues visible and log target eligibility, manual overrides and untargetable states. |
| Arena becomes an elemental lock or a prop farming loop. | **HYPOTHESIS** Repeated cues make players think they must use the correct element or break every container. | Confirm completion with all representative loadouts, environmental interaction ignored and zero prop rewards. |
| Random placement consumes validation time or breaks discoveries. | **HYPOTHESIS** Population or layout variation removes the only nearby reaction source, obscures a telegraph or makes a route unsafe. | Preserve authored source positions and accessible anchors first. Replay failing seeds and inspect reachable safe space across states. |

## 9. Alternatives

| Scope | Alternatives considered | Candidate |
| --- | --- | --- |
| Environment mechanics | Decorative arenas, discrete fields and objects, full material simulation | Discrete reusable fields and objects. Decorative graybox is the baseline comparison. |
| Generation | Fixed geometry and encounters, fixed geometry with seeded legal variants, modular arena assembly, free layout generation | Fixed geometry and encounters for comparison. Try authored encounter variants before modular assembly. |
| Darkness | Presentation only, optional local illumination, pervasive light gating | Presentation only as the baseline with a local illumination comparison at M9. |
| Narrative | Atmosphere alone, landmarks with optional fragments, story-led missions | Landmarks and sparse optional fragments. |
| Regional variation | Dressing only, one distinct positional affordance per region, unique rules for every region | One positional affordance with consistent shared material behavior. |

## 10. Trade-offs

| Tension | What to trade and measure |
| --- | --- |
| Open movement versus meaningful positioning | Small islands of cover or source-bearing terrain create decisions. Increasing their footprint can reduce available dodge lanes during overlap. Watch route selection, camping and failed exits. |
| Predictability versus surprise | Stable source affordances help players reproduce discoveries. Change encounter direction, timing or the alongside object to change how players exploit them. |
| Mystery versus fairness | Keep the outcome of an experiment hidden. Show the source, the walkable boundary and the imminent threat clearly enough for an informed attempt. |
| Atmosphere versus visibility | Use architecture, ambient audio, value grouping and light accents. Protect silhouette and telegraph contrast even at spectacle peaks. |
| Runtime breadth versus release scope | Support a discrete state change first. Additional materials and pathing variants add interaction, replay and stress test combinations. |

## 11. Recommended direction

Use an open ruined waterworks as the early graybox. A broad courtyard supports sustained dodge and horde combat. A conspicuous shallow basin off the main lane gives the player a choice of angle. A low wall may provide cover and direction once collision and telegraphs are readable. Stable landmarks orient the player under pressure. A breached aqueduct or empty sluice suggests how the place once worked and why water still gathers there. Maintain a clear route from start to combat and continue fighting without source use.

For regional comparison, sketch a dry ridge around a long sightline and a sheltered flank, and a sunken archive around two broad routes separated by remnants of walls. Consider one later local light-reveal opportunity at an archive alcove. Reuse the same shape and motion cues for the same material. Provide an environmental way to reach any intended reveal, including for a loadout without Fire and without a companion. Keep floor, hit candidates and urgent telegraphs legible before the reveal. Test whether a light state improves a decision before wiring it to target assist or AI. If it does, settle what manual targeting, collision and already committed actions do at the boundary through the M9 visibility ADR.

Visual references for discussion

- Post-collapse landmarks, region contrast and material details. [Alex Preston's *Hyper Light Drifter* developer post and images](https://blog.playstation.com/2014/03/14/creating-the-world-of-hyper-light-drifter-on-ps4-and-ps-vita/)
- Distinct regional settings shown with combat feedback. [Supergiant's *Hades* media and gameplay showcase links](https://www.supergiantgames.com/games/hades/)
- Dark fantasy overhead framing and light contrast for exploration of alternatives. [Moon Studios' *No Rest for the Wicked* gallery](https://norestforthewicked.com/)

## 12. Representative scenarios

Illustrative scenarios with provisional abilities. Validate ordinary movement and manual intent first.

| Time | Flooded court, early | Break-to-release, conditional | Shadowed archive, M9 comparison |
| --- | --- | --- | --- |
| 0–8 s | Equip Fire and Air. Use Fire for ordinary attacks as a group approaches. Spot a shallow basin to one side. | A group enters from two lanes. Idle water leaks from a cracked cistern well off the main approach. | Fight in the clear main lane. The outline and footfall of a ranged foe hint at a side alcove. |
| 8–19 s | Dodge past the edge to align the group with the basin. Fire contact produces Steam. | Break the cistern with a deliberate strike. The release creates a brief Water participant near the converging groups. | Move through a clearly indicated fixed light radius to reveal the optional flank. Keep its attack warning visible throughout. |
| 19–30 s | Try a laterally aimed Air action to move the temporary product through enemies, or leave it and continue ordinary combat. | Position to exploit the puddle before it dissipates. The now-empty cistern gives clear feedback and cannot release again. | Use the revealed opportunity to choose an attack angle, or stay on the main lane and continue. Optional companion light could reveal the same type of opportunity elsewhere. |
| Test | Can a player notice, improvise, identify cause and reproduce? | Does breakage earn an extra action without attracting unintended aim or making its use feel required? | Does illumination prompt a useful move without target-assist churn or obscured danger? |

## 13. Architecture

- **INFERENCE** Author environment sources through validated data using existing field or object primitives. Give the environment a stable source identity. Preserve actor-agnostic rules and resolve ownership, triggering actor and credit according to the existing attribution design discussions. Leave ordinary casting available after a source changes state or is consumed.
- For the first container, define intact-to-broken as a single authoritative transition that produces an existing effect once. If it also affects collision in M9, update pathing through a bounded deterministic invalidation policy. Test simultaneous hits, stale contact candidates, repeated destruction, and actor or effect collision after the topology changes.
- Bind propagation to the same workload limits, contact deduplication and priority policy as other reactions. Stress dense overlaps and multiple changes in the same tick. Render trails, smoke, rubble and illumination in Godot from semantic state and events. Game rules read discrete simulation state.
- If the visibility trial succeeds, the M9 ADR settles light ownership, lifetime and overlap, when aim and AI query eligibility, what targeting does at the boundary and where attacking enemies must expose a warning. Define manual aim behavior and retain the binding of committed actions. Keep gameplay light state deterministic and in replay hashes and snapshots. Contrast settings can change presentation independently.
- If seeded encounter variants prove useful, validate individual slots and cross-slot combinations against walkable space, source availability and safe routes. Feed authoritative simulation a versioned starting configuration with deterministic selection. Record the seed, arena revision and configuration in the replay identity used for reproduction.

## 14. Milestones

| Milestone | Proposed work and gate |
| --- | --- |
| M4 | Preserve the horde benchmark. Use open test geometry for crowd flow and dodge routes. |
| M5 to before M6.5 | Use one representative authored graybox and one ambient Water field. The test basin is fixed and renews after a completed transformation once prior contact clears. Hold unchanged overlap to one product per eligible committed contact. A fresh cast at the ready source can reproduce the result. Compare renewal and feedback without exposing recipes. Add one ignitable patch only if it tests a distinct rule without propagation. Consider one break-to-release container instead if existing primitives make it the cheaper way to test a separate action. Time-box optional scope. Preserve the same arena for a source-free comparison. |
| M6.5 | Check reward-free replayability, voluntary source interaction and repeat discovery, two-element freedom, touch readability and actual iPad costs. Collect comparable playtest and replay evidence. A failed source test feeds a placement or affordance revision before broad arena content proceeds. |
| M7 | Preserve the 300 active enemies at sustained 60 FPS M1 iPad Pro engineering target and characterize stress at 500. Include a concentrated encounter with the validated representative environmental affordance and ordinary reactions. |
| M9 | After M6.5 evidence and owner review, revisit broader sources, hazards, containers, destruction and bounded propagation. Require a visibility ADR before authoritative illumination. Re-run replay and iPad horde checks with changed geometry and lighting. Compare meaningful encounter and regional variants before investing in procedural geometry. [Current M9 checklist](../milestones/M9-arena.md) |

## 15. Experiments

These are unrun formative tests. Hold player power, arena scale and threat load comparable. Counterbalance condition order or vary first-exposure cohorts for discovery questions. Log stopping reasons and individual cases where an apparently viable route failed.

| Experiment | Change and controls | Evidence to collect and candidate acceptance |
| --- | --- | --- |
| R09-E01 — Source value before M6.5 | Same graybox, enemies and two-slot loadout with no source, one placed beside a useful route, or the same source farther from the horde's likely path. Durable power and rewards fixed. | Record source notice, voluntary use, successful reproduction after discovery, path deviations, time fighting and voluntary replay. Look for fresh participants selecting and repeating a technique without poorer ordinary flow or a perceived mandatory detour. |
| R09-E02 — Open versus anchored footprint | Same encounter with an open clear floor and with sparse cover or a cross-route anchor. Repeat under a concentrated threat and both approach angles. | Compare route choice, dodge endpoints, unintended trapping and hiding behind one position. The anchor should add usable approaches while preserving viable exits during threat overlap. |
| R09-E03 — Clue and reveal | Compare graybox high-contrast baseline, atmospheric treatment with equivalent readability cues, and an optional fixed light reveal at M9. Hold surface rules, cue timing, threat load and loadout fixed. Test real iPad under indoor light and glare with reduced effects and sound muted conditions. | Log missed warnings separately from late dodges, assist errors, cue interpretation, route recognition and comfort. Advance the reveal only if the optional choice adds value and required cue or route failures stay attributable and recoverable. |
| R09-E04 — Seeded encounter placements | Same footprint and source with fixed and seeded legal spawns. Validate both clear and crowded states. Keep encounter budgets comparable. | Check safe-route availability, repeated discovery success and changed movement choices. Try a save/replay of a failing seed and compare authoritative hashes. Advance only if choices vary and sightline, reachability and feedback stay viable. |
| R09-E05 — Runtime and contents | Compare no-source baseline with the minimal subset in small and dense hordes. Exercise maximum relevant overlap then repeat with any M9 candidate work enabled. | Record rendered frame and simulation tick p99, pending reaction work, nav invalidations, memory and thermal behavior. Confirm repeated identical commands yield the same hash, and one-shot transitions emit one product. Use the project's measured hardware gate before expansion. |

## 16. Dependencies with other sessions

- **R1/R2** Combat flow, discovery by doing, two-slot comparison, participant reuse and reward-free play are the controlling baseline. An interaction should increase meaningful choice within ordinary casts.
- **R3/R4** Reserve space and time for horde and specialist entry, escape routes and attack telegraphs. Cross-check destruction and illumination with boss threat budgets.
- **R5/R6** Actual disciplines and loadout determine usable source candidates. Container breakage should have intrinsic utility in a reward-free test. Treat any loot or progression rationale as a separate experiment.
- **R7/R8** Check source and target-assist conflicts with touch ergonomics. Share fixed arena footprints and seed conditions across sandbox rehearsal and survival, which can use different encounter pressures.
- **R10** Optional companions can contribute a reaction or light but authored sources and environmental illumination support the companion-free route. Companion actions should respect prepared states and preserve player cause-and-effect.
- **R11** Prioritize route, hazard, target and telegraph readability over ambient and trailing effects. Test fog, light and terrain in the same crowded scene as spell peaks. Pass semantic light/source/break events to presentation.

## 17. Recommended decisions

| ID and classification | Recommendation, rationale and alternatives | Basis and confidence | Dependency, impact and approval |
| --- | --- | --- | --- |
| R09-D01 **PROVISIONAL** | Author open arenas with sparse decision-making landmarks and fixed safe approaches. Compare empty or anchored footprints before seeded encounter slots. | **INFERENCE** S09-04, S09-06, S09-07 and R1-A03. Medium on movement fit, low on ideal obstacle density. | R3/R4/R8. Graybox before M6.5, seed variants later. Owner review pending. |
| R09-D02 **PROTOTYPE AND COMPARE** | Test one ambient Water source on existing primitives before M6.5. Add a single distinct secondary interaction only if the primary hypothesis is adequately controlled and existing support allows it. Alternatives are source-free control or one ignitable material first. | **HYPOTHESIS** R2-D10, R2-D02–D04, S09-02/S09-03. Medium on feasibility, low on engagement effect. | M5 resolver, R5/R6 and R7. Compare before M6.5. Timing for a narrow subset approved under R2-D10. Contents await review. |
| R09-D03 **PROTOTYPE AND COMPARE** | Test atmosphere with clear combat cues as the default. Compare an optional local reveal against that baseline at M9. Global light gating would carry a larger accessibility and targeting burden. | **HYPOTHESIS** S09-04/S09-05 and M9 visibility scope. Medium for keeping cues visible, low for local reveal benefit. | R7/R10/R11 and visibility ADR. Owner approval pending for gameplay visibility policy. |
| R09-D04 **PROVISIONAL** | Explore post-collapse atmosphere through recognizable ruins, regional positioning and sparse optional clues. Compare distinct regional affordances with an atmosphere-only treatment. | **INFERENCE** S09-01 and owner preference. Medium for thematic fit, low for desired tonal intensity and production style. | R8/R11. Region themes remain exploratory until after slice validation. Owner approval pending. |
| R09-D05 **DEFER** | Sequence full M9 after slice validation and review. Keep broader hazards, destructible topology, propagation and arena generation beyond the early experiment. An early full arena implementation would mix core play and content risks. | **INFERENCE** R1-A08, R2-D10, current M9 and S09-03/S09-06. High for keeping the early test narrow. | M6.5 gate, M7 reference workload and visibility ADR. Roadmap change and M9 scope require owner review. |

## 18. Uncertainties

- Ambient source lifetime, refresh behavior and placement that suit pressure, versus meaningful availability in sandbox.
- Which products and manipulation actions validate the source with two equipped elements when R5 and R6 settle their candidates.
- Whether players understand distinct material cues without recipes under glare, motion and combat overlap.
- Whether optional darkness produces better positional decisions, and whether an authoritative reveal is worth its runtime and accessibility cost.
- How much spatial variation actually improves voluntary play, and how many regions can be supported by meaningful affordances plus reused content.

## 19. Owner questions

1. Which mood should the first world study emphasize, quiet reclamation or a more threatening aftermath?
2. Should light remain atmosphere by default with an optional reveal study, or is visibility manipulation central enough to test earlier?
3. Which added affordance is more valuable to trial after the ambient Water source, an ignitable surface or a break-to-release object?

## 20. References

External sources accessed 2026-11-29. R9 uses each source as indicated below. Local decision provenance appears in §3.

| ID | Title, author and publication date | Category and sessions | Supported claim and verification limit |
| --- | --- | --- | --- |
| S09-01 | Creating the World of Hyper Light Drifter on PS4 and PS Vita, Alex Preston (Heart Machine), 2014-03-14 | Developer article, DOCUMENTED, R9 | Opened Narrative & Design and Atmosphere sections. Author describes storyboards, palettes, landmarks, sound and aftermath details. Article is pre-release and documents intent. [PlayStation Blog](https://blog.playstation.com/2014/03/14/creating-the-world-of-hyper-light-drifter-on-ps4-and-ps-vita/) |
| S09-02 | Getting started on The Legend of Zelda: Breath of the Wild, Nintendo, undated on page | Publisher guide, DOCUMENTED, R9 | Opened Into the wild. Nintendo's copy describes weather effects on climbing and light/heat. Curated player anecdotes on the page are excluded from the finding. [Nintendo](https://www.nintendo.com/ph/games/feature/zelda/index.html) |
| S09-03 | Exploring the Tech and Design of ‘Noita’, Petri Purho (Nolla Games), GDC 2019 | Developer talk listing, DOCUMENTED, R9 | Opened official abstract describing procedural destruction, falling-sand simulation and rigid bodies. Claims limited to the abstract. [GDC Vault](https://www.gdcvault.com/play/1025695/Exploring-the-Tech-and-Design/) |
| S09-04 | Hades: The Nighty Night Update Patch Notes, Supergiant Games, 2020-03-10–24 patch series | Developer changelog, DOCUMENTED, R9 | Opened patches 040–043. Supports changes to gap crossing, cover, traps, hit shroud and urn interactions. Establishes changes and intent, with effectiveness unmeasured here. [Supergiant Games](https://www.supergiantgames.com/blog/hades-the-nighty-night-update-patch-notes/) |
| S09-05 | The Last of Us Part II: Accessibility features detailed, Matthew Gallant (Naughty Dog), 2020-06-09 | Developer documentation, DOCUMENTED, R9 | Opened Magnification and Visual Aids and audio descriptions. High Contrast Display and mapped audio cues are features in a different camera and input context. [PlayStation Blog](https://blog.playstation.com/2020/06/09/the-last-of-us-part-ii-accessibility-features-detailed/) |
| S09-06 | The AI Systems of Left 4 Dead, Michael Booth (Valve), AIIDE 2009 | Developer slides, DOCUMENTED, R9 | Opened procedural population and structured unpredictability slides. They document designer-defined variation and navigable/visibility constraints in a cooperative shooter. [Valve slides](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) |
| S09-07 | Modeling Player Experience in Super Mario Bros, Chris Pedersen, Julian Togelius and Georgios N. Yannakakis, 2009 | Original empirical study, EVIDENCE, R9 | Opened institutional record and paper. Uses 480 platformer sessions to model experience. Genre, inputs and predictive metrics limit transfer. [University of Malta repository](https://www.um.edu.mt/library/oar/handle/123456789/22955) |
| S09-08 | I can't give this game a good review because, Steam user Shmooe and participants, 2020-04-12 | Player forum, COMMUNITY, R9 | Opened thread. Reports disagreement about pressure from Asphodel lava, enemies and fireballs. Self-selected Early Access experiences illustrate a test case. [Steam Community](https://steamcommunity.com/app/1145360/discussions/0/2261312148325469269/) |
| S09-09 | Is this game difficult because of visual noise?, Steam user BrumBrumBrum, participants and developer account kid_zomb, 2019-12-26 | Player forum, COMMUNITY, and developer reply, DOCUMENTED, R9 | Opened thread and developer response. Mixed reports on silhouettes and combat clutter document a concern and the developer's acknowledgement. No prevalence claim. [Steam Community](https://steamcommunity.com/app/1145360/discussions/0/2632849569465672565/) |
| S09-10 | Hades, Supergiant Games, undated | Official media page, OBSERVED, R9 | Opened page, verified availability of showcase and media links. Media reference for visual discussion, with no play or readability result inferred. [Supergiant Games](https://www.supergiantgames.com/games/hades/) |
| S09-11 | No Rest for the Wicked, Moon Studios, undated gallery page | Official media page, OBSERVED, R9 | Opened official gallery index and confirmed screenshot pack listing in the media kit. Curated reference for dark fantasy framing. [Moon Studios](https://norestforthewicked.com/) |
