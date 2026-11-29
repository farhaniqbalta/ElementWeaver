# R3 — Relaxing power fantasy and sustainable engagement

## 1. Executive summary

Element Weaver should make the first useful cast feel powerful, then let players create much larger outcomes with the same tools. The proposed default gives players enough time and space to read threats, experiment, recover from a missed cast and stop after an encounter. An open escape lane and staggered attacks can make a large horde approachable while preserving the pleasure of destroying it.

Give players more interesting decisions before asking them to react faster. Prototype a capable base kit, changes in encounter geometry and enemy behavior, readable reaction payoffs, and optional pressure. Keep the rules stable so players can reproduce what they discover. The approved M6.5 reward-free replay test is the check on whether people want another encounter for its own sake.

## 2. Research questions

- What distinguishes relaxing action from boring action for casual players on iPad?
- How can players feel capable immediately and extraordinary later? How much of that progression can come from knowledge, positioning and behavior changes?
- When does repetition feel good, when does a familiar effect lose impact, and what kinds of variation restore interest?
- How should failure, optional pressure and assistance work? What does automatic adjustment cost in consistency, agency and testing?
- How can the project demonstrate that players choose to return without requiring farming, unlocks or calendar obligations?

## 3. Applicable owner preferences and decisions

**OWNER-APPROVED.** R1-A01–A08 establish continuous combat, capable-to-extraordinary growth, positioning/dodging/creativity as mastery, ordinary casting without depletion, a hold-to-repeat prototype, a satisfying baseline plus spectacle peaks, distinct elements with consistent controls, and reward-free replay testing at M6.5. R2-D01–D04 require spatial interaction, selected persistent products and deliberate manipulation within hybrid systemic magic. R2-D06–D10 cover the provisional two-element loadout, hidden recipes, optional discovery journal, distinct Manipulate actions and a narrow early environmental subset.

The owner vision prioritizes casual action, frequent changes of encounter style, open arenas, reactive enemies, enjoyable horde destruction, readable bosses, the free combat sandbox and endless survival. It favors behavioral upgrades and avoiding mandatory stat farming and default elemental resistance. Rust remains authoritative and deterministic. The 300 active enemy/60 FPS M1 iPad Pro target and 500-enemy stress characterization remain in force. [Approved baseline](00-approved-decisions.md) · [Owner vision](00-owner-vision.md).

## 4. Methodology and limitations

Read the shared baseline and original R1/R2 reports. Opened original study papers, official game documentation, a developer presentation and a first-hand player discussion. Compared designs by base power, control demand, perceived threat, setback cost, room to experiment and reasons to replay. No Element Weaver playtest or independent game hands-on session was performed for R3.

**EVIDENCE** marks research findings, with the population and task stated where relevant. **DOCUMENTED** marks a mechanic or design described by its developer. **OBSERVED** marks direct artifact inspection. **COMMUNITY** marks first-hand participant or player feedback. **INFERENCE** applies a finding to this project. **HYPOTHESIS** identifies outcomes to test. **OWNER-APPROVED** marks a decision already approved. The laboratory tasks, published game descriptions and discussion posts answer different questions. The challenge and motivation studies provide no iPad target thresholds or guarantee of transfer.

## 5. Findings

