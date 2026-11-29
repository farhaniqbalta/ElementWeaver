# R5 Element identities, abilities and loadouts

## 1. Executive summary

**INFERENCE.** Give each discipline a different spatial decision. Fire makes a place dangerous and chooses when to vent that danger. Water sends pressure down a lane and calls it back. Earth braces for a readable impact that reshapes the fight. Air turns moving hazards and excels at repositioning. Use the same five slots and Manipulate input for four substantially different operations.

**HYPOTHESIS.** Prototype those identities through movement-friendly ordinary actions, a few deliberate commitments and one persistent product that players can repurpose. Keep two equipped elements as the M6 control and compare three under equivalent horde pressure. Use the credited-damage Ultimate meter as a baseline against a model that also values meaningful control.

## 2. Research questions

- Which actions let players distinguish Fire, Water, Earth and Air by timing, movement and tactical purpose?
- Can Manipulate offer four different operations with the same gesture under horde pressure?
- What persistent products, chains or environmental opportunities make two carried elements sufficient?
- How can selective commitment, Ultimate readiness and occasional acquisition preserve casting flow?
- What is the smallest M5/M6 slice that can answer these questions on iPad?

## 3. Applicable owner preferences and decisions

**OWNER-APPROVED.** R1-A01–A07 require continuous flow, capability from the start, positional and creative mastery, resource-free ordinary casting, a hold-to-repeat prototype, reliable impact with exceptional peaks, and distinct behaviour with consistent controls. R1-A08 requires a reward-free replayability check. R2-D01–D04 establish hybrid systemic magic, spatial interactions, persistent products and advanced chains. R2-D05–D10 preserve derived phenomena primarily as products, two provisional equips, hidden rules, an optional journal, distinct Manipulate verbs and a narrow environmental subset before M6.5. The owner prefers occasional acquisition through special enemies and avoiding default elemental resistance. [Approved decisions](00-approved-decisions.md) · [Owner vision](00-owner-vision.md)

**DOCUMENTED.** PR #5 establishes the M3b input and action contracts. PR #6 proposes M5, M6 and the M6.5 gate. Its proposal status applies to the roadmap changes. [M3b input ADR at PR #5 head](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/decisions/0007-input-action-semantics.md) · [PR #6 design addendum](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/requirements-addendum-002-game-design.md)

## 4. Methodology and limitations

Compared casting identity, spatial agency, reuse of resulting state, switching overhead and special-action readiness. Opened publisher and developer sources for mechanics and original publications for curiosity and feedback. Cross-checked the preserved R1/R2 reports and local Git objects for both PR heads. [R1](R01-combat-satisfaction.md) · [R2](R02-emergent-magic.md)

**DOCUMENTED** describes a verified design or mechanic. **EVIDENCE** identifies an empirical finding. **OBSERVED** identifies direct inspection of a project artifact. **COMMUNITY** identifies reported player experience or feedback. **INFERENCE** translates evidence into a design judgment. **HYPOTHESIS** denotes a testable Element Weaver prediction. **OWNER-APPROVED** is reserved for the owner baseline. This session used desk research. Direct gameplay measurements and Element Weaver outcomes remain to be gathered.

## 5. Findings

### Five-slot candidate set

**HYPOTHESIS.** The table is the smallest proposed playable candidate set. The names describe candidate behaviours. Hold each discipline's basic Dodge protection and travel within a viable band. Different delivery speeds, angles and timing make actions distinct even where they reuse a shared primitive.

| Element and movement purpose | Strike | Control | Manipulate | Dodge | Ultimate payoff |
| --- | --- | --- | --- | --- | --- |
| **Fire** advances while sweeping, then makes pursuers cross dangerous space. | Short fan of flame with walking retained. | Place a burning patch at the aim point to deny a route. | **Vent** an existing targeted heat field in an outward burst. Spend that field's remaining pressure for immediate impact. | Forward burst with ordinary dodge protection. | A widening ignition ring sweeps enemies outward. |
| **Water** casts through a lane and slides sideways to change the next angle. | Narrow traveling jet with a small shove in its direction of travel. | Send a wide surge across a lane. Its wet wake slows pursuers and holds a reusable line. | **Recall** an eligible wake toward its recorded origin as a returning pressure wave. Spend the wake once. | Lateral slide with steering restored late in the slide. | A broad tidal sweep clears a lane and leaves a wet surface. |
| **Earth** chooses when to plant briefly and displaces mass. | Weighty forward slam with a short brace and release back into movement. | A ground shock knocks enemies away from the center to clear an approach or force a route. | **Raise** a short fault line at aimed legal ground. Its brief emergence displaces nearby actors away from the line, then settles. | Compact braced step with viable baseline protection and travel. | Successive ground breaks open a path through a packed screen. |
| **Air** moves freely while shaping trajectories. | A fast narrow gust knocks a front target into a useful position. | Send a short crosswind toward the aim point to herd a moving group across a lane. | **Turn** eligible projectiles or transportable fields in an aimed sector. A hostile projectile changes team and owner under the declared transfer rule. | Quick drift with earlier return to steering. | A sweeping wind corridor gathers dispersed targets and can carry an eligible field. |

