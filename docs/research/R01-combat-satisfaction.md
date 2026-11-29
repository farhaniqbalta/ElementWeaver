# R1 — Element Weaver: Combat Satisfaction, Game Feel & Player Engagement

**Date:** 29 November 2026  
**Status:** Owner-approved design direction; research consolidated  
**Phase:** Post-M3b design research  
**Implementation:** On hold; this document does not authorize M4 or repository changes.

> This document consolidates the R1 research report and subsequent owner design review. Approved decisions are distinguished from designer recommendations, research findings, hypotheses, and unresolved mechanics. It is a consolidated export rather than a verbatim transcript.

## 1. Executive summary

Element Weaver should be a relaxing, accessible elemental action game with continuous, responsive combat and player-driven bursts of extraordinary magical destruction. Its strongest proposed identity is a magical destruction sandbox combined with fluid hack-and-slash combat, rather than a conventional action roguelike with elemental-themed abilities.

The player should begin capable and become extraordinary through experimentation, improved understanding, and expanded magical capabilities. Ordinary casting and horde destruction must be enjoyable independently of permanent progression. Creative depth should reside primarily in what magic can accomplish, not in how difficult the controls are to operate.

Four design pillars:

- **Destructive power:** immediately satisfying magic that can grow into extraordinary battlefield destruction.
- **Effortless flow:** responsive movement and casting with minimal physical and cognitive friction.
- **Emergent creativity:** distinct elemental behaviors and interactions that offer opportunities for discovery.
- **Relaxed engagement:** excitement without excessive stress, compulsory grinding, or manipulative retention systems.

The core design target is high excitement with low execution stress. More effects, more difficulty, or more content do not automatically create more enjoyment.

## 2. Owner-approved decisions — authoritative R1 baseline

| ID | Design area | Approved decision | Status |
|---|---|---|---|
| R1-A01 | Primary combat rhythm | Continuous flow with emergent magical payoffs | Approved |
| R1-A02 | Starting power | Capable → extraordinary | Approved |
| R1-A03 | Primary skill expression | Positioning, dodging and magical creativity | Approved |
| R1-A04 | Basic casting restrictions | No mana or element depletion; selective action restrictions | Approved |
| R1-A05 | Basic attack repetition | Prototype hold-to-repeat with manual intention | Approved for comparison, not final controls |
| R1-A06 | Spectacle philosophy | Satisfying baseline with extraordinary peaks | Approved |
| R1-A07 | Element identity | Distinct behavior with consistent controls | Approved |
| R1-A08 | Vertical slice validation | Require reward-free combat replayability testing | Approved |

All eight owner decisions are compatible at the creative-vision level. No conflict blocks R1 closure. Their detailed mechanical realization remains provisional.

### 2.1 Design priorities

- Player agency over automation.
- Creative depth over execution complexity.
- Combat enjoyment over progression dependency.
- Meaningful consequences over excessive visual effects.
- Continuous activity over forced waiting.
- Relaxation without boredom.
- Responsive gameplay over cinematic restrictions.

### 2.2 Intended combat loop

```mermaid
flowchart LR
    A[Move and cast] --> B[Notice an elemental opportunity]
    B --> C[Combine or manipulate magic]
    C --> D[Extraordinary destructive payoff]
    D --> E[Reposition]
    E --> A
    B -->|Skip combination| A
```

Ordinary combat must remain satisfying even when players decline an opportunity to combine magic. Setup should often arise from normal casting, not require a separate mandatory preparation phase.

## 3. Research foundations and implications

### 3.1 Evidence classification

| Category | Interpretation |
|---|---|
| Research evidence | Academic or empirical findings |
| Developer practice | Documented developer decisions or demonstrations |
| Game observation | Identifiable mechanics of existing games |
| Community evidence | Qualitative player opinions; not population estimates |
| Design inference | Application of those findings to Element Weaver |
| Hypothesis | Unvalidated proposal requiring playtesting |

### 3.2 Key findings