**Competence and agency. EVIDENCE.** In three relatively brief game studies, perceived competence and autonomy correlated with enjoyment and game preferences. A fourth study surveyed multiplayer players. A separate study found that harmonious engagement tracked enjoyment and post-play energy, while more obsessive engagement was associated with greater play time and tension. Hours played therefore need independent measures of enjoyment and perceived choice. **INFERENCE.** Judge whether a casual player can say what they did, why it worked and what they want to try next. [S03-01](#s03-01) · [S03-02](#s03-02).

**Enjoyment and stress can move independently. EVIDENCE.** In a 45-person manipulated Left 4 Dead 2 scenario, the middle condition generally scored better on interest/enjoyment and several other experience measures. The low challenge condition had lower negative affect. That condition removed enemies, and the participants reported substantial prior experience. A preregistered study with 311 participants found no significant effect of manipulated win margin on enjoyment or voluntary replay in a tactical game against AI. **INFERENCE.** Test excitement, relaxation, perceived fairness and desire to replay as distinct outcomes. For Element Weaver, uncertainty about which creative payoff will occur can coexist with confidence that a mistake is recoverable. [S03-03](#s03-03) · [S03-04](#s03-04).

**Variety can operate on two levels. EVIDENCE.** Rankin and colleagues characterize habituation as a response decrement under repetition, with stimulus specificity and possible recovery after a pause. The synthesis concerns a behavioral phenomenon across research settings. It provides no evidence for an optimal VFX repeat rate. **HYPOTHESIS.** Compact, dependable contact cues will stay legible when a player is casting often. Relative contrast at an infrequent reaction peak, plus a new tactical setup, may keep it exciting on repeated visits. Test sensory contrast and changing tactics independently. [S03-05](#s03-05).

**Capable to extraordinary. INFERENCE.** Differentiate three kinds of power. Immediate power makes ordinary casts interrupt or scatter valid enemies. Knowledge power lets the player reproduce and extend a useful reaction with the same kit. Behavioral power adds opportunities such as moving an existing field into another lane. Numerical tuning can support these differences. Evaluate a skilled player's new use of a familiar arena before testing unlocks, gear or enemy scaling. [S03-01](#s03-01) · [R1 power escalation](R01-combat-satisfaction.md#92-power-escalation) · [R2 representative scenarios](R02-emergent-magic.md#13-representative-30-second-gameplay-scenarios).

**Adjusting difficulty can help and has design costs. EVIDENCE.** Denisova and Cairns found that information about adaptation and actual adaptation independently improved immersion in their two experiments. Their games and measured outcome differ from Element Weaver. Hunicke and Chapman's DDA prototype illustrates the design burden of defining metrics, deciding when to intervene and choosing what to change. **INFERENCE.** Missed inputs, an intentional challenge attempt and exploratory errors can look similar to an algorithm. Hidden enemy health or attack changes also obscure mastery and make encounters harder to compare. A deterministic policy is possible, but calibration and replay validation still expand with the state it observes. [S03-06](#s03-06) · [S03-07](#s03-07).

**Voluntary replay and repetition. EVIDENCE.** Cutting et al. measured replay choice after the required part of the experiment. Zagal et al. identify coerced tedious repetition and certain forms of appointment play as temporal dark patterns. Their framework is design analysis. **INFERENCE.** Replaying an enjoyable fight for a new self-chosen experiment is compatible with relaxation. Grinding to meet an access threshold and stopping at a loss of calendar-linked value undermine that choice. [S03-04](#s03-04) · [S03-08](#s03-08).

## 6. Comparative game analysis

| Game and documented mechanism | Candidate transfer to Element Weaver and limit |
| --- | --- |
| **Kirby and the Forgotten Land.** Spring-Breeze supplies more health, Wild offers greater challenge and more Star Coins, and difficulty is switchable. Developers describe distinct boss preparation strategies and optional completion challenge. | Maintain recognizable threats and multiple approaches in a forgiving default. Review reward asymmetry so optional pressure does not become the expected way to acquire abilities. Nintendo's documentation establishes the options and intent. [S03-09](#s03-09) · [S03-10](#s03-10) |
| **Bastion on iPad.** The documented touch version offers default automatic close-range attacks and manual virtual controls. Infinite Lives and the harder Shrine system change different things. | Separate input burden, setback cost and pressure knobs. Hold-to-repeat retains a player's deliberate cast commitment. Automatically issuing attacks carries a different agency cost and belongs in R7 comparisons. The documented version dates to 2012. [S03-11](#s03-11) |
| **Hades.** God Mode is a chosen resilience assist which increases after death. Hell Mode and the late-game Pact give other ways to increase challenge. | Learn from a disclosed relief valve and separate high-pressure play. Hades places death inside its narrative and run progression. A failure-linked escalation of resilience has less direct rationale in Element Weaver's free experimentation. [S03-12](#s03-12) |
| **Vampire Survivors.** The developer describes minimal controls, horde destruction and large power gains within a survival run. | Low input complexity can coexist with visible escalation. Try matchable kit and positional/reaction opportunities first. Build selection and run rewards change the motivation being measured and belong in a separate variant. [S03-13](#s03-13) |
| **Left 4 Dead.** Booth documents a director that alternates population peaks and relaxation. Its stated pacing role changes frequency and preserves amplitude in this model. | Prototype a predictable build-up, peak and release within the same elemental rules. Start with authored or seeded pacing. Valve's co-op horror intensity estimator and intervals are specific to its game. [S03-14](#s03-14) |

## 7. Successful patterns

- **DOCUMENTED → INFERENCE.** A resilient baseline gives players more time to see and try things. Offer clean warnings, a retreat lane and a fast local reset. Try extending warning time or lowering overlapping attack commitments before lowering density. [S03-09](#s03-09) · [S03-11](#s03-11) · [S03-12](#s03-12).
- **INFERENCE.** Maintain action rhythm by giving every ordinary cast readable contact, a concrete enemy response and a next decision. Use quick recovery or room to reposition after mistakes. Teach opportunities by enemy and environment behavior, with no recipe disclosure.
- **INFERENCE.** Change a tactical question between beats. Change enemy approach geometry, whether a field can remain useful into the next beat, or whether an environmental source can be reached from a safe angle. Prefer changing one dominant demand at a time in early encounters.
- **DOCUMENTED → INFERENCE.** Keep peak and respite in the same session. After a big clear, leave a brief opening to examine a product, move, voluntarily restart or leave. Daily timing and escalating rewards are unnecessary to this loop. [S03-14](#s03-14) · [S03-08](#s03-08).

## 8. Failure modes and complaints

| Signal | Potential cause and corrective experiment |
| --- | --- |
| **EVIDENCE / COMMUNITY.** In the L4D2 study, participant feedback described enemy-free play as repetitive and overload as frustrating. Some found enjoyable moments even in overload. | Preserve real choices and visible combat. Compare a low-threat populated arena with overlapped threats at the same crowd size, then measure affect and enjoyment separately. [S03-03](#s03-03) |
| **COMMUNITY.** One Hades early-access poster feared trying an assist in case it affected their save. Others disputed whether chasing gems felt grindy. | Show what changes when an assist is used and make reversal easy. Test whether the normal route earns capabilities without repetitive detours. These posts suggest things to check, with no estimate of prevalence. [S03-15](#s03-15) |
| **HYPOTHESIS.** Players hold one action forever because every formation collapses equally well. | Keep the ordinary route viable and vary angles, displacement opportunities, escape routes and enemy group roles. Compare voluntary use of Control and Manipulate at similar clear times. |
| **HYPOTHESIS.** Loud and bright confirmations overshadow threats, or successive big kills feel identical. | Keep consistent semantic cues, reduce concurrent duplicate feedback, and vary presentation intensity with actual gameplay outcome. Repeat the same seed on iPad before comparing new effects. |
| **HYPOTHESIS.** Players cannot reproduce discoveries or believe the game is counteracting their setup. | Check stable reaction conditions, replay inputs and policy settings, and inspect whether a new encounter actually posed a different spatial question. Avoid invisible HP, damage or reaction changes after good play. |
| **HYPOTHESIS.** A high optional reward or early rare drop makes ordinary play feel like wasted time. | Record why the player chose the challenge. Remove progression advantages from the comparison and ask whether the variant still attracts them. |

## 9. Alternatives

| Alternative | Fit and cost |
| --- | --- |
| One fixed authored pressure level | Smallest QA and tuning surface. Positioning and self-directed experiments can still vary. Different touch comfort and threat tolerance may expose early barriers. |
| Stable default plus a disclosed, selectable pressure variant or assist | Tests whether players value distinct demands with predictable rules. Requires clear labels, access to the same core toys, and some extra tuning. Recommended prototype. |
| Seeded director choosing among approved beats from encounter state | Can sustain variation and relief over time. Needs deterministic state, field persistence tests and authored constraints. Worth exploring after R4/R8 demonstrate a simpler pacing cadence. |
| Performance-driven dynamic adjustments | Might help where fixed settings miss important differences. Adds metric calibration, accidental response to exploration and replay/QA burden. Disclosed opt-in future test only if a demonstrated gap remains. |
| Long gear/stat climb before reliable combat | Makes power comparison straightforward but conflicts with the approved capable start and no mandatory stat farming. |

## 10. Trade-offs

| Tension | Prototype balance |
| --- | --- |
| Forgiving vs predictable | Preserve consequences for bad positioning, with a generous warning and local recovery. A reliable dodge or safe movement lane should be enough to survive a first mistake. |
| Clear vs expressive | A simple Strike/Dodge route can clear using ordinary casting time. Control or Manipulate buys a qualitatively different or larger payoff at a similar input cadence. |
| Stable expectations vs novelty | Keep mechanics and warning grammar stable. Change opportunities through formation, space, source and behavior. Preserve the exact seed when testing execution and let the player choose variety when exploring. |
| Spectacle vs comfort | Keep hit and threat signals distinct. Peak feedback can be richer without dominating every cast. Offer sensory controls independently of pressure. |
| Repeatability vs replay choice | Offer both same setup and another encounter. Stop cleanly, using a clear boundary and easy resume/restart where feasible. Interruption policy needs testing on device. |

## 11. Recommended direction

Start the player capable. Teach Strike and Dodge in a short populated encounter where the first hit visibly matters. Introduce Control and Manipulate with space and time to explore. Put an accessible source and a regrouping enemy lane in the next beat. Once players have agency over outcomes, use authored or seeded variation to invite a different decision. Retain an ordinary casting solution even when the creative route is spectacular.

Set default pressure through warning time, attacking concurrency, approach geometry, checkpoint setback and clear escape space. Begin with a fixed profile and one clearly described optional harder variant. Test one assist for the barrier that emerges first. If long reaction windows solve the problem, a broader adjustment system can wait. Let the encounter display what changed before entry, with no exclusive progression reward linked to choosing pressure.

## 12. Scenarios

The concepts below illustrate playtest situations and use placeholder products and enemy behaviors.

| Time | Situation | What the player can do | What it tests |
| --- | --- | --- | --- |
| 0–25 s | A cluster approaches through one open lane. Its lead attacker visibly winds up. | Strike promptly scatters the front. The player dodges or steps into the open side. A late dodge permits recovery and another cast. | Immediate capability, clear cause and effect, room for a first mistake. |
| 25–55 s | A group gathers alongside an environmental water source, with time to observe it. | Repeat basic casts or set up a spatial interaction and shift a persistent product onto the regrouping path. | A larger result can come from noticing the opportunity and reusing a stable rule. |
| 55–85 s | Two entrances feed enemies through different parts of the same arena. One lane advances while the other is recovering. | Use the same casts and dodge rhythm, but move to cross the waves or carry a field from the first lane into the second. | Encounter variety through positioning. Returning to the first seed can demonstrate learned mastery. |
| Optional replay | A challenge variant announces two synchronized pressure beats and retains an escape lane. | Choose the variant, repeat the original seed, try a different discipline pair when available or leave. | Whether optional pressure is intrinsically attractive and reversible. |

## 13. Architecture

- **Rust** owns encounter phase, seeded placement/order, enemy attack eligibility, advance/recovery conditions, reset state and the consequences of every cast. Validate profiles in data packs and bound any active threat allocation independently of enemy count. Preserve element binding and effects through swaps.
- **Replay** records pack/config identity, encounter seed, initial authoritative state or entry point, commands and any setting changes affecting outcomes. Replay the causal input stream at fixed ticks. Choose gameplay-affecting variants at an explicit encounter boundary and record the choice. Future adaptive decisions must derive deterministically from recorded state and validated policy.
- **Godot** owns touch, warnings and confirmations rendered from semantic events. Presentation can group low-priority feedback, preserve a separate threat and player-damage channel, and apply player sensory preferences without changing Rust decisions. Evaluate touch pressure with R7 and peak readability with R11.
- **Local playtest capture** pairs replay metadata with aggregate measures and a voluntary stopping reason. Record combat access explicitly in reward-free conditions so a disabled reward system cannot remove the test kit or reaction opportunity.

## 14. Milestones

| Milestone | Proposed validation |
| --- | --- |
| M4 | A short seeded horde encounter, basic cast response, a clear escape lane, staggered threats and local reset. Compare crowd density against attacking overlap with placeholders. |
| M5 | Present one reproducible interaction and one interactive product with a clear larger payoff. Compare ordinary clear and creative clear with the same base kit. |
| M6 | Confirm switch continuity and that provisional pairs offer more than one viable strategy at similar touch demand. Coordinate comparative capacity with R5/R7. |
| M6.5 | Run the approved reward-free playtest on physical iPad and apply the proposed protocol below. Check comfort, fair recovery, replay intent and technical performance separately. |
| M7 / M10 | Validate the 300-active/60 FPS target and 500-enemy characterization with actual encounter/VFX workloads. Transfer opportunity variety and opt-in pressure to survival after the vertical slice. Coordinate full environment and sandbox dependencies. |

## 15. Experiments

Start with an illustrative 6–10 casual action players for formative iPad sessions, covering different touch familiarity and fatigue preferences. Counterbalance order, hold hardware, controls and polish fixed within comparisons, and reuse seeds where appropriate. Measure excitement, comfort, perceived power, control, reason for stopping and desire to continue separately. Repeat across sessions where novelty is a confound.

| Experiment | Manipulation and control | Success signal and major confound |
| --- | --- | --- |
| R03-E01 Pressure vs density | Same arena, enemy mix, size, health and feedback. Change warning overlap and attack concurrency. Then compare density while holding concurrency. | The player can see and explain hits taken. Higher density preserves excitement without necessarily raising reported stress. Changing spawn cadence may change time-on-task. |
| R03-E02 Power through choices | Same kit, seed and action budget. Compare familiar-cast-first and opportunity-first groups using one persistent source/product and matched seeds. Use separate first-exposure cohorts where discovering a rule would carry over. Repeat the first seed after discovery as a separate transfer measure. | Players reproduce an improved outcome and explain what their move changed, with no increase in rapid switching or touch frustration. Practice/order and novelty can explain gains. |
| R03-E03 Repetition | Compare repeated geometry vs varied formation at equal enemy/threat budgets, crossed with a fixed-vs-contrasted presentation treatment. | Tactical variance changes choices while selective spectacle remains distinct late in play. Check telegraph misses and frame pacing, which can explain lower enjoyment. |
| R03-E04 Failure/pressure | Compare fast local restart with a longer restart, then normal profile and one disclosed harder option. Keep abilities ready and rewards equivalent. | Participants identify fair failure and retry willingly. Some seek extra challenge by choice. Separate restart friction from intolerance of pressure. |
| R03-E05 Reward-free replay | Same familiarized kit, seeds, manipulation, discoveries and retry in both variants. Disable currency, XP, gear drops, unlocks, achievements, journal reward prompts and run-progression incentives in the control. End the required task and offer an unpressured choice of stop, replay the same encounter, pick a new encounter or experiment. Also offer a delayed optional return without new rewards or pressure. | Record choice, what the player tries, self-reported reasons, whether stopping reflected satisfaction or friction, and delayed return separately from duration. Use equal compensation and privacy for stop/continue choices. Novelty, testing courtesy and real-world time constraints can affect results. |

**Proposed formative criterion for M6.5.** With a first cohort of eight, aim for at least five participants to choose extra reward-free play and at least three to intentionally try a distinct tactic or recreate a discovery. Log exact counts, individual stopping reasons, comprehension and delayed return. Treat repeated pain, obscured telegraphs or inability to explain an outcome as follow-up blockers regardless of counts. Set the recruitment, exposure, comparison rules and acceptance criterion before data collection. These counts are a reviewable starting point, not population estimates or an accepted threshold.

## 16. Dependencies

- **R4 and R8.** Separate density, danger and pressure changes. Use variety, voluntary entry and clean stopping boundaries in encounter and survival design.
- **R5 and R6.** Define what base competence means per discipline. Make growth change available actions and choices, preserve useful starting abilities, and test ordinary progression without a farm route.
- **R7 and R11.** Disentangle touch fatigue, sensory load and perceived threat. Preserve clear telegraphs in spectacle and measure physical iPad performance.
- **R9 and R10.** Give useful environmental sources room to be discovered. Ensure autonomous companions create or preserve opportunities without stealing credit for a player's setup or increasing default attention demand.

## 17. Recommended decisions

Every proposal below awaits design/owner review and later authorized validation. R1-A08 already approves M6.5 reward-free replay testing.

| ID and status | Direction and rationale | Alternative and evidence | Confidence, dependencies and impact | Approval |
| --- | --- | --- | --- | --- |
| R03-D01 · PROVISIONAL | Tune default by warning duration, overlap, escape lanes and local setback. Preserve satisfying crowds and agency. | Single pressure slider or globally reduced density. S03-03, S03-09, S03-11, S03-14. | Medium. R4/R7/R8, M4 first. Shapes attack concurrency and reset design. | Pending |
| R03-D02 · PROVISIONAL | Express mastery by geometry, order and reaction reuse at comparable input cadence. Keep a capable normal clear. | Stat escalation or stricter timing. S03-01, S03-13, R1-A02/03 and R2-D02–D04. | Medium. R4–R7 and R9, M5–M6.5. Affects opportunities and behavioral upgrades. | Pending |
| R03-D03 · PROTOTYPE AND COMPARE | Compare a stable default with one described optional pressure variant and test targeted assist where needed. Protect ordinary progression access. | One profile, many profiles or failure-triggered relief. S03-06, S03-09, S03-11, S03-12, S03-15. | Medium. R4/R7/R8, M4–M6.5. Adds a small authored and replayed variant. | Pending |
| R03-D04 · AVOID | Avoid hidden performance-based HP, damage and reaction-rule changes. Evaluate simple pacing first and revisit disclosed adaptation only for a documented gap. | Performance-driven DDA or hand-authored progression alone. S03-06, S03-07, S03-14. | Medium for the project fit. R4/R8 and determinism tests if revisited. Limits tuning, unexplained changes and state scope. | Pending |
| R03-D05 · PROVISIONAL | Measure voluntary reward-free replay with equal kit access, reasons for play and an optional delayed return. Leave advancement, calendar and forced progression incentives out of the control. | Measure runtime or unlock-conditioned replay alone. S03-02, S03-04, S03-08 and R1-A08. | High for the protocol rationale, low for any numerical target before a pilot. R6/R8 and M6.5. Defines conditions and evaluation. | Protocol pending, gate approved |

## 18. Uncertainties

- How much warning overlap can casual players comfortably read on iPad? Touch comfort, prior action experience and sensory preference may set different limits.
- Does one longer easy-cast beat increase curiosity or encourage a dominant held action? How soon should the game supply an environmental opportunity?
- Can occasional extraordinary displays preserve their impact after repeated visits and retain telegraph visibility? Which channels carry the effect at reduced sensory settings?
- Does a fast restart reduce stress sufficiently, or do some players need a recovery or pause option during combat?
- What fraction of later replay reflects fresh curiosity, existing knowledge the player wants to exercise, or testing novelty? The formative study can surface mechanisms and concerns, with more exposure needed to estimate durability.

## 19. Owner questions

1. When a normal encounter overwhelms the player, which feel should lead the prototype: a quick same-encounter retry, a recoverable retreat, or a survivable return to play within the encounter?
2. Should optional pressure be chosen once for a session or at clearly marked encounters, even when sessions vary in length?
3. What should the owner weigh most at M6.5 if results differ across participants: desire to keep casting, deliberately recreating a discovery, or voluntarily coming back another day?

## 20. References

Accessed 2026-11-29. Session R3 unless additional sessions are listed.

| ID | Title, author, publication | Category and sessions | Verified claims and limitations |
| --- | --- | --- | --- |
| <a id="s03-01"></a>S03-01 | The Motivational Pull of Video Games: A Self-Determination Theory Approach. Richard M. Ryan, C. Scott Rigby, Andrew Przybylski, 2006. | EVIDENCE · R3, R6 | Opened primary paper. Autonomy, competence and enjoyment associations across several game studies. Multiplayer fourth sample. No direct iPad or progression test. [Paper](https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf) |
| <a id="s03-02"></a>S03-02 | Having to versus Wanting to Play: Background and Consequences of Harmonious versus Obsessive Engagement in Video Games. Andrew K. Przybylski, Netta Weinstein, Richard M. Ryan, C. Scott Rigby, 2009. | EVIDENCE · R3, R6, R8 | Opened primary paper. Differing correlates of harmonious and obsessive play and time played. Self-report and observational relationships. [Paper](https://selfdeterminationtheory.org/SDT/documents/PrzybylskiWeinsteinRyan%26Rigby2009_CPB.pdf) |
| <a id="s03-03"></a>S03-03 | Operationalising and Evaluating Sub-Optimal and Optimal Play Experiences through Challenge-Skill Manipulation. Madison Klarkowski, Daniel Johnson, Peta Wyeth, Mitchell McEwan, Cody Phillips, Simon Smith, 2016. | EVIDENCE · R3, R4 | Opened paper. Medium challenge scored higher for several outcomes and low challenge produced less negative affect. Small, experienced sample, and low challenge removed combat. Participant complaints reported in discussion. [Paper](https://www.cs.mcgill.ca/~jeromew/data/COMP766/CHI2016/p5583-klarkowski.pdf) |
| <a id="s03-04"></a>S03-04 | Difficulty-skill balance does not affect engagement and enjoyment: a pre-registered study using artificial intelligence-controlled difficulty. Joe Cutting, Sebastian Deterding, Simon Demediuk, Nick Sephton, 2023. | EVIDENCE · R3, R8 | Opened full paper. No significant effect of objective win-margin manipulation on enjoyment or voluntary replay in this sample of 311. Competitive tactical task, with outcome margin as the balance measure. [Paper](https://pmc.ncbi.nlm.nih.gov/articles/PMC9890114/) |
| <a id="s03-05"></a>S03-05 | Habituation Revisited: An Updated and Revised Description of the Behavioral Characteristics of Habituation. Catharine H. Rankin and colleagues, 2009. | EVIDENCE · R3, R11 | Opened consensus synthesis. Repetition-linked response decrease, stimulus specificity and recovery after a pause. General behavioral phenomenon, with no test of game effects. [Paper](https://pmc.ncbi.nlm.nih.gov/articles/PMC2754195/) |
| <a id="s03-06"></a>S03-06 | Player experience and deceptive expectations of difficulty adaptation in digital games. Alena Denisova and Paul Cairns, journal issue 2019, online 2018. | EVIDENCE · R3, R8 | Opened authors' full paper. Information and adaptation made independent contributions to immersion in two studies. The games and outcome measure differ from this project. [Paper](https://www-users.york.ac.uk/paul.cairns/pubs/Denisova_EntCom19.pdf) |
| <a id="s03-07"></a>S03-07 | AI for Dynamic Difficulty Adjustment in Games. Robin Hunicke and Vernell Chapman, 2004. | DOCUMENTED · R3, R8 | Opened full technical paper. The Hamlet prototype observes predefined signals and changes inventories. Prototype design, with limited transfer to elemental action. [Paper](https://users.cs.northwestern.edu/~hunicke/pubs/Hamlet.pdf) |
| <a id="s03-08"></a>S03-08 | Dark Patterns in the Design of Games. José P. Zagal, Staffan Björk, Chris Lewis, 2013. | EVIDENCE · R3, R6, R8 | Opened original conference paper. Design analysis of coerced time investment, grinding and appointments. Taxonomy and examples, without a causal effect size. [Paper](https://www.fdg2013.org/program/papers/paper06_zagal_etal.pdf) |
| <a id="s03-09"></a>S03-09 | Gameplay Tips: Kirby and the Forgotten Land. Nintendo, undated. | DOCUMENTED · R3 | Opened official player guide. Reversible Spring-Breeze/Wild choice changes health, difficulty and Star Coin availability. Promotional guidance supplies no outcome measurements. [Guide](https://play.nintendo.com/news-tips/tips-tricks/kirby-and-forgotten-land-gameplay-tips/) |
| <a id="s03-10"></a>S03-10 | Ask the Developer Vol. 4: Kirby and the Forgotten Land, Part 4. Nintendo, 2022-03-24. | DOCUMENTED · R3, R6 | Opened official developer interview translation. Intent and examples for difficulty, completion and ability evolution. Developer account. [Interview](https://www.nintendo.com/en-ca/whatsnew/ask-the-developer-vol-4-kirby-and-the-forgotten-land-part-4/) |
| <a id="s03-11"></a>S03-11 | Out Now: Bastion for iPad! Greg Kasavin, Supergiant Games, 2012-08-29, updated 2012-11-14. | DOCUMENTED · R3, R7 | Opened official release FAQ. Default and classic controls, Infinite Lives and harder Shrine system. Historical port description. [FAQ](https://www.supergiantgames.com/blog/out-now-bastion-for-ipad/) |
| <a id="s03-12"></a>S03-12 | Hades FAQ. Supergiant Games, 2018-12-07, since updated. | DOCUMENTED · R3, R6, R8 | Opened developer FAQ. God Mode resilience grows with death, alongside separate Hell Mode and Pact. No comparative outcome data. [FAQ](https://www.supergiantgames.com/blog/hades-faq/) |
| <a id="s03-13"></a>S03-13 | Vampire Survivors on Steam. poncle, game release 2022-10-20, listing maintained. | DOCUMENTED · R3, R4, R8 | Opened developer's listing. Minimal gameplay, time survival, monster density and choices that accelerate power. Store description, without causal evidence or direct playtest. [Store page](https://store.steampowered.com/app/1794680/Vampire_Survivors/) |
| <a id="s03-14"></a>S03-14 | The AI Systems of Left 4 Dead. Michael Booth, Valve, 2009. | DOCUMENTED · R3, R4, R8 | Opened original slide deck. Population frequency, intensity estimation, peak and relax phases. Co-op horror context. [Slides](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) |
| <a id="s03-15"></a>S03-15 | God mode? Clovis and replies, Hades Steam Discussions, 2020-01-29–31. | COMMUNITY · R3, R6 | Observed first-hand player comments about assist uncertainty and divergent grind perceptions, plus a tagged developer reply. Small self-selected early-access thread. [Discussion](https://steamcommunity.com/app/1145360/discussions/0/1744517765719716844/) |