**Illustrative alternatives.** Fire could strike with an advancing flare or split its vent into directional tongues. Water could use a skimming burst or deliver its return as a lateral sweep. Earth could raise a temporary barricade or roll a boulder if a concrete need justifies pathing and collision work. Air could nudge light props or peel projectiles away while leaving their ownership intact. Try alternatives against a specific problem from testing. The first Earth fault uses ground geometry and impulse without requiring a new obstacle system.

### Input, effect selection and motion

**OBSERVED.** M3b supports action phases, steering multipliers, aim modes, bounded cancels, cooldowns, costs and on-hit support. Strike/Dodge fire on touch-down. Control/Manipulate/Ultimate commit on release after input recognition. Tap assist is intent-constrained and manual aim overrides by default. Existing actions execute without enemies. [S05-09]

**INFERENCE.** Use the point selected by drag and the line from caster to point. Fire vents a field within the reticle. Water recalls a wake intersecting it. Earth raises at legal ground across the aim line. Air uses the aim direction as its outgoing vector and captures eligible effects around the point. A tap expresses a directional neighborhood in M3b's intent cone. Compare preferring an eligible effect inside that cone to the current point fallback. Exact drag stays authoritative. Select at most one field or a bounded number of projectiles by eligibility, geometry and stable tie-break. Show what will move or activate. Distinguish out of range, expiry, blocked ground and a neutral result. Test a cheap, clear no-target response for Fire/Water/Air versus normal action commitment. Earth works on legal bare ground.

**INFERENCE.** Preserve movement on light actions and use selective windup or recovery where a decisive area payoff warrants it. Allow Dodge after effects commit and compare a later safety window for the Earth brace. Move and aim independently, and bind the element when each action begins. Dodge remains an escape action for all four disciplines. Vary displacement profile and steering without letting one discipline dominate defensive timing. Spatial opportunity, target eligibility, effect life and selected cooldowns limit repetition. A spent field changes the battlefield and the discipline stays available.

### Spatial reactions and discoverability

**HYPOTHESIS.** Start with three proofs of tactical variety. Heat overlaps a wet wake and creates temporary Steam that can move with wind. Fire vents a marked heat field when a group reaches it. Air routes a movable field or turns a hostile projectile. Ordinary geometry creates combinations too. Earth pushes targets into Fire and Water sweeps enemies into the path of a gust. Keep Steam useful after swaps with a perceivable edge and enough time for deliberate reuse. A further signature override needs a gap that existing rules and actions cannot express.

**Illustrative pair rehearsal.** Fire/Water makes Steam, Fire/Earth shoves a group into a burn patch, and Fire/Air drives the frontline into a patch for a later vent. Water/Earth opens a clear side route with a ground shock and holds the approach with a wet wake. Water/Air cuts a lane into a formation before a gust drives the lead targets across it. Earth/Air turns a projectile through enemies gathered by the fault line. These source-free rehearsals reuse the candidate actions and physics. Each pair needs an opportunity worth evaluating before extra authored reactions.

**INFERENCE.** Teach basic controls and immediate outcomes while keeping rules and recipes hidden. Visibly wet ground, a fading field edge, an incoming projectile streak and distinct impact vectors communicate the state available to experiment with. Show which participants changed and where the product went. A brief discovery cue can precede an optional journal entry. Observe introduction and later reproduction before considering an increase in hints. [S05-02, S05-07, S05-08]

## 6. Comparative game analysis