| Finding | Implication | Evidence / caveat |
|---|---|---|
| Game feel includes physicality, amplification and support. | Tune movement and input alongside sensory effects. | [Designing Game Feel: A Survey](https://doi.org/10.1109/TG.2021.3072241). |
| Both insufficient and excessive audiovisual feedback can be detrimental. | Use a satisfying baseline and meaningful peaks. | [The Effects of Juiciness in an Action RPG](https://doi.org/10.1016/j.entcom.2020.100359); R1 reported an experiment with 3,018 participants. Results are context-dependent. |
| Impact feel depends on coordinated feedback, including hitstop, sound and camera behavior. | Prioritize coherent, directional feedback rather than raw intensity. | [What Features Influence Impact Feel?](https://ieeexplore.ieee.org/abstract/document/10017782); does not establish universal timings. |
| Input delay can reduce performance and enjoyment. | Measure responsiveness separately from intentional action windup. | [The Effects of Latency and In-Game Perspective](https://vali.de/publikation/halbhuber2023a/). |
| Autonomy and competence support enjoyment. | Enable deliberate choices and reliable execution. | [The Motivational Pull of Video Games](https://doi.org/10.1007/s11031-006-9051-8). |
| Difficulty-skill balance is not a universally sufficient explanation of engagement. | Do not assume relentless difficulty is needed to sustain interest. | [Difficulty-skill Balance Does Not Affect Engagement and Enjoyment](https://pmc.ncbi.nlm.nih.gov/articles/PMC9890114/); one experimental context. |
| Exploration can be driven by discoveries that expand future possibilities. | Design reusable magical interactions rather than only collectible recipes. | [Empowerment Contributes to Exploration Behaviour](https://www.nature.com/articles/s41562-023-01661-2). |
| Touch target size and movement affect physical effort. | Prototype repeated-input ergonomics on the physical iPad. | [Thumb Movements on Smartphone Touch Screen](https://pubmed.ncbi.nlm.nih.gov/24707989/); smartphone findings do not directly establish iPad layout. |

### 3.3 Design interpretation

Game feel cannot be outsourced to VFX or production art. Predictable input, motion, timing, enemy reactions and coherent consequences provide the foundation for sensory satisfaction.

Two kinds of challenge should be distinguished:

- **Execution challenge:** surviving or performing an intended action.
- **Creative challenge:** finding more interesting, powerful or elegant ways to solve a combat situation.

Keep ordinary execution forgiving while allowing creative challenge to grow. This is a designer recommendation consistent with the owner's approved skill-expression direction, not an experimentally established difficulty model.

## 4. Comparative game analysis

The following comparisons are qualitative design interpretations, not controlled measurements or rankings of commercial quality.

| Reference | Relevant strengths | Adopt or adapt | Avoid or investigate |
|---|---|---|---|
| Alien Shooter / Alien Shooter 2 | Horde density, overwhelming attacks, visible aftermath | Mass destruction, expressive enemy reactions | Dependence on equipment statistics |
| Vampire Survivors | Accessible controls, large-scale escalation | Low execution effort, dramatic power growth | Passive combat, visual clutter, dominant strategies |
| Hades | Responsive actions, transitions, positioning, accessibility | Fluid transitions, clear feedback, forgiving options | Requiring repeated failure as a condition of progression |
| Wizard of Legend | Active elemental combat and rapid spell chains | Distinct magical actions and fluent chaining | Demanding fighting-game execution |
| Archero | Simple mobile inputs, movement-oriented decisions | Reduced repeated input, positioning | Mandatory stationary casting, grind and monetization pressure |
| Magicka / Magicka 2 | Dynamic spell composition | Consistent elemental vocabulary and varied results | Complicated sequences and excessively punitive experiments |
| Noita | Emergent interactions and knowledge-based power | Reusable rules and discoveries | Full material simulation and harsh punishment as defaults |
| Magicraft | Spell modifiers and extreme combinations | Qualitative changes to spell behavior | Unbounded effects and dependence on specific equipment |
| Breath of Fire IV | Distinct spells produced by combining familiar magic | Surprise and discovery through combination | Treating fixed recipe lists as the only source of depth |
| Dynasty Warriors | Crowd displacement and overwhelming force | Readable scale and visible crowd transformation | Equating enemy count alone with satisfaction |
| Diablo III | Visceral impact and responsive combat | Coordinated control, technical art and destruction feedback | Assuming progression alone sustains combat |

Community discussions considered in R1 suggested concerns about repetitive grinding in mobile action games, late-game visual clutter, punitive experimentation, and extreme spell-combination performance. These are qualitative signals, not representative survey results.

The reference synthesis is: Alien Shooter destruction + Hades responsiveness + Archero accessibility + Vampire Survivors escalation + Wizard of Legend fluidity + Magicka/Noita/Breath of Fire IV discovery.

## 5. Combat satisfaction framework

The layers below build upon one another.

| Layer | Player experience | Design implication |
|---|---|---|
| 1. Input satisfaction | The game understands me. | Immediate acknowledgement, predictable aiming, buffering and cancellation. |
| 2. Movement satisfaction | I move exactly as intended. | Responsive directional control; avoid unwanted inertia. |
| 3. Casting satisfaction | Using magic feels natural and expressive. | Anticipation, acceleration, release and smooth follow-through. |
| 4. Impact satisfaction | My attack feels powerful. | Synchronized hit reaction, sound, directional force, localized VFX and selective hitstop. |
| 5. Destruction satisfaction | I transformed the battlefield. | Readable defeat, removed threats, displacement and aftermath. |
| 6. Magical payoff | My actions combined into something greater. | Reactions change behavior, coverage or propagation, not only damage. |
| 7. Creative satisfaction | I discovered something extraordinary. | Consistent rules and opportunities for further experimentation. |

Distinguish input-to-acknowledgement, input-to-gameplay activation and input-to-visible-impact latency. A deliberate windup can coexist with immediate acknowledgement. Do not conflate animation timing with technical input lag.

### 5.1 Movement and animation

Designer recommendation: preserve substantially free movement during ordinary casting; use selective commitment for heavier actions where it adds weight and remains predictable. The exact movement modifiers, cancellation windows and animation timings are not approved or finalized.

Animation should connect anticipation, release, impact and follow-through. Use acceleration and contrast rather than relying on uniformly slow animations to communicate power.

## 6. Horde destruction

Satisfaction should derive from visible consequences, not enemy count alone. A compact, readable group destroyed by a well-presented attack may feel more powerful than hundreds of enemies silently disappearing outside the player's attention.

### 6.1 Destruction sequence

1. **Density:** enemies create a visible opportunity.
2. **Preparation/compression:** the player can shape the crowd or battlefield.
3. **Release:** magic delivers a decisive result.
4. **Aftermath:** consequences remain briefly perceptible.
5. **Recognition:** the player appreciates the result and resumes combat.

Not every attack needs this complete sequence. Ordinary attacks should independently provide immediate enjoyment.

### 6.2 Enemy vulnerability and contrast

Designer recommendation: ordinary enemies should be relatively vulnerable, with occasional stronger enemies providing contrast. Simple attacks reliably defeat nearby enemies; creative combinations can transform a larger area or defeat multiple formations. Creative play should be attractive rather than compulsory.

Support distinct forms of destruction: simultaneous impact, directional waves and escalating chain reactions. Preserve authoritative death timing; cosmetic animation must not misrepresent whether an enemy remains dangerous.

Possible bounded aftermath includes displaced formations, lingering fields, scorch marks, debris or fading magical remnants. Permanent corpses and full individual debris physics are not required. Detailed enemy AI, composition and pressure remain R4 topics.

## 7. Combat rhythm alternatives and approved selection

| Criterion | A — Continuous assault | B — Deliberate setup/payoff | C — Continuous flow with emergent payoff |
|---|---|---|---|
| Immediate satisfaction | High | Medium | High |
| Extraordinary peaks | Medium | High | High |
| Expected stress | Low | Medium | Low–medium |
| Touch ergonomics | Excellent | Good | Good–excellent |
| Creative opportunities | Medium | High | High |
| Repetition risk | High | Medium | Potentially lower |
| Complexity | Low | Medium | Higher |
| R1 decision | Reference variant | Reference variant | **Owner-approved direction** |

These assessments are hypotheses, not measured outcomes.

### 7.1 Representative 30-second encounters

| Time | Model A | Model B | Model C |
|---|---|---|---|
| 0–5 s | Cast at approaching horde | Position near a group | Move and cast ordinary magic |
| 5–10 s | Maintain attacks while moving | Establish an elemental field | Leave a field during ordinary combat |
| 10–15 s | Heavy attack at dense group | Gather enemies | Notice interaction opportunity |
| 15–20 s | Continue attacking | Trigger major combination | Trigger reaction while maintaining flow |
| 20–25 s | Dodge and switch | Observe aftermath, reposition | Continue attacking as reaction propagates |
| 25–30 s | Destroy remaining enemies | Begin next setup | Reposition and experiment |

The timeline is illustrative, not a specification of spell timings. Model A risks monotonous optimal actions; Model B risks compulsory preparation and downtime. Model C preserves ordinary enjoyment and optional creative peaks, but requires readable reactions and careful balancing.

## 8. Casting restrictions and touchscreen ergonomics

### 8.1 Resource philosophy

Owner-approved: no mana or element depletion for ordinary casting, with selective action restrictions permissible. Unrestricted resources do not imply unrestricted action timing.

| Mechanism | Designer recommendation |
|---|---|
| Basic attack mana / element depletion | Avoid |
| Ordinary action cadence | Preserve meaningful differences |
| Short situational cooldowns | Prototype where justified |
| Action commitment | Selective, especially for heavy attacks |
| Long mandatory cooldowns | Generally avoid |
| Spatial requirements | Encourage creative positioning |
| Ultimate meter | Compare alternatives |
| Combination opportunities | Encourage through battlefield conditions |

### 8.2 Repeated input

Owner-approved prototype: hold-to-repeat with manual intention. Do not interpret this as approval of final gesture mapping or fully automatic attacks.

| Input mechanism | Expected effort | Agency / recommendation |
|---|---|---|
| Repeated tapping | High over long sessions | High; supported, not mandatory |
| Hold-to-repeat | Low–medium | High; primary prototype |
| Toggle repeat | Low | Potential accessibility option |
| Hold-to-charge | Medium | Situational heavy attacks |
| Fully automatic basic attacks | Very low | Lower agency; optional comparison only |
| Deliberate elemental chaining | Medium | Core creative identity |

### 8.3 Existing gesture conflict

M3b currently uses Strike hold to activate a heavy attack. Hold-to-repeat would compete for the same input. Potential alternatives:

- A: Hold repeats; heavy attack uses a different gesture.
- B: Hold charges heavy; optional repeat toggle for light attacks.
- C: Hold begins with light strikes, then transitions to heavy (risks unintended action).
- D: Preserve current gesture and provide repeat as configurable input mode.

Designer preference is to compare A and D. R7 owns the eventual resolution. Do not reopen M3b or add a button solely on the basis of R1.

## 9. Sustainable engagement and power fantasy

### 9.1 Engagement loops

| Horizon | Loop | Motivation |
|---|---|---|
| Immediate | Cast → hit → destroy | Sensory enjoyment |
| Session | Experiment → discover → refine | Curiosity and creative autonomy |
| Long term | Learn → master → expand capabilities | Knowledge and competence |

The immediate loop must work without the others. Do not equate time played with enjoyment or recommend compulsive retention systems, daily obligations or artificial scarcity.

Repetition is acceptable when actions are intrinsically enjoyable; fatigue arises when action, context and consequences remain unchanged. Vary elemental behavior, spatial formations, reactions, propagation and player-driven choices. Random spawning alone will not solve a dominant-action problem.

### 9.2 Power escalation

**Approved:** capable → extraordinary. A weak start delays the core promise; an overwhelmingly powerful start may eliminate meaningful contrast. The exact curve is unresolved.

| Dimension | Description |
|---|---|
| Numerical power | Damage, range, speed and other statistics |
| Mechanical power | New behaviors and capabilities |
| Knowledge power | Understanding and creative combination of existing capabilities |

Emphasize mechanical and knowledge power while allowing useful numerical tuning. Power can increase within encounters through ordinary casting, field creation, interaction and propagation. An experienced player should ideally achieve more with the same tools without requiring superior equipment.

### 9.3 Discovery and creative depth

A finite number of reusable rules may create more meaningful variety than a large table of predetermined recipes. Position, direction, field shape, density and action order may affect outcomes. Exact elemental rules, recipe visibility, spell definitions and loadout design are outside R1 and must be resolved in later research.

## 10. Preliminary feedback hierarchy

The approved principle is a satisfying baseline with extraordinary peaks. The relative tiers and individual techniques below are designer recommendations requiring calibration.

| Action | Relative tier | Visual / audio | Physical / timing |
|---|---:|---|---|
| Dodge | 1 | Directional trail, short movement accent | Immediate acknowledgement, reliable movement |
| Ordinary Strike | 2 | Distinct release, localized hit, clear impact | Small hit reaction, minimal interruption |
| Control | 2 | Readable area and force direction, spatial sound | Gather/push/pull/restrain; clear onset and duration |
| Manipulate | 2 | Visible transformation, distinct transition sound | Readable changes to field/enemy behavior |
| Heavy Strike | 3 | Strong anticipation and impact shape, heavier transient | Selective hitstop and commitment, directional displacement |
| Elemental reaction | 4 | Recognizable new visual and audio identity | Emphasize causal transformation |
| Mass destruction | 4 | Readable defeats and aggregated audio | Aggregate emphasis; avoid stacking individual pauses |
| Advanced chain reaction | 5 | Clear origin, propagation and escalating audio | Successive consequences with bounded interruption |
| Ultimate | 5 | Exceptional composition, distinctive release | Major battlefield consequence; controlled commitment |

Tiers are illustrative relative emphasis, not numerical settings. Control and Manipulate can be as useful or satisfying as damage-focused actions.

### 10.1 Audio

Possible layers: cast, travel, contact, material response, destruction, reaction and aftermath. Not every action needs all layers. Aggregate simultaneous horde impacts, limit redundant voices and preserve meaningful audio cues. Power should come from composition rather than volume alone.

### 10.2 Hitstop and camera

Use minimal or no hitstop for repeated damage ticks and missed attacks. Compare subtle ordinary-hit emphasis, stronger selective heavy-hit emphasis and aggregated mass-impact feedback. Preserve input buffering and avoid repeated global pauses.

Simulation-affecting hitstop remains authoritative in Rust; presentation-only emphasis may be managed in Godot. Cosmetic settings should not change deterministic gameplay outcomes.

Camera impulses should be directional and bounded. Provide reduced or disabled shake and intense-screen-effect options. Preserve targeting and telegraph readability.

### 10.3 Haptics and accessibility

Do not rely on internal iPad haptics. Use audiovisual feedback as the touchscreen baseline; optional compatible-controller haptics should be capability-detected. See [Apple Core Haptics](https://developer.apple.com/documentation/corehaptics).

Support adjustable sensory effects, readable shapes and motion rather than color alone, and input ergonomics suitable for long sessions. Detailed settings remain open.

### 10.4 Element identity (illustrative, not approved spell design)

| Element | Provisional experiential identity |
|---|---|
| Fire | Expansion, intensity, propagation, explosive release |
| Water | Flow, redirection, continuous force, transformation |
| Earth | Mass, weight, compression, decisive impact |
| Air | Speed, direction, mobility, displacement |

Elements should feel distinct through behavior, motion, shape, sound and consequence while retaining a consistent control vocabulary. The five-slot structure is provisional; R1 does not require every element to implement each slot identically.

## 11. M3b foundation assessment

R1 reviewed the M3b PR description, closure documentation, benchmark and owner playtest. It was not a complete line-by-line code audit or a new physical-device test.

### 11.1 Existing capabilities to preserve

- Standalone deterministic Rust simulation and Godot presentation/input separation.
- Data-defined action phases, hitboxes, movement/lunge, combos, cancellations, buffering and cooldowns.
- Hybrid directional tap assistance and manual aiming override.
- Core-owned hitstop, knockback and gameplay consequences.
- Strike, Control, Manipulate, Dodge and Ultimate as experimental action vocabulary.
- Prototype element switching and placeholder presentation.
- Batched bridge contracts, deterministic replay and automated tests.

No R1 finding requires immediate architectural replacement or reopening M3b.

### 11.2 Recorded M1 iPad Pro benchmark

| Entities | Simulation avg (ms/tick) | Simulation p99 (ms/tick) |
|---:|---:|---:|
| 300 | 0.080 | 0.114 |
| 1,000 | 0.275 | 0.337 |
| 3,000 | 0.630 | 0.823 |
| 10,000 | 2.320 | 2.418 |

The recorded release bouncer benchmark held 120 Hz; 300-entity frame p99 was 8.75 ms in the second run. Median press-to-active latency was 56.9 ms across 196 inputs. A one-off first-launch hitch of roughly 138.6 ms was recorded and did not recur in the second run.

**Limitations:** the benchmark excluded active spell combat and feedback, used short windows, and does not establish sustained thermal performance or a capacity of 10,000 fully animated combat enemies. Press-to-active includes windup and is not touch-to-photon latency. The owner playtest passed the closure gate, but the verdict was tentative and not itemized. Synthetic input registered six simultaneous touches; the owner reported no issues.

### 11.3 Documented limitations

| Limitation | R1 implication |
|---|---|
| Light Strike cannot be drag-re-aimed during its fast windup | Preserve responsiveness; test intent assistance in R7 |
| No evaded/immune feedback event | Future feedback coverage |
| No enemy stagger or hit-reaction animation | Important M4 satisfaction work |
| Feedback layer loops over entities per frame | Bound before horde-scale work |
| Element switching is a prototype | Expand and validate in M5–M6 |
| Feel and balance parameters provisional | Preserve tunability |

### 11.4 Technical direction (proposal only)

```mermaid
flowchart TD
    A[Godot input] --> B[Rust authoritative gameplay]
    B --> C[Batched snapshots and semantic events]
    C --> D[Godot presentation]
```

Rust owns action state, enemy state, field interactions, damage, death and any gameplay-relevant timing. Godot owns rendering, animation, audio, camera and presentation budgets. Future semantic reaction/chain events and event aggregation may be needed. Do not move gameplay authority into Godot.

Maintain separate simulation and presentation budgets. Bound reaction propagation, transparency overdraw, concurrent emitters, sound voices, camera impulses, aftermath lifetime and density. Test sustained workload and thermal behavior on the reference iPad. Lowering visual quality must not reduce magical gameplay power.

## 12. Gameplay experiments and validation plan

These are future experiments, not implementation authorization. Their success criteria are directional and should be operationalized before testing; R1 does not establish universal numerical cutoffs.

| ID | Hypothesis / variants | Controls | Observe and ask | Success / confounds | Earliest useful stage |
|---|---|---|---|---|---|
| E01 Hitstop | None vs selective vs strong | Same actions, enemies, audio and VFX | Impact, interruption, attack frequency, delayed inputs | Stronger impact without control loss; hitstop alters actual cadence and pressure | M3b sandbox, when authorized |
| E02 Movement | Stationary vs slowed vs free casting | Same spell and encounter conditions | Stops, dodges, damage, agency and weight | Less friction without weightlessness; movement changes difficulty | M3b sandbox |
| E03 Repetition | Tap vs hold-repeat vs optional auto | Match maximum cadence and attack behavior | Touch count, unintended actions, fatigue, agency | Lower effort without reduced intention; hand size, experience, gesture conflicts | M3b sandbox / R7 |
| E04 Death pacing | Simultaneous vs wave vs cascade | Match authoritative death and damage timing initially | Attention, follow-up, power and readability | Distinct satisfaction without confusing live/dead states; longer animation bias | M4 |
| E05 Spectacle | Minimal vs balanced vs extreme | Identical simulation and encounter | Targeting errors, replay, frame pacing, comfort | Sustained enjoyment and readable action; novelty/art/audio preference | M4 |
| E06 Starting power | Weak vs capable vs overwhelming | Same enemy types and session structure where possible | Early frustration, time to experiment, perceived growth | Early satisfaction plus meaningful escalation; difficulty differences | M4–M5 |
| E07 Rhythm | Models A/B/C | Equivalent seeds, elements, capacity and presentation | Action distribution, combinations, idle time, stress, replay | Hybrid retains accessibility and improves creative payoffs; learning differences | M5 |
| E08 Identity | Cosmetic differences vs distinct behavior | Comparable damage, control and presentation | Element switching, strategy, recognition | Voluntary switching for meaningful behavior; balance confounds | M5 |
| E09 Reward-free replay | Combat-only vs combat with optional progression/discovery | Same available combat abilities, encounters and power | Voluntary replay, duration, spontaneous experiments, stopping reasons | Meaningful voluntary continuation without permanent unlocks; novelty and test setting | M6.5 |
| E10 Ultimate | Damage-earned vs time-based vs interaction-earned | Same Ultimate, roughly comparable availability | Farming, neglected abilities, excitement | Anticipation without compulsory farming; incentives differ inherently | M5–M6.5 |

### 12.1 Methodology

- Familiarize players with controls before measurement; counterbalance variant order.
- Use equivalent deterministic encounter seeds, then additional seeds to check generalization.
- Include casual action players, not only the owner and developers.
- Compare short exposure and repeated longer sessions. Illustrative starting durations: 3–5 minutes for short comparisons and 15–20 minutes for longer sessions, not scientifically established thresholds.
- Invite optional continuation and delayed replay; do not pressure participants to continue.
- Ask why players continued, stopped, switched abilities or wanted to try something new.

### 12.2 Playtest scorecard

Record separate ratings (e.g., 1–10) for responsiveness, perceived power, relaxation, creative freedom, readability, touch comfort and desire to replay. Do not collapse them into one average that conceals trade-offs.

Example local telemetry: input-to-acknowledgement latency, buffered/rejected commands, touches per minute, action distribution, element switching, distinct reactions, defeats per cast, voluntary replay, frame time/stalls and stopping reason. No individual metric establishes enjoyment.

### 12.3 Approved M6.5 gate

**Would players voluntarily continue casting magic and destroying enemies in a sandbox with nothing permanently available to unlock?**

The vertical slice must test core combat independently of permanent progression rewards. It should demonstrate predictable input, enjoyable ordinary attacks, satisfying destruction, creative interactions, accessible pressure, voluntary replay and stable physical-iPad performance. If the combat-only experience fails, improve it before relying on extra content or progression to retain players.

Exact recruitment, sample size, measurable acceptance thresholds and testing protocol require later specification. Passing a technical benchmark alone is not sufficient.

## 13. Outstanding conflict register

The eight tensions below were identified after the owner review. None blocks R1 closure; all proposed resolutions remain designer recommendations rather than approved mechanical specifications.

| ID | Tension | Priority | Proposed resolution | Resolve during |
|---|---|---|---|---|
| C01 | Unrestricted casting vs variety | High | Different spatial affordances and consequences instead of mandatory mana or cooldowns | Elemental and combat research |
| C02 | Hold-to-repeat vs existing hold-to-heavy | High | Preserve M3b; compare gesture/mode alternatives | R7 |
| C03 | Relaxation vs engagement | High | Vary opportunities and encounters before increasing difficulty | R4 and validation |
| C04 | Capable start vs meaningful escalation | Medium | Grow coverage, control, behaviors and knowledge, not just damage | R6 |
| C05 | Consistent controls vs distinct behavior | High | Shared input vocabulary, distinct elemental implementations; keep slots provisional | Elemental/combat research |
| C06 | Continuous flow vs magical preparation | High | Let ordinary casting establish useful opportunities; make setup actions satisfying | Elemental/combat research |
| C07 | Spectacle vs readability and performance | Medium | Separate gameplay power from presentation budgets | M5, M6.5, M7 |
| C08 | Intrinsic enjoyment vs progression | Medium | Validate combat alone before progression-enhanced engagement | R6, M6.5 |

Additional open questions include the Ultimate activation mechanism, exact movement commitment, hitstop policy, sensory habituation, long-session touch comfort, horde density and how many interactions remain discoverable without extensive instruction.

## 14. Recommendation classification

The following preserves the R1 research recommendations; only the explicit decisions in section 2 are owner-approved as recorded in the review.

### Adopt — recommended design principles

- R1-D01: Combat enjoyable independently of progression.
- R1-D02: Responsiveness over cinematic presentation.
- R1-D03: Manual intention with forgiving execution.
- R1-D04: Relative feedback hierarchy.
- R1-D05: Enemy reactions as fundamental game feel.
- R1-D06: Readability during extraordinary destruction.
- R1-D07: Adjustable sensory feedback and accessibility.
- R1-D08: Avoid mandatory grinding and manipulative retention.
- R1-D09: Gameplay consequences authoritative in Rust.

### Adopt provisionally — original research recommendations

- R1-D10: Continuous flow with emergent payoffs (now approved as R1-A01).
- R1-D11: Capable to extraordinary power (now approved as R1-A02).
- R1-D12: Creative rather than execution-focused challenge (now approved as R1-A03).
- R1-D13: Non-depleting elements (now approved as part of R1-A04).
- R1-D14: Movement-friendly ordinary casting (details unapproved).
- R1-D15: Mechanical and knowledge power escalation (details unapproved).
- R1-D16: Vulnerable ordinary enemies with stronger contrasts (unapproved detailed tuning).
- R1-D17: Distinct elemental behavior and sensory identity (principle approved as R1-A07).

### Prototype and compare

R1-P01 hold-repeat vs heavy gesture; P02 movement commitment; P03 hitstop; P04 defeat sequencing; P05 combat rhythm variants; P06 Ultimate activation; P07 optional auto-attacks; P08 frequency and intensity of extraordinary reactions. The preferred rhythm is approved, but comparisons can validate its realization.

### Avoid as default assumptions

Mandatory ordinary mana, weak starting magic, forced waiting, complex button sequences, excessive camera shake, stacked global hitstop, inflated enemy health as the primary difficulty tool, passive combat, unbounded simulation, compulsory grind, and punitive experimentation.

### Defer

Exact elemental rules and spell taxonomy; final action slots; enemy archetypes and pressure (R4); progression and unlocks (R6); final gestures, layouts and accessibility controls (R7); production art style; roadmap reconciliation after research.

## 15. Roadmap implications — proposed, not a revised roadmap

| Milestone | Intended R1 implication |
|---|---|
| M3b | Preserve the closed experimental foundation; tune only after design decisions and authorized testing. |
| M4 — Enemy/horde foundation | Demonstrate satisfying impacts, displacement, readable deaths and horde destruction with placeholders. |
| M5 — Elemental combat | Demonstrate a small set of meaningful interactions producing outcomes greater than individual actions. |
| M6 — Loadout | Demonstrate creative choices without unnecessary restrictions; element count remains undecided in R1. |
| M6.5 — Vertical slice | Validate intrinsic enjoyment, voluntary replay without progression rewards, accessibility and physical iPad performance. |
| M7 — Large-scale horde combat | Scale a validated experience; include real spells, reactions, animation, audio and thermal workloads. |
| M10 — Endless survival | Sustain engagement through encounter variety and creative escalation rather than health inflation or punishment for stopping. |

No roadmap files should be rewritten solely on the basis of this report. M4 remains on hold pending design research and later authorization.

## 16. Consolidated design charter

Element Weaver is a relaxing, accessible elemental action game focused on satisfying magical combat, extraordinary horde destruction and emergent creativity.

Players begin capable and grow toward extraordinary magical power through experimentation, discovery and mastery. Combat follows a continuous flow; ordinary magic remains satisfying, while the battlefield presents opportunities for exceptional magical reactions. Mastery emphasizes positioning, dodging and creative expression instead of complicated input execution.

Equipped elements do not deplete, and ordinary casting does not require mana. Selective action restrictions are permissible where they improve gameplay. Hold-to-repeat with manual intention must be prototyped and compared. Elements have distinct behaviors but a consistent control vocabulary. Spectacle maintains an enjoyable baseline with extraordinary peaks.

The game must reward curiosity, creativity and personal expression. It encourages players to continue because they enjoy wielding magic, not because they are obligated to collect rewards.

The authoritative Rust gameplay core and Godot presentation boundaries are preserved. All precise spell definitions, action responsibilities, timings, numerical parameters, final gestures and art direction remain subject to subsequent research and validation.

**Core validation question:** Would a player enter the combat sandbox with nothing permanently to unlock and still genuinely want to cast another spell?

## 17. Sources and traceability

### Academic sources referenced in R1

1. [Pichlmair & Johansen — Designing Game Feel: A Survey (2022)](https://doi.org/10.1109/TG.2021.3072241).
2. [The Effects of Juiciness in an Action RPG (2020)](https://doi.org/10.1016/j.entcom.2020.100359).
3. [What Features Influence Impact Feel?](https://ieeexplore.ieee.org/abstract/document/10017782).
4. [Ryan, Rigby & Przybylski — The Motivational Pull of Video Games (2006)](https://doi.org/10.1007/s11031-006-9051-8).
5. [Difficulty-skill Balance Does Not Affect Engagement and Enjoyment (2023)](https://pmc.ncbi.nlm.nih.gov/articles/PMC9890114/).
6. [Empowerment Contributes to Exploration Behaviour (2023)](https://www.nature.com/articles/s41562-023-01661-2).
7. [The Effects of Latency and In-Game Perspective (2023)](https://vali.de/publikation/halbhuber2023a/).
8. [An Ergonomics Study of Thumb Movements on Smartphone Touch Screen (2014)](https://pubmed.ncbi.nlm.nih.gov/24707989/).

### Practitioner sources referenced in R1

- [Jan Willem Nijman — The Art of Screenshake](https://www.youtube.com/watch?v=AJdEqssNZ-U).
- [Blizzard — Giant Toads and Zombie Bears, GDC 2012](https://www.gdcvault.com/play/1015934/Giant-Toads-and-Zombie-Bears).
- [Wyatt Cheng's Diablo III GDC presentation transcript](https://www.purediablo.com/wyatt-chengs-gdc-panel-full-video-transcript).
- [How Archero Scored a Bullseye — Apple developer interview](https://apps.apple.com/mo/ipad/story/id1476782679?l=en-GB).
- [The Making of Vampire Survivors — Noclip](https://www.youtube.com/watch?v=XQVdR8mJrds).
- [Wizard of Legend developer press kit](https://wizardoflegend.com/press/wizard_of_legend/index.html).

### Project sources reviewed in R1

- [ElementWeaver repository](https://github.com/farhaniqbalta/ElementWeaver).
- [PR #5 — M3b: actions, combos, hybrid aim & touch pad](https://github.com/farhaniqbalta/ElementWeaver/pull/5).
- [M3b closure review, pinned commit](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/work/0011-m3b-closure.md).
- [M3b benchmark, pinned commit](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/bench/m3b-actions.md).
- [M3b owner playtest, pinned commit](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/playtests/M3b-2026-11-29.md).
- R1 research brief and owner review decisions in the project conversation, 29 November 2026.

### Limitations

R1 was a targeted research synthesis rather than a systematic literature review or original experiment. Comparative game assessments and design predictions are qualitative. Reference games were not independently playtested as part of R1, and every developer presentation was not watched in full. Community feedback is anecdotal. The original research used selected academic sources, official descriptions and developer material; this export preserves the principal links provided in the report, but does not recreate every transient web citation or UI visualization. External links have not been independently reverified during this export.

The original R1 repository snapshot reported PR #5 as open despite the owner's reported closure/merge; the assessment therefore used the pinned closure commit. This export does not recheck current merge status or benchmark results.

## 18. Closure

- [x] R1 research completed.
- [x] Eight owner design decisions consolidated.
- [x] Remaining conflicts and experimental questions recorded.
- [x] Subsequent research and validation boundaries identified.
- [x] No blocking creative-vision conflict identified.
- [ ] Exact mechanical design finalized (outside R1).
- [ ] Gameplay experiments executed (not authorized by R1).
- [ ] Implementation authorized (not authorized by this document).

**R1 closure recommendation:** Close the research/design review and carry the approved baseline forward to the next research session. M3b remains an experimental foundation; M4 remains on hold. No repository modification, implementation or roadmap restructuring has been performed by this export.