| Reference and classification | Verified premise | Element Weaver inference and transfer limit |
| --- | --- | --- |
| Guild Wars 2, **DOCUMENTED** [S05-01] | Active attunement changes weapon skills. The official profiles give each element distinct purposes. | One input vocabulary can lead to different spatial decisions. An MMO rotation operates under different timing and attention demands. |
| Tears of the Kingdom, **DOCUMENTED** [S05-02, S05-03] | Ultrahand moves, rotates and joins objects with visible connection points. Recall reverses movement and can return projectiles. Time stops during Recall selection. | Show eligible selection and resulting motion. Fast horde touch play needs broad selection areas that work in motion. |
| Magicka 2, **DOCUMENTED** [S05-04] | Players combine up to five elements before casting. Hybrid Steam and Ice are supported. | Hybrid outcomes can be significant. Spatial overlap lets the battlefield carry decisions instead of requiring extra presses. |
| Noita, **DOCUMENTED** [S05-05] | Nolla describes material simulation, transformations and player-crafted spells. | Visible transformation and reusable product states encourage experimentation. A bounded field and impulse model suits the different scale and platform. |
| Hades, **DOCUMENTED** [S05-06] | Early Access notes document partial and full God Gauge spending for different payoffs. | A ready peak has different cadence from frequent utility. Keep one readiness state for the first touch comparison. |

## 7. Successful patterns

- **INFERENCE.** Give an action a visible local effect, then let movement and follow-through create mastery. Distinct angles, timings or targets against the same enemy group provide identity without elemental resistance. [S05-01, S05-02]
- **EVIDENCE.** Kao et al.'s preregistered online action-RPG experiment linked curiosity to voluntary playtime in its analysis. Success-dependent feedback improved the measured motives, while amplification reduced some measures in that setup. **INFERENCE.** Stage visible partial successes and distinguish normal impact from exceptional reactions. [S05-07]
- **INFERENCE.** Present an observable source ordinary casting can influence. Give players time to exploit the outcome and make an accidental discovery reproducible. [S05-03, S05-08]

## 8. Failure modes and complaints

- **DOCUMENTED and COMMUNITY.** Nintendo acknowledges Ultrahand practice and provides attach cues and a correction gesture. Riot records unwanted attempts to farm Ultimate points through self-inflicted or allied deaths. Supergiant labels patch revisions inspired by player feedback, while its gauge revision is a documented design change with no verified complaint prevalence. [S05-02, S05-06, S05-11]
- **HYPOTHESIS.** A preview that selects the wrong field makes discovery look arbitrary. Track mis-selection separately from unsuccessful experiments.
- **HYPOTHESIS.** Damage-only charge may favour wide Fire fields and stalling near weak enemies. Combo-only charge raises the skill floor. Passive charge may encourage waiting.
- **HYPOTHESIS.** Persistent effects may obscure threats or consume player setup unexpectedly. Track dominant reactions, cause legibility and preparation opportunity cost.
- **HYPOTHESIS.** Forced pickup, slow swaps, long roots and tiny element chips can make experimentation feel like loss of control.

## 9. Meaningful alternatives

| Question | Baseline and alternatives | What decides |
| --- | --- | --- |
| Casting restraint | Short cadence and movement scaling. Compare selective commitment or cooldown for a repeatable high-impact action. | Dodge loss and idle time versus impact and repeat effectiveness. Ordinary resource drain is excluded. |
| Ultimate readiness | Credited damage versus capped contributions from harm, useful displacement, product activation or redirection. Compare active-threat timer, authored encounter grant and no-meter positional commitment if needed. | Charge clarity, bosses versus hordes, hoarding, stalling and spectacle access at lower skill. |
| Direct equips | Two plus predictable environmental participants versus three with the same opportunity sources. | Discoveries, repeatability, wrong swaps, viable pair-only choices and input burden. |
| Full-loadout pickup | Explicit replacement versus preselecting a replacement target before overlap. Compare combat pickup and a short post-pressure choice window. | Intentional acquisition without interrupting escape or losing needed tools. |
| New disciplines | Keep Ice, Steam and Lava as product concepts. Use a force fixture now or consider playable Gravity later. | Independent verbs, movement identity, viable standalone combat and five-action authoring cost. |

## 10. Trade-offs

**INFERENCE.** Deeper Manipulate verbs call for clearer hints and selection feedback. Two equips simplify swapping. Reliable external participants add choice at the cost of spatial access. Three give direct access without needing a nearby source and impose more state selection. Earth can stand out through a short brace and strong control while Water and Air sustain movement. Geometry, exposure and source availability can justify slower casting without weakening baseline touch play.

**INFERENCE.** Fire excels when groups stay in place. Water clears paths without scattering the screen. Earth can time a decisive lane intervention. Air handles motion and ranged pressure. Every discipline should land satisfying damage and every required fight should be clearable with baseline tools. Measure time to clear, damage received, enemy control, movement time and useful area separately. A single damage score cannot settle option value.

## 11. Recommended direction

**INFERENCE.** Build Fire/Water first to expose overlap and persistence, then Earth/Air to test timing and transport. Give each element one candidate per slot and verify all four Manipulate results. Introduce one dependable early environmental source before M6.5 and keep pair-only opportunities. Start with a useful pair or an equivalently early choice. An occasional predictable special enemy can demonstrate a new discipline and drop a voluntary in-run grant. Treat acquiring, equipping and discovering as distinct actions.

**HYPOTHESIS.** Retain credited damage as the comparison baseline. In the alternative, count each useful credited resolution once, cap gains per action or reaction lineage and exclude self-generated loops, allied interference, mere overlap, overkill and duplicate credit. Compare actual hostile harm plus one meaningful available redirection or product event first. Add successful non-damage displacement only when it changes a threat and the simpler test misses control-oriented play. Keep one ready indicator, clear commit confirmation and charge spend at commitment. Compare opportunity in short encounters and long runs.

**INFERENCE.** Evaluate future disciplines on a distinct spatial verb, five viable actions, standalone play and interaction value. Gravity can test force reuse in a data fixture. Ice, Lightning, Metal, Poison, Light and Shadow are candidates only when equipping them offers a reason beyond use as a product or visual identity.

## 12. Representative scenarios

**HYPOTHESES.** Each example occupies about 30 seconds and isolates one decision.

1. **Learn and reuse.** With Fire/Water, slip sideways from a horde, send a surge along their approach and watch it leave a wake. Swap and cast Fire across its edge. Steam marks the contact zone and survives as you dodge. Recall a newly cast wake to intercept the next cluster. Later reproduce the Steam in a different position without a prompt.
2. **Exploit a third participant.** With Fire/Air, cast into the edge of a visible shallow basin. Steam survives your swap. Use Air to transport it to a far flank while moving the other way, then turn an incoming bolt. Without the basin, use Air to push enemies into a stationary Fire patch and vent it when useful. A break-to-release vessel is an illustrative second source, conditional on the R9 test.
3. **Make an acquisition choice.** With Earth/Air, dislodge pursuers, redirect a special enemy's projectile and defeat it. See its Water drop. In one run, leave it and escape using a committed Earth effect. In another, trade Air for Water and create a surge lane while the Earth effect completes with the original identity.

## 13. Architecture implications

**OBSERVED.** M3b actions are actor-agnostic and pack-validated. The PR #5 schema supports opaque element IDs and fixed action primitives. Fields, reactions and real loadouts are planned in M5 and M6. [S05-09, S05-10]

**INFERENCE.** Reuse bounded shape, timing, projectile/field lifetime and travel, transformation/consumption, status, damage, impulse and targeting. Earth uses radial impulse from Control and an oriented shape for Manipulate. Water recall reuses directional transport with one stored origin. Air turns bounded eligible entities with a heading update or directional impulse. Fire vent consumes a field and emits a bounded damage/impulse event. Extend the planned radial force only where it cannot express the tested move. Preview in presentation and resolve authoritative selection in Rust.

Carry stable instance identity, team, owner, committed element, product capabilities, contributors and trigger/credit where required. Keep commitments intact through swaps, replacement or despawn. Use combined-property rules where participant roles make no difference. Specify which participant can be consumed or transported for each initial reaction that changes one side. Test the minimum role-specific eligibility that can express that asymmetry. Preserve stable priority, start-state selection, stale-candidate revalidation, contact deduplication and separate caps for effect population, candidate work and deferral. Replay overload and ordinary use. [S05-10] · [R2 architecture assessment](R02-emergent-magic.md#11-architecture-assessment)

## 14. Milestone implications

| Milestone | Scope and check |
| --- | --- |
| M4 dependency | Preserve a representative open lane and contrasting melee pressure so M5/M6 test in a real encounter. A test-only hostile projectile fixture can verify redirection before production ranged enemies. Keep the horde benchmark as engineering reference. |
| M5 | Author the minimum elemental identity set. Verify persistent Steam, one creative chain, bounded selection/force, commitment identity, attribution and determinism. Keep one force-like data fixture. Run the identity playtest and compare M4 iPad frame times. |
| M6 | Exercise capacity and active index, swap timing, committed effects, special enemy drops and full-loadout decisions. Compare two versus three under pressure. Verify contention and expiry. |
| M6.5 | Put one repeatable early source in the representative arena. Validate independent discovery, viable pair strategies, reward-free engagement and readable outcomes on the M1 iPad Pro. Rerun the M4 300/500 characterization workload and capture overlap cost. The sustained performance gate remains M7. |

## 15. Experiments and validation

| Test | Method | Proposed advancement signal |
| --- | --- | --- |
| Identity | Within player, randomize four disciplines in two layouts with equal opportunities, then ask about remembered movement and actions. | Players describe distinct purposes, choose different paths and retain viable simple answers. |
| Touch | Follow R7's iPad protocol. Compare radius, tap candidate selection and precise drag on empty targets, dense effects and hostile bolts. Capture intent, actual choice, retries and movement interruption. | Aim stays predictable and neutral outcomes recover without stopping the fight. |
| Discovery | Unprompted practice with one reliable wet source, then the same tools in a new arrangement. Compare source present and absent. | Players independently observe, reproduce and adapt a chain. Each pair retains a useful route on its own. |
| Capacity/acquisition | Counterbalance capacity, encounter seeds and order. Include desirable and undesirable special enemy drops. Compare different extras in the three-element condition and count failed inputs and missed choices. | More meaningful discovery justifies any increase in wrong swaps, input burden and dropped casts. |
| Ultimate | Counterbalance credited damage and capped contributions, matching median readiness in a normal encounter. Run sparse boss and dense horde conditions. | Multiple play styles get visible opportunities. Track readiness time, use, hoarding, waiting and unusual credit. |
| Vertical-slice gate | Run reward-free play with optional continuation after the scripted window. Separately record replay hashes and device stress. | Document voluntary replay, failed discoveries, effect caps and benchmarks for owner/designer review. |

Formative comparisons need predeclared measures and participant/build records. Calibrate quantitative thresholds after the first device pilot.

## 16. Dependencies

- **R4** supplies spaced and clustered melee enemy mixes. Use a scripted fixture for early projectile tests. **R9** supplies one renewable source with visible state. M5 needs a bounded source fixture before M6.5.
- **R6** carries the distinction between in-run grants and player knowledge. Compare voluntary full-loadout replacement and preserve capable baseline play.
- **R7** owns held Strike, drag/tap comparisons, chip layout, targeting feedback and pickup ergonomics under pressure.
- **R8** exercises pair-only practice and explicit expanded-capacity comparison. **R10** uses semantic effect events while preserving incoming threats. **R11** links the M5, M6 and M6.5 design and engineering gates.

## 17. Recommended decisions

| Decision | Classification | Recommendation and rationale | Alternatives and evidence | Confidence, dependencies, impact and approval |
| --- | --- | --- | --- | --- |
| **R05-D01** | PROVISIONAL | Use five slots and four distinct Manipulate verbs with short movement-friendly ordinary actions. Stable spatial control keeps different actions approachable. | Generic grab/release or four element-specific gestures. R1-A04/A07, R2-D09, S05-01–S05-03, S05-09. | Medium. R7 and M5 identity gate. Review specific actions and defaults. |
| **R05-D02** | PROVISIONAL | Implement one persistent movable product before broader reactions. Pair-only opportunities and a reliable source give a repeatable foundation. | Recipe menu or broader material simulation. R2-D01–D04/D10, S05-02, S05-04/S05-05, S05-07/S05-08, S05-10. | Medium. R4/R9 fixtures. M5/M6.5. Approval needed for rules and early source scope. |
| **R05-D03** | PROTOTYPE AND COMPARE | Compare two direct equips with three, plus occasional optional acquisition and explicit choice when full. | Automatic replacement or separate expanded sandbox capacity. R2-D06, S05-01, S05-09/S05-10. | Medium for two as the control, low for winner. R6/R7/R8 and M6. Approval needed for final capacity and pickup policy. |
| **R05-D04** | PROTOTYPE AND COMPARE | Compare damage charge and capped useful contributions at similar readiness. | Active-threat timer, encounter grant, no-meter positional commitment. R1-A06, S05-06, S05-09/S05-11. | Low for winner. M5 attribution and R4 encounters. M5/M6.5. Approval needed for final meter. |
| **R05-D05** | DEFER | Use a force fixture and require distinct complete action sets before adding playable disciplines. Defer dynamic obstacles until an Earth need is demonstrated. | Make a fifth playable discipline early or equate products with disciplines. R2-D05, S05-05, S05-10. | High for deferral. M5 extension proof. Approval needed for content expansion. |

## 18. Risks and uncertainties

Four distinct behaviours may be difficult to predict with one gesture. Earth may feel heavy or frustrating. Water recall needs a legible path through dense combat. Environmental sources and lifetime may yield too few deliberate chains. Boss responses to force, swap opportunity and credit scoring remain open. No public reference establishes readability or deterministic iPad performance in this project's target workloads.

## 19. Owner questions

1. Which elemental fantasy, if any, needs a different first prototype from Fire vent, Water recall, Earth fault and Air turn?
2. Should the first full-loadout acquisition try explicit confirmation during combat or a short post-pressure choice window?
3. Should the first Ultimate comparison emphasize regular accessible spectacle or fewer payoffs for creative use of the battlefield?

## 20. References

All external references were opened on 2026-11-29. Local project revisions were inspected on the same date.

| ID | Title, author and date | Category and session | Verified supporting claims and limits |
| --- | --- | --- | --- |
| S05-01 | [Elementalist](https://www.guildwars2.com/en/the-game/professions/elementalist/), ArenaNet, undated | DOCUMENTED, R5 | Attunement changes weapon skills and four roles. MMO reference with no mobile transfer estimates. |
| S05-02 | [Tips for your The Legend of Zelda: Tears of the Kingdom adventure](https://www.nintendo.com/my/news/article/2OYM2tgEJUAFE897Tcn46j), Nintendo, 2023-05-18 | DOCUMENTED, R5 | Attach point, rotate/attach, practice guidance and projectile return. Player guide rather than performance study. |
| S05-03 | [Tears of the Kingdom — Beginning Your Journey](https://www.nintendo.com/jp/zelda/totk/guide/en/index.html), Nintendo, undated | DOCUMENTED, R5 | Trial and error, object combinations and time stopping in Recall selection. Console context. |
| S05-04 | [Magicka 2](https://www.paradoxinteractive.com/games/magicka-2/about), Paradox Interactive, undated | DOCUMENTED, R5 | Up to five combined inputs, multiplayer interference, hybrid Steam and Ice. No comparable touch performance data. |
| S05-05 | [Noita](https://noitagame.com/), Nolla Games, undated | DOCUMENTED, R5 | Simulated materials, transformations and spell crafting. No comparable device budget or reaction tuning. |
| S05-06 | [Hades: The Big Bad Update Patch Notes](https://www.supergiantgames.com/blog/hades-big-bad-update-patch-notes/), Supergiant Games, 2019-08-13 | DOCUMENTED / COMMUNITY context, R5 | Early Access partial/full God Gauge use and markings for community-inspired changes. Historical, with no player prevalence estimates. |
| S05-07 | [How does Juicy Game Feedback Motivate? Testing Curiosity, Competence, and Effectance](https://publikationen.bibliothek.kit.edu/1000171104/152952099), Dominic Kao, Nick Ballou, Kathrin Gerling, Heiko Breitsohl and Sebastian Deterding, 2024 | EVIDENCE, R5 | Preregistered online action-RPG experiment and modeled effects. Did not evaluate iPad gestures, recipes or horde scale. |
| S05-08 | [Integrating Curiosity and Uncertainty in Game Design](https://dl.digra.org/index.php/dl/article/view/793), Alexandra To, Safinah Ali, Geoff Kaufman and Jessica Hammer, 2016 | DOCUMENTED research framework, R5 | Conceptual treatment of different curiosity types and uncertainty, including manipulation. No effect size for hidden recipes. |
| S05-09 | [M3b input and action semantics](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/decisions/0007-input-action-semantics.md) and [gameplay pack v2](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/contracts/gameplay-pack-v2.md), Element Weaver, 2026-11-29 | OBSERVED / DOCUMENTED, R5 | Local PR #5 head. Verified gesture timing, manual override, action windows and damage meter. M5/M6 functions are planned. |
| S05-10 | [M5 Elements, fields and reactions](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/milestones/M5-elements-reactions.md), [M6 Loadout, stealing and swapping](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/milestones/M6-loadout.md) and [M6.5 Vertical slice](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/milestones/M6.5-vertical-slice.md), Element Weaver, 2026-11-29 | DOCUMENTED, R5 | Local PR #6 head. Proposed scope and gate. Implementation and research approval remain open. |
| S05-11 | [VALORANT Patch Notes 1.0](https://playvalorant.com/en-us/news/game-updates/valorant-patch-notes-1-0/), Riot Games, 2020-06-02 | DOCUMENTED, R5 | Developer removed non-enemy death credit following unwanted point farming. Competitive incentives differ and incidence is unstated. |
