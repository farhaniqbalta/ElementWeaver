# R2 — Element Weaver: Emergent Magic, Elemental Interactions & Spell Discovery

**Date:** 2026-11-29  
**Status:** Research complete; owner design review consolidated; gameplay validation pending.  
**Scope:** Game design and conceptual architecture only.  
**Implementation:** On hold. No repository files or milestones modified. Do not begin M4 or M5 based on this report alone.

This document consolidates the R2 research report (sections 1–24 across the original research and continuation), the owner's ten review decisions, and the subsequent reconciliation. Where the original recommendations differ from the owner's decisions, the final decisions in section 1 take precedence. Examples, numerical playtest targets, proposed architecture refinements, and future element identities are not finalized specifications.

## 1. Final design decisions (authoritative R2 outcome)

| ID | Area | Owner decision / consolidated direction | Status |
|---|---|---|---|
| R2-D01 | Primary magic system | Hybrid: systemic foundation with curated signatures. Owner delegates refinement of the magic system to the designer, emphasizing surprise. | Delegated direction; validate by prototype |
| R2-D02 | Combination method | Spatial interactions between existing effects. | Approved |
| R2-D03 | Reaction products | Selected persistent, interactive products. | Approved |
| R2-D04 | Advanced combinations | Systemic chains plus deliberate manipulation. | Approved |
| R2-D05 | Derived phenomena | Primarily reaction products; optionally playable if justified by independent gameplay identity. | Approved |
| R2-D06 | Loadout | Two elements as provisional standard; compare expanded capacity. | Prototype and compare |
| R2-D07 | Discovery and mystery | Fully hidden rules and recipes. | Approved; discoverability requires validation |
| R2-D08 | Discovery journal | Optional journal recording significant discoveries. | Approved |
| R2-D09 | Manipulation philosophy | Different unrelated action for every element. | Approved; exact meaning and ergonomics to validate |
| R2-D10 | Environment timing | Prototype a narrow subset before M6.5. | Approved |

Owner's additional direction: “Primary magic system I leave out to you, I think surprise element would be good.”

### 1.1 Designer interpretation (not additional owner approvals)

- **Discovery before explanation:** hide rules, recipes, property descriptions and undiscovered possibilities initially, while communicating observable consequences. Basic controls remain accessible. Do not silently substitute proactive hints for the owner's preference for mystery. Whether hints are needed is an experimental question.
- **Elemental individuality:** allow Manipulate to be a substantially different specialized action for each discipline, rather than requiring the same operation across elements. Preserve shared input conventions, responsiveness and player intention where practical. This does not require every Manipulate action to target an existing object or share a fallback. R5 must establish the actual action identity; R7 must validate ergonomics.
- **Surprise without arbitrariness:** select memorable signature outcomes that may be unexpected on first discovery but can be reproduced. Avoid using random outcomes as a substitute for systemic depth or routinely invalidating learned rules.
- Delegation of D01 permits conceptual refinement, not implementation, final schemas or a commitment to a specific proportion of authored versus systemic reactions.

### 1.2 Consolidated creative vision

**Powerful by default. Extraordinary through discovery.**

Element Weaver is a relaxing elemental action game where players wield distinct magical disciplines, destroy large enemy hordes and discover hidden possibilities through natural experimentation. Magic exists in the battlefield, where it can interact, transform and become part of increasingly extraordinary phenomena. Its underlying rules are consistent but initially mysterious. Mastery comes from curiosity and creativity rather than mandatory grinding, complicated inputs or punishing execution requirements.

The defining capability is continuously reshaping previously created magic into new magical opportunities. The game should repeatedly prompt the question: *What would happen if I tried this?*

Six combined R1/R2 pillars:

1. Immediate power — ordinary combat is satisfying without advanced knowledge.
2. Continuous flow — casting, moving, dodging and switching form one coherent combat experience.
3. Magical mystery — unexpected discoveries remain possible.
4. Elemental individuality — disciplines differ mechanically, not just visually.
5. Systemic creativity — interacting phenomena enable player-created techniques.
6. Accessible freedom — simple controls expose a deep possibility space.

## 2. Context, constraints and R1 carry-forward

Element Weaver is a single-player offline top-down elemental action game targeting iPadOS first (M1 iPad Pro). The architecture consists of an authoritative standalone deterministic Rust core and a Godot presentation/input layer. Gameplay packs define actors, actions and elements. The five baseline action slots are Strike, Control, Manipulate, Dodge and Ultimate. Hybrid assisted/manual aiming, buffered inputs, action phases and cancellation windows support combo continuity. Fire, Water, Earth and Air are the initial pack, not a permanent closed enumeration.

Owner preferences include relaxing power fantasy, satisfying magical destruction, large hordes, discovery without external recipe memorization, no mandatory grinding, occasional new-element acquisition, no default enemy elemental resistances, behaviour-changing upgrades, open arenas, optional companions, and priority sandbox/endless-survival modes. Narrative is secondary. Breath of Fire IV is an important emotional reference for discovering combined skills.

### Approved R1 decisions

| Area | Approved direction | R2 implication |
|---|---|---|
| Combat rhythm | Continuous flow with emergent magical payoffs | Combine magic through ordinary combat. |
| Starting power | Capable → extraordinary | Basic magic is satisfying before advanced discoveries. |
| Skill expression | Positioning, dodging and magical creativity | Position and movement affect interactions. |
| Casting restrictions | No mana or element depletion; selective action restrictions | Bound individual effects and powerful actions, not ordinary availability. |
| Basic attack repetition | Prototype hold-to-repeat with manual intention | Accessible repetition without fully automating creativity. |
| Spectacle | Satisfying baseline with extraordinary peaks | Significant transformations generate peaks. |
| Element identity | Distinct behaviour with consistent controls | Unique disciplines; reconcile with R2-D09 at the input level. |
| Vertical slice | Reward-free combat replayability testing | Validate intrinsic enjoyment without unlock incentives. |

Hold-to-repeat is a prototype, not a finalized casting interaction. Avoid complex input sequences, frequent menus, excessive resource management, mandatory companions, exhaustive pair implementation, and unbounded simulation work. Preserve authoritative core/presentation boundaries. Do not finalize element actions, timing, economy, touch layouts, production art, schemas or code in R2.

## 3. Executive summary and evidence approach

The recommended working concept is **Living Magic**: players discover what existing abilities can do, not merely what abilities they can obtain. Create effects, combine them spatially, and influence their subsequent behaviour. A small number of magical capabilities should produce a meaningful diversity of techniques.

Use a bounded hybrid of general property/capability rules, composable behaviours, selected interactive products and authored signature discoveries. Model discrete fields, projectiles, statuses, forces and event-driven transformations rather than full material or fluid simulation. Retain two equipped disciplines provisionally and make other battlefield phenomena accessible through persistent effects, environmental sources, enemies and optional companions.

Evidence classes used throughout R2: published research; documented developer decisions; observable/documented mechanics; recurring qualitative community opinions; designer interpretation; unvalidated hypotheses. A mechanic succeeding in another game does not establish its suitability here. Ratings below are qualitative design judgments, not measured player statistics. Earlier research citations were not all independently reverified at closure; see section 18.

## 4. Comparative reference analysis

### 4.1 Primary games

| Game | Composition model and useful mechanics | Adopt/adapt | Avoid / production risks |
|---|---|---|---|
| Breath of Fire IV | Ordered skill/spell combinations produce enhanced or new attacks; memorable hidden discoveries. | Emotional payoff of discovering a recognizable new technique; advanced combinations. | Turn-based input ordering as the main real-time mechanism; exhaustive recipe authoring; opaque ordering. |
| Magicka / Magicka 2 | Multiple elemental inputs and casting methods yield beams, projectiles, shields, areas and compound effects; ordinary magic not based on mana. Wizard Wars simplified aspects of composition. | Compositional grammar, delivery methods, distinct magical energies. | Large input keyboard, complicated sequences, routine accidental self-destruction, unfriendly touch controls. |
| Noita | Falling-sand material interactions plus modular wands, modifiers, multicasts, triggers and payloads. | Persistent phenomena, context, reusable primitives, unexpected chains. | Per-pixel simulation, punishing experimentation, obscure essential rules, mandatory spell programming. Community/review concerns about opacity and guide dependence are qualitative. |
| Magicraft | Top-down action with modular spell construction, modifiers and unexpected build synergies. | Behaviour-changing effects and extreme power-fantasy peaks. | Unbounded effect multiplication, performance degradation, random build dependencies and mandatory configuration menus. Patch notes report specific combination-related problems and optimizations. |
| Spellbreak | Two elemental gauntlets, spatial combinations, persistent phenomena, interactions across actors, transformations and redirection. | Closest interaction model for Element Weaver; two-element precedent. | Copying multiplayer balance constraints; growing explicit interaction matrix; unclear hit/interaction feedback. |

Breath of Fire IV supplies the emotional discovery target, Spellbreak supplies the spatial interaction reference, Noita and Magicraft supply compositional depth, and Zelda supplies a reference for shared world rules. None alone satisfies all requirements.

### 4.2 Secondary games and inspiration

| Reference | Principle |
|---|---|
| Zelda: Breath of the Wild / Tears of the Kingdom | Multiplicative world rules and recombination of capabilities. |
| Divinity: Original Sin 2 / Baldur's Gate 3 | Battlefield surfaces, environmental states and tactical transformations. |
| Mages of Mystralia | Reusable spell construction modifiers. |
| Path of Exile | Behaviour-changing support components. |
| Nova Drift | Interacting build upgrades. |
| Rift Wizard / Rift Wizard 2 | Composable spell triggers and upgrades. |
| Little Alchemy / Little Alchemy 2 | Curiosity-driven hidden combination discovery. |
| Wizard of Legend | Responsive elemental action combat. |
| Hades / Hades II | Distinct combat identities with shared input grammar. |
| Vampire Survivors / Brotato / Death Must Die / Archero | Accessible horde destruction and escalating power fantasy. |
| Avatar: The Last Airbender / The Legend of Korra | Creative inspiration for elemental manipulation, not gameplay evidence. |

Secondary titles were directional references, not investigated as deeply as the five primary games.

### 4.3 Qualitative comparison

Scores on a 1–5 scale are original R2 designer assessments, not empirical measurements. Accessibility and combat flow are judged relative to Element Weaver's casual action target.

| Game | Emergence | Discovery | Accessibility | Combat flow | Extensibility | Main production risk |
|---|---:|---:|---:|---:|---:|---|
| Breath of Fire IV | 2 | 5 | 4 | 2 | 2 | Authored recipes |
| Magicka | 4 | 5 | 2 | 3 | 4 | Inputs and balancing |
| Noita | 5 | 5 | 2 | 3 | 5 | Simulation and comprehension |
| Magicraft | 5 | 5 | 3 | 4 | 5 | Effect multiplication/performance |
| Spellbreak | 4 | 4 | 4 | 5 | 3 | Interaction matrix growth |
| Zelda: BOTW | 5 | 4 | 4 | 4 | 5 | Broad systemic integration |

### 4.4 Research foundations

- Loewenstein (1994), information-gap theory: recognizing an unknown can motivate curiosity. The owner's full-secrecy preference means observable clues should be investigated before considering explicit hints.
- Ryan, Rigby and Przybylski (2006), self-determination theory applied to games: autonomy and competence are associated with enjoyment; investigate independent discovery and reproduction.
- Hunicke, LeBlanc and Zubek (2004), MDA: judge mechanics by emergent dynamics and intended experiences rather than complexity alone.

These frameworks motivate the experiments, not universal thresholds or proof of a successful Element Weaver design.

## 5. Candidate magic architectures and emergence

| Approach | Emergence | Accessibility | Authoring cost at scale | Touch suitability | Key trade-off |
|---|---|---|---|---|---|
| Fixed spell library | Low | High | High | Excellent | Predictable and polished, limited interaction depth. |
| Recipe-based | Low–medium | High with spatial triggers | High | Good | Memorable authored outcomes, finite catalog. |
| Property-driven | High | Medium | Moderate | Excellent | Generalizable rules, potentially generic outcomes. |
| Modular spell construction | Very high | Low–medium | Moderate–high | Limited during combat | Deep builds, configuration friction. |
| Spatial interaction | High | High with clear feedback | Moderate | Excellent | Context and positioning, readability constraints. |
| Material/force simulation | Very high | Medium | High | Good | Broad interactions, workload complexity. |
| Bounded hybrid | High | High if accessible | Moderate–high | Excellent | Blends systemic reuse with authored surprise, risks exceptions. |

These are not mutually exclusive: spatial interaction is an execution model; property-driven rules are a resolution model.

### Candidate A — Curated recipe-oriented

Overlaps or ordered casts produce specified results; products can be ingredients for authored chains. Two-element loadouts are easy to reason about, but higher-order combinations and new elements add recipe and VFX work. Strengths: control over spectacle, balance and runtime; weakness: finite catalog and poor generalization. Failure mode: a hidden checklist rather than a creative sandbox.

### Candidate B — Pure property-driven emergence

Participants carry capabilities; compatible contact triggers general transformations. A new hot discipline can reuse existing heat/liquid rules. Products retain properties; external sources extend a two-element loadout. Strengths: extensibility, consistency and environmental reuse; weaknesses: ambiguity, testing burden and potentially repetitive outcomes. Failure mode: impressive simulator with emotionally generic results.

### Candidate C — Bounded hybrid (selected direction)

General rules are the foundation; compositional behaviours and curated signatures supply exceptional discoveries. New disciplines inherit compatible interactions and receive only justified signatures. Spatial interactions and products allow chains without a large input grammar. Strengths: memorable discoveries, creative freedom, reusable foundations; weaknesses: higher design discipline, testing, balance and production complexity. Failure mode: a disguised pair table whose exceptions dominate the foundation. The original weighted judgments were hybrid 4.6/5, property-driven 4.1, curated 3.5, modular construction 3.4; these are subjective comparisons, not measured scores. Select pure systemic if prototypes achieve the desired surprise at lower complexity.

### Candidate D — Modular spell construction

Configure spell delivery, triggers and modifiers before combat. Strong build variety but risks relocating creativity into menus. Adopt reusable primitives and behaviour-changing upgrades; defer a player-facing construction interface.

### Emergence and surprise

Distinguish discovering a predefined recipe, general reaction, contextual outcome, compositional behaviour, multi-stage chain, and a player-created battlefield technique. A new technique need not be a named spell. Example: an Earth obstacle can redirect enemies into Fire without a dedicated reaction rule. Good discovery is surprising first, understandable afterward, repeatable under the same conditions, applicable elsewhere and capable of prompting further experiments. Random circumstances may vary; underlying rules should not arbitrarily change.

The delegated hybrid direction has three layers:

1. **Systemic magic:** shared consistent interactions.
2. **Compositional magic:** existing effects interact with movement, forces, surroundings and actors.
3. **Signature mystery:** occasional deliberately authored unexpected outcomes that remain reproducible.

Surprise may arise from reaction, behaviour, context, chain, signature or strategy. Signature exceptions should not routinely invalidate ordinary rules; they need not be obvious before discovery.

## 6. Conceptual framework and element ontology

```mermaid
flowchart TD
  A[Element identity / discipline] --> B[Spell behaviour and delivery]
  B --> C[Spatial phenomena: fields, projectiles, statuses, forces]
  C --> D[General capability and context rules]
  C --> E[Selective signature interactions]
  D --> F[Transformation or gameplay consequence]
  E --> F
  F --> G[Selected interactive reaction products]
  G --> C
  H[Player casting, positioning, switching and unique manipulation] --> C
```

Conceptually: **Spell = element + behaviour + delivery + modifiers**. Subsequent interactions depend on current state and surroundings. This is a design model, not a Rust type hierarchy or schema.

Separate equippable disciplines from magical phenomena, actor statuses and environmental materials. A steam field can participate in reactions without requiring five player action definitions. A discipline is a recognizable set of capabilities, not necessarily a physical substance.

| Concept | Illustrative identity | Potential capability |
|---|---|---|
| Fire | Energy-like | Heat, ignition, expansion |
| Water | Substance-like | Flow, moisture, displacement |
| Earth | Material-like | Mass, barriers, impact |
| Air | Motion/force | Transport, directional movement |
| Ice | Material/state | Cooling, slowing, solidification |
| Lightning | Energy-like | Conductive propagation |
| Metal | Material-like | Mass, conductivity, structures |
| Poison | Substance/status | Contamination, persistence |
| Gravity | Force-like | Attraction, compression, trajectories |
| Light | Energy/conceptual | Illumination, propagation |
| Shadow | Conceptual | Concealment, spatial distortion |
| Steam | Derived phenomenon | Transportable hot vapour |
| Lava | Derived phenomenon | Persistent hot material |

Only the first four are initial disciplines. The others are extensibility examples, not committed content. Derived phenomena may become playable only if independently worthwhile.

Candidate property vocabulary: thermal influence, moisture, combustibility, mass/inertia, mobility, conductivity, dispersion, persistence, solidity and force receptivity. Introduce only properties with concrete gameplay use cases; distinguish numerical values from tags/capabilities. Avoid unnecessary scientific realism.

### Participant-specific interaction semantics

Combined aggregate properties can lose information about which participant causes an effect and which receives it. A rule should conceptually express initiator, recipient, context, eligibility, consequence, consumption and product capabilities. For example, a heat-producing effect acts on a transformable moisture-containing effect under sufficient contact. Some interactions are symmetric; others directional. This is a refinement of M5's existing combined-property model, not a finalized schema.

## 7. Meaningful variety and possibility space

Independent reusable dimensions: delivery (projectile, wave, field, direct area); shape (circle, line, cone, ring); motion (stationary, travelling, orbiting, expanding); persistence; trigger (contact, impact, expiry, manipulation); transformations; force; modifiers (split, bounce, return); context and environmental sources. Add new behaviours when they change decisions, not merely damage or colour.

| Elements | Unordered distinct pairs | Unordered distinct triples | Ordered distinct pairs | Ordered distinct triples |
|---:|---:|---:|---:|---:|
| 4 | 6 | 4 | 12 | 24 |
| 8 | 28 | 56 | 56 | 336 |
| 12 | 66 | 220 | 132 | 1,320 |
| 16 | 120 | 560 | 240 | 3,360 |
| 20 | 190 | 1,140 | 380 | 6,840 |

These counts exclude repeated elements, geometry, states, modifiers and products; they do not imply that any such spells are reachable, distinct or enjoyable. General rules reduce authoring duplication, not all interaction testing and balancing cost. Evaluate four levels: theoretical combinations, reachable combinations, mechanically distinct outcomes, and voluntarily used enjoyable techniques. The last matters most.

A new discipline must add unique capabilities, make existing interactions more interesting, and introduce new decisions. Gravity is a useful hypothetical extensibility test because a force may act across several existing effects; it is not a committed playable element.

### 7.1 Illustrative interaction families and examples

| Example | Reusable primitives/rules | Authored work / player-facing result |
|---|---|---|
| Fire projectile | Projectile, damage | Fire identity and parameters; direct impact. |
| Heat ignites eligible material | Ignition, field, bounded propagation | Material compatibility and feedback; spreading magic. |
| Fire + Water → Steam | Contact, participant-specific transformation, field | Vapour identity and feedback; interactive product. |
| Air moves Fire or Steam | Directional force, movable field | Force compatibility; transport instead of another explosion. |
| Water + Earth | Material transformation, status, field | Candidate slow or deformable zone. |
| Earth funnels enemies into Fire | Collision, pathing, field damage | Obstacle and field behaviours; strategic combination without pair recipe. |
| Concentration or dispersal | Bounded geometry/intensity changes | Candidate coverage/intensity trade-off. |
| Prime and detonate | State-triggered activation | Significant payoff from temporary preparation. |
| Air redirects enemy projectile | Trajectory, ownership transfer | Redirection feedback; defense becomes offense. |
| Fire + Earth volcanic burst | Transformation, impulse, damage | Optional signature rule and distinctive VFX. |
| Companion Water + player Fire | Team attribution and shared rules | Companion behaviour; cooperative transformation. |
| Returning Water projectile | Projectile movement modifier | Return behaviour if not supported; new tactical path. |

Advanced magic need not always increase damage. It can exchange stationary for moving effects, area for concentration, offense for defense, scattered for grouped targets, or immediate for delayed payoff. No named example is a finalized rule or spell.

## 8. Reaction model, consistency and safety

Selected products should remain interactive so pair reactions do not terminate every possibility. Example: Fire and Water create Steam; Air transports it or a hypothetical Gravity force concentrates it. Branching outcomes are preferable to a single upgrade chain.

Four categories: transformation (change state), modification (change existing effect), combination (new phenomenon), activation (trigger prepared effect). Foundational contact reactions may occur automatically; deliberate manipulation should enable player agency in advanced outcomes. Exact division remains a prototype question. Not every reaction must require Manipulate, and not every major chain should run automatically.

Distinguish element availability, effect lifetime, reaction consumption and action restrictions. Consuming a field must not deplete the player's equipped element. Temporary effects can expire and require recasting.

| Rule/safeguard | Conceptual requirement |
|---|---|
| Eligibility | Compatible participant capabilities and context, not mere summed properties. |
| Priority | Explicit rule precedence; signatures selectively override where justified. |
| Consumption | State changes or resource consumption at the effect level; no ordinary mana depletion. |
| Lifetime | Bounded, readable persistence; adequate opportunities for intentional reuse. |
| Lineage | Track descendants across ticks; prevent self-reproducing loops. |
| Contact deduplication | Unchanged overlap must not regenerate the same reaction continuously. |
| Re-trigger cooldown | Permit legitimate later interactions without runaway repetition. |
| Propagation/cascade | Explicit limits and bounded populations; depth alone is insufficient. |
| Workload | Bound candidate generation, filtering, sorting, admission, execution and pending work. |
| Staleness | Revalidate delayed candidates before execution. |
| Ownership | Separate owner, team, contributors, trigger actor, hostility and meter credit where necessary. |
| Simultaneity | Stable deterministic conflict policy; independent candidates should not depend on enumeration order. |
| Agency | Avoid routinely destroying prepared effects unintentionally; feedback distinguishes what changed. |
| Dominant strategies | Different practical profiles, not hard elemental counters or universal damage superiority. |

Invisible safeguards must preserve visible consistency. A legitimate new player action should be able to restart an interaction. No arbitrary numerical cascade, lifetime or queue limits are approved at R2.

## 9. Two-element loadout evaluation

Two equipped elements constrain direct casting, not everything the player can interact with.

| Expansion mechanism | Accessibility/reliability | Direction |
|---|---|---|
| Persistent effects surviving switches/replacement | High | Essential |
| Interactive products | High–medium; reliable if created by player | Essential |
| Environmental sources | High if predictably distributed | Prototype early |
| Enemy-generated effects | Medium, encounter-dependent | Additional opportunities |
| Projectile redirection | Medium, encounter-dependent | Recommended |
| Companions | Potentially accessible but optional | Additional depth, never required |
| Temporary pickups | Medium; random availability can frustrate | Conditional |
| Third element | More direct freedom, more switching complexity | Compare in M6 |
| Contextual modifiers | Medium, potentially reliable | Defer details |

Illustrative example: Fire/Air player casts into an environmental Water source, creating Steam, then moves it with Air through the horde. Another example: persistent fields survive replacement of an equipped element and remain available for later interaction. Neither requires a third equip slot; ordinary enjoyable chains must not depend on rare sources or companions.

Standard combat: two provisionally. Endless survival: evaluate capacity; sandbox: explore more generous configuration while retaining a standard two-element rehearsal mode. The exact acquisition/replacement UX and expanded capacities are not approved. Main risk is practical shallowness if players encounter too few meaningful phenomena, even when theoretical depth is high.

## 10. Discovery, manipulation and accessibility (owner-reconciled)

### 10.1 Discovery

Original research recommendation was to explain capabilities while hiding outcomes. The owner explicitly chose fully hidden rules and recipes. The final design direction respects this choice: no explicit pre-discovery rule or recipe list; communicate ordinary action behaviour and observable consequences. Test whether this creates productive mystery rather than arbitrary trial and error. Contextual hints and explicit recipe variants remain comparison experiments, not approved default UX.

| Information | Final direction / interpretation |
|---|---|
| Basic controls | Explicit and accessible |
| Ordinary action behaviour | Observable |
| Property descriptions and recipes | Hidden initially |
| Signature and chain possibilities | Hidden until discovery |
| Successful transformations | Clear semantic/audiovisual feedback |
| Significant discovered outcomes | Optional journal |
| Failed attempts | Observable contact, range, expiry and targeting feedback without exposing undiscovered rules |

Discovery cycle: observe → wonder → experiment → discover → understand → reinvent during continuous combat. Foundational interactions should be mechanically available when capabilities exist, not gated behind recipe unlocks. New disciplines and behaviour modifiers expand available tools. R6 owns detailed progression.

Journal: automatically record significant discoveries, not every variation; no comprehensive visible checklist or mandatory reward system. The original proposed fields include name, conditions/capabilities and sandbox reproduction; the final degree of post-discovery detail remains open. Avoid modal interruptions. First-time discovery feedback may use characteristic sound, transformation and brief naming, followed by optional journal feedback. Unknown reactions should not be pre-revealed through journal placeholders unless approved.

Failed experiments should distinguish visible non-contact, out-of-range targeting, expired effects, neutral unsupported contact and incomplete conditions where practical. Do not claim players can infer every rule from a generic visual effect. Test independent discovery and reproduction.

### 10.2 Manipulate

Owner decision is different unrelated actions for each element. The original research recommended a common interaction intention; that is superseded as a behavioural requirement. The proposed reconciliation is a stable input slot with distinct specialized capabilities, not necessarily a uniform semantic action. Strike generally attacks and Control establishes opportunities; the exact distinction between Control and Manipulate is open for R5.

Illustrative possibilities: Fire intensifies or detonates; Water gathers or transports; Earth raises, fractures or reshapes; Air redirects; hypothetical Gravity attracts or compresses. These are examples only, and the owner's preference allows substantially less related behaviours than this illustrative set.

Aim by position/direction rather than selecting tiny objects. Preserve manual intention over assistance. Target eligibility and fallback behaviour may differ by discipline. Compare failed/no-target action, generated target and modest standalone effect only where relevant; no common fallback is approved. Do not let targeting assistance redirect actions against player intention.

### 10.3 Meaningful variety without resistance

Avoid default elemental resistances. Encourage voluntary selection through wide vs concentrated coverage, immediate vs persistent impact, mobility, grouping, pathing, redirection and defensive opportunities. Scattered hordes, clustered enemies, ranged pressure, approaching enemies, obstacles and extended survival create different attractive techniques. Ordinary combat remains viable with each discipline. Do not force an element counter or make a single reaction universally best.

### 10.4 Readability and spectacle

Use shape, motion, audio and colour together: field boundaries, recognizable identities, transformation animation, product silhouette, targeting and danger/ownership cues, and clear expiry. Preserve mystery by showing consequences rather than proactively labeling every compatible pair. Ordinary casts feel satisfying; significant reactions and rare signatures receive progressively greater spectacle. Do not maximize every flash, shake or particle count. Gameplay events remain semantic; Godot reuses effect templates, animation, audio and material variants. Signature assets are justified by meaningful payoff.

## 11. Architecture assessment

### 11.1 Verified repository scope

R2 inspected the available main revision `b4573d879acaf5910d33a76080c662c6c4f8ce2b` and M3b PR #5 head `ed43cde66e4708c4820d9276195ca8ff855ef646`. The connector reported PR #5 open and not merged at review time. M3b closure documentation reported completion and owner playtest pass; this is distinct from merge status. The main milestone index did not include a formal M6.5 document, so M6.5 is treated as a planning direction. The following assessment is documentary, not a fresh code audit, benchmark or confirmation of the current repository state.

| Document | Finding |
|---|---|
| [Requirements](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/requirements.md) | Strong alignment: spatial effects, open-ended elements, property rules, signature overrides, loadout persistence. |
| [Gameplay pack v1](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/contracts/gameplay-pack-v1.md) | Opaque IDs, validated data, actor and loadout foundation; property/reaction definitions planned later. |
| [M3b PR #5](https://github.com/farhaniqbalta/ElementWeaver/pull/5) | Phased actions, buffered combos, hybrid aim, stub switching, placeholder feedback; manual input must override assistance. |
| [M3b closure](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/work/0011-m3b-closure.md) | Reported passing tests, owner touch/feel pass; fast Strike drag limitation; prototype switch rules, per-entity presentation loop and provisional feel values. |
| [M4](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/milestones/M4-horde-slice.md) | Early horde/flow-field benchmark and concentrated crowd workload; preserve. |
| [M5](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/milestones/M5-elements-reactions.md) | Planned property resolver, primitive outputs, override priorities, lineage, FIFO deferral, force and redirection; refine semantics. |
| [M6](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/milestones/M6-loadout.md) | Capacity from pack, active index, deterministic swapping/pickups, persistent committed effects and attribution. |
| [M7](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/milestones/M7-hordes-full.md) | Full 300-enemy hardware gate; actual fields/projectiles/reactions in benchmark. |
| [M9](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/milestones/M9-arena.md) | Environmental sources, destructibles, hazards and visibility; narrow representative subset needed earlier. |
| [ADR 0005](https://github.com/farhaniqbalta/ElementWeaver/blob/b4573d879acaf5910d33a76080c662c6c4f8ce2b/docs/decisions/0005-replan-after-review.md) | Foundations and benchmark deliberately moved earlier after previous milestone review. |

### 11.2 Strengths and target structure

Preserve standalone deterministic Rust simulation, Godot presentation separation, data-defined elements/actions, actor-agnostic teams/ownership, persistent effects, and bounded reaction architecture. No major architectural redesign is recommended before M4.

```mermaid
flowchart TD
    I[Godot input: movement, aim, action, switch] --> A[Rust: action execution and element binding]
    A --> P[Fields, projectiles, statuses, forces and objects]
    P --> S[Spatial detection and candidate filtering]
    S --> R[General rules plus signature resolver]
    R --> T[Transformations, consumption, gameplay consequences]
    T --> P
    T --> E[Snapshots and semantic events]
    E --> G[Godot: animation, VFX, audio and discovery feedback]
```

### 11.3 Seven M5 refinements to evaluate

1. Participant-specific conditions and directional roles instead of only aggregating properties.
2. Separate playable disciplines from interactive reaction products; products need not have player action definitions.
3. Keep signatures exceptional enough to preserve reusable foundations. M5's sample-pack maximum of two overrides is an architectural prototype constraint, not a finalized content limit.
4. Define product interaction semantics, including subsequent eligibility, transformation, properties, lifetime and attribution.
5. Bound deferred work and candidate generation. Deduplicate, revalidate stale candidates, preserve deterministic admission, prevent unbounded queues and prioritize responsive gameplay without promising execution of every generated candidate under sustained overload.
6. Separate reaction credit, product ownership, contributors, triggering actor, hostility and Ultimate-meter credit when their meanings differ. The existing detonator-credit rule needs a policy for passive or environment-triggered contact.
7. Distinguish replay determinism (same initial state and commands) from order independence (independent nonconflicting interactions). Spawn-serial tie-breaking may intentionally yield different outcomes under different competing spawn histories; don't promise identical outcomes under arbitrary shuffled authoritative histories.

### 11.4 Missing or underdefined capabilities

| Capability | Priority | Recommendation |
|---|---|---|
| Participant roles, interactive products, bounded pending work | Essential | Define before M5. |
| Directional field movement, contact deduplication | High | Representative M5 support. |
| Environment-owned sources and discovery events | High | Minimal source in M5 or before M6.5; semantic feedback. |
| Manipulation target assistance | High | Conceptual policy; detailed UX R7. |
| Geometry modification | Medium | Only if gameplay warrants. |
| Dynamic obstacles | Conditional | Depends on R5 Earth identity. |
| Behaviour modifiers | Medium | Extend from concrete use cases. |

Avoid a generic effect-graph runtime, arbitrary scripting, broad universal physics or speculative abstractions. Existing field/projectile/status/force primitives appear sufficient for representative gameplay, not every conceivable future ability.

## 12. Technical feasibility and production

### 12.1 Fidelity trade-offs

| Approach | Potential | Cost | Recommendation |
|---|---|---|---|
| Discrete spatial fields | High | Low–medium | Foundation |
| Object-based interactions | High | Medium | Adopt where meaningful |
| Event-driven transformations | High | Low–medium | Foundation |
| Grid-based properties | High | Medium–high | Conditional |
| Particle-level gameplay | Very high | High | Avoid initially |
| Full fluid simulation | Very high | Very high | Unnecessary |
| Hybrid fields and objects | High | Medium | Preferred |

Simulate consequences, not appearances. A single authoritative Fire field may be rendered as a visually spectacular firestorm; visual particles do not need to be gameplay reaction participants. Keep simulation and presentation quality scaling separate.

### 12.2 Existing performance targets (not R2 promises)

| Metric | Existing target |
|---|---|
| Reference hardware | M1 iPad Pro |
| Authoritative simulation | 60 Hz |
| Active enemies | 300 |
| Rendered frame p99 | ≤16.7 ms; ≤1% frames over budget |
| Simulation tick p99 | ≤4 ms |
| Sustained test | Flat memory over 30 minutes; thermal logging |
| Stress characterization | 500 enemies |
| Production renderer | Explicit re-gate after selection |

M3b documentation reports 120 Hz and roughly 80 microseconds per tick at 300 entities, plus 56.9 ms median press-to-active (196 observations, approximately four simulation ticks of windup). This does not prove performance at 300 active enemies with AI, reactions and production VFX. No new measurement was performed for R2.

Naive overlap checks scale as N(N−1)/2 per tick: 50 fields give 1,225 checks, 100 give 4,950, 300 give 44,850 (2,691,000/sec at 60 Hz). These are illustrative candidate counts, not benchmark results. Spatial indexing removes distant candidates but cannot remove the fully overlapping worst case. Concentrated enemy/field workloads are especially important for future force-like disciplines.

Performance principles: spatial broad phase, capability prefiltering, fixed phases, reusable scratch buffers, bounded active effects, deterministic admission, contact deduplication, bounded candidate generation/sorting/queues, batched events and independent VFX quality tiers.

### 12.3 Proposed stress workloads

| Workload | Validates |
|---|---|
| Separated fields | Broad-phase efficiency |
| Fully overlapping fields | Worst-case candidate processing |
| Moving large fields | Spatial updates and contact correctness |
| Hold-to-cast repetitions | Steady-state population bounds |
| Long/repeated chains | Lineage, consumption and workload safeguards |
| Concentrated enemies | Collision, force and damage pressure |
| Repeated swaps | Persistence and attribution |
| Redirection storm | Trajectory and ownership |
| Sustained survival | Memory, queue growth, thermal behaviour |
| Spectacle peak | Combined rendering and simulation |

Use reproducible scripted workloads and rerun the horde benchmark at milestone checkpoints.

### 12.4 Extensibility and production costs

New uses of existing capabilities should be data authoring; new compositions may need interaction testing; fundamentally new mechanics may justify targeted core development. A force-like test discipline can be data-only if supported primitives suffice. Do not promise every future concept is data-only.

Authoring workflow: define unique identity → reuse behaviours → inherit compatible rules → add justified signatures → create audiovisual identity with templates → validate rules, readability, enjoyment and performance. AI-assisted authoring may generate candidate data, tests, descriptions and assets but cannot invent unsupported capabilities or bypass validation. Budget for animation, VFX, sound and regression testing as well as gameplay data.

## 13. Representative 30-second gameplay scenarios

All mechanics are illustrative, not finalized abilities or reaction recipes. The intent is to demonstrate plausible casual play, not required sequences.

### Scenario 1 — First discovery (Fire/Water)

| Time | Experience |
|---|---|
| 0–7s | Attack enemies with ordinary Fire Strike. |
| 7–12s | Switch to Water and establish a field. |
| 12–18s | Switch back and cast Fire into the area. |
| 18–22s | A Steam phenomenon emerges. |
| 22–30s | Repeat the interaction intentionally elsewhere. |

Inputs: Strike, Control, switching. Rule: contact transformation. Payoff: recognizable discovery; learning: previous casts interact. Risk: causality hidden by simultaneous effects. Continuous combat is preserved.

### Scenario 2 — Accidental discovery (Fire/Air)

| Time | Experience |
|---|---|
| 0–8s | Create Fire field; enemies move away. |
| 8–14s | Switch to Air while attacking another group. |
| 14–19s | Use Manipulate near the Fire field. |
| 19–24s | Transport the Fire toward enemies. |
| 24–30s | Attempt the technique intentionally on another field. |

Inputs: ordinary casts and hypothetical Air Manipulate. Reused force/capability rules; no unique pair recipe necessary. Payoff: unexpected generalizable behaviour. Risk: accidental disruption of prepared effects; clear feedback and intention handling needed.

### Scenario 3 — Deliberate multi-stage chain (Fire/Air + environmental Water)

| Time | Experience |
|---|---|
| 0–6s | Notice Water source near horde. |
| 6–12s | Fire transforms Water into Steam. |
| 12–18s | Dodge around enemies to obtain a better angle. |
| 18–25s | Switch to Air and transport the product through enemies. |
| 25–30s | Finish survivors with ordinary attacks. |

Inputs: Fire cast, movement/dodge, switch, hypothetical Air manipulation. Payoff: three-element interaction while carrying two; learning: products retain capabilities. Risk: excessively short product lifetime creates timing pressure.

### Scenario 4 — Battlefield as weapon (Earth/Fire)

| Time | Experience |
|---|---|
| 0–7s | Create Earth obstacles while retreating. |
| 7–13s | Enemies converge around a passage. |
| 13–20s | Place Fire field in that passage. |
| 20–26s | Enemies move through the damage zone. |
| 26–30s | Attack remaining clustered enemies. |

No dedicated pair rule required: collision, pathing and field damage generate a technique. Learning: creativity extends beyond named recipes. Risks: player trapping and pathing-update workload. Conditional on R5 approving obstacle creation.

### Scenario 5 — Turn enemy magic against horde (Air/Water)

| Time | Experience |
|---|---|
| 0–8s | Fight a horde with ranged enemies. |
| 8–14s | Observe incoming projectile. |
| 14–18s | Aim hypothetical Air Manipulate toward it. |
| 18–23s | Redirect projectile into its original side. |
| 23–30s | Resume attacks and attempt another interception. |

Payoff: defense becomes offense; learning: enemy effects are interactive. Risk: tiny targets or strict timing undermine accessibility. Use intention-respecting targeting, not mandatory precision.

### Scenario 6 — Discover a new discipline (Fire + hypothetical Gravity)

| Time | Experience |
|---|---|
| 0–7s | Acquire unfamiliar discipline. |
| 7–12s | Test ordinary attack. |
| 12–17s | Use Control and observe attraction. |
| 17–23s | Create a familiar Fire field near affected enemies. |
| 23–30s | Try influencing Fire with the new capability. |

Payoff: familiar magic becomes interesting again; learning: new capabilities change existing possibilities. Risk: overwhelming the player with unfamiliar behaviours. Gravity is not approved content. No special input sequence is required.

## 14. Gameplay experiments and validation

Use headless tests for correctness/invariants/performance; owner playtests for creative fit; and formative casual-player sessions for independent discovery and usability. Initial 6–10 participants was proposed as a practical qualitative sample, not a statistically representative study. Preserve comparable controls, arenas, enemies, power and polish; counterbalance variant order to reduce carryover. None of these experiments has been conducted.

| Experiment / priority | Hypothesis and independent variable | Controls and task | Observe and ask | Success / confounds |
|---|---|---|---|---|
| A. Architecture (critical, M5) | Hybrid gives more surprise and voluntary exploration; curated vs systemic vs hybrid. | Same four elements, comparable power/polish; fight then experiment. | Techniques attempted, transfer, repeats; enjoyment, confusion, memorability. | Generalization plus memorable discoveries; confounds novelty/polish/order. Prefer pure systemic if equally effective at lower cost. |
| B. Mystery (critical, M5–M6.5) | Test owner's hidden-rule direction against property hints and complete recipes. | Same reactions; discover without external guides. | First discovery time, unsuccessful attempts, reproduction; curiosity, frustration, accomplishment. | Independent discovery and reproducibility without extinguishing curiosity; prior genre knowledge confounds. Original research hypothesized partial hints; owner default is full secrecy. |
| C. Loadout (high, M6) | Two elements plus phenomena offer freedom with less friction; 2 vs 3 slots. | Same arena and environmental access; fight and combine. | Switches, errors, idle time, techniques; comfort/freedom/effort. | Two remains sufficient, otherwise reconsider; touch layout and unfamiliar elements confound. |
| D. Interactive products (critical, M5) | Persistent products drive secondary discovery; terminal vs interactive. | Comparable initial power/feedback; explore after first reaction. | Product reuse, secondary chains, reproduction; surprise/comprehension. | Intentional secondary discovery; lifetime and readability confound. |
| E. Automation (high, M5) | Mixed automatic/deliberate interactions preserve agency. | Same outcomes and pressure; create desired interaction. | Input frequency, missed opportunities, unwanted transformations; control and relaxation. | Responsibility for payoffs without high burden; aiming and predictability confound. |
| F. Environment density (critical, M6.5) | Predictably available sources expand two-element freedom; none/sparse/frequent. | Same loadout and encounters; ordinary combat. | Source usage, positioning, chains; freedom/inconvenience. | Voluntary source interaction without obligation; placement/visibility/enemy movement confound. |
| G. Feedback (high, M5–M6.5) | Multimodal signals improve comprehension; colour-only vs shape/motion/audio vs contextual labels. | Same gameplay consequences; recognize/reproduce in hordes. | Recognition, targeting errors, missed discoveries; visual comfort/spectacle. | Distinguishable outcomes under overlap; sensory preferences and density confound. |
| H. Manipulation (medium–high, M5/R5/R7) | Evaluate unique actions and no-target behaviour where applicable; fail vs generate target vs standalone fallback. | Same valid-target behaviour; sparse and rich arenas. | Empty activations, deliberate use, errors; predictability, purpose. | Useful and intuitive unique actions without homogenizing them; cooldown and fallback strength confound. |
| I. Persistence (high, M5) | Selected persistent products add opportunities; immediate vs short vs extended lifetime. | Comparable initial effectiveness; successive groups. | Product reuse, clutter, unintended interactions; flow and timing pressure. | Enough time for creativity without clutter; arena size and movement speed confound. |

### 14.1 Reward-free replayability test (R1 gate)

Disable experience/currency rewards, permanent unlocks, achievement incentives and gear drops as rewards. Keep prototype elements, ordinary encounters, manipulation, reactions and sandbox access available; capability access should not accidentally be removed when rewards are disabled. After short familiarization, permit voluntary replay and exploration. Observe whether players repeat encounters, intentionally reproduce discoveries, change loadouts out of curiosity and attempt new interactions without external incentives.

### 14.2 Formative scorecard

| Metric | Desirable result |
|---|---|
| Independent discovery | Most testers find foundational interaction without recipe instructions. |
| Reproducibility | Most deliberately recreate it. |
| Knowledge transfer | Players apply learned capability to a different phenomenon. |
| Advanced curiosity | Multiple testers attempt secondary interactions voluntarily. |
| Input friction | Combination attempts rarely stop combat. |
| Agency | Players explain their contribution to significant outcomes. |
| Power fantasy | Basic casting enjoyable before advanced combinations. |
| Reward-free replay | Genuine voluntary continuation. |
| Readability | Important reactions distinguishable during hordes. |
| Performance | Existing hardware gates satisfied. |

Original suggested heuristic: six of eight testers independently discover and reproduce a foundational reaction. This is an unvalidated formative target, not an approved acceptance threshold. Ask: “What else did you want to try, but did not get the opportunity to?” Track spontaneous ideas rather than relying only on damage, unlock or spell counts.

## 15. Roadmap implications (proposals only)

| Milestone | R2 recommendation |
|---|---|
| M3b — Actions and touch | Preserve foundation; hold-to-repeat, slot identities and switch semantics remain provisional. |
| M4 — Horde slice | Preserve early scalability, map placement capability, concentrated-crowd workload, and future displacement/grouping readiness. Finish R3/R4 before final gameplay scope. |
| M5 — Elements/reactions | Prove participant-specific general rules, selected interactive products, meaningful secondary interaction, unique manipulation capability, signature discovery, consumption, bounded determinism, test discipline extensibility, semantic events and minimal environment source. Do not require production-quality action sets. |
| M6 — Loadout | Validate two vs expanded capacity, switch continuity, persistence/attribution, combinations across replacement, immediate exploration of new disciplines. |
| M6.5 — Vertical slice | Formal gameplay decision gate: representative initial four disciplines, general rules, interactive products, signatures, manipulation, two-element loadout, environment sources, small/large hordes, feedback and reward-free replay. Not a finalized milestone file at review time. |
| M7 — Full hordes | Preserve 300-enemy performance gate; include real interaction workloads and re-gate after production rendering selection. |
| M8 — Companions | Use existing rules across allied actors; optional; prevent automatic disruption of prepared effects. Detailed R10. |
| M9 — Full arena | Keep expanded materials, hazards, containers, destructibles, visibility and full propagation scope. Move only representative subset earlier. |
| M10 — Survival/sandbox/progression | Permit experimentation and reproducibility without rare drops; changing opportunities rather than only health scaling; detailed R6/R8. |

Early environment scope proposed: static Water source, ignitable material, and one interactive obstacle/container if needed. The owner approved only a narrow subset before M6.5, not the specific list or an M5 implementation commitment. M5 or M6.5 placement should be settled during roadmap reconciliation. Full M9 remains later. Do not rewrite roadmap until remaining research sessions are complete.

## 16. Remaining conflicts, uncertainties and decision timing

### 16.1 Major tensions

| Tension | Proposed reconciliation | Validation / status |
|---|---|---|
| Hidden rules vs accessibility | Discovery before explanation: basic controls clear, undiscovered recipes/properties hidden, consequences observable. | High; compare discoverability in M5/M6.5. |
| Unrelated Manipulate actions vs consistent controls | Preserve unique behaviour and use cases; stable slot/input conventions where practical, no mandatory common fallback. | High; R5 identities and R7 ergonomics. |
| Surprise vs systemic consistency | Unexpected first discovery, repeatable conditions; selective signatures. | Designer direction under D01, validate. |
| Two equipped elements vs creative freedom | Persistent products, ordinary environment sources, optional external actors; compare three elements. | M6/M6.5. |
| Relaxation vs setup | Generous opportunities, forgiving input, no ordinary depletion. | R3/M5. |
| Spectacle vs clarity | Semantic multimodal feedback, baseline and peaks. | R11 and prototype. |
| Emergence vs performance | Bounded candidates, products, lineage and queue admission. | M5/M7. |
| Unlimited casting vs dominance/population | Bound effects, diversify tactical utility, not elemental availability. | R5/M5. |
| Automation vs agency | Automatic foundational interactions and deliberate advanced actions. | M5. |
| Depth vs production cost | Shared primitives with justified signature content. | Ongoing. |
| Hidden discovery vs journal | Record significant discoveries after they occur; avoid undiscovered checklist. | Journal detail remains open. |

No fundamental conflict warrants reopening R1 or R2. The first two tensions need particular care; the reconciliations are designer interpretations, not additional explicit owner approvals.

### 16.2 Decision categories

- **Adopt:** spatial interactions; distinct identities; unlimited ordinary elemental availability; persistent committed effects; core/presentation separation; deterministic bounded processing; reward-free validation; no default resistances (existing owner preference).
- **Adopt provisionally / delegated:** hybrid with surprise; selected interactive products; two-element standard; capability ontology; automatic foundational reactions; optional journal; early environmental subset. Approved goals do not finalize specific mechanics.
- **Prototype and compare:** architecture variants, discovery guidance (hidden baseline), loadout size, element-specific manipulation and relevant fallback, chain automation, persistence, environment density, feedback.
- **Avoid:** exhaustive pair tables, mandatory complex input sequences or recipe unlocks, full material/fluids simulation, unbounded effect multiplication, unconditional reaction backlog execution, mandatory companions, automatic equippability of every product, forced elemental counters, maximum spectacle on every interaction.
- **Research further:** participant-specific semantics, attribution and ownership, stable priorities, queue bounds, property vocabulary, discoverability, practical loadout freedom, production costs.

### 16.3 Timing

Before M4: R2 high-level philosophy, spatial combinations and interactive products are reviewed; carry forward R1 and R2. Confirm R3/R4 before changing M4. Before M5: settle conceptual classification, participant roles, transformation/consumption, credit, safeguards and representative prototype scope. At M6–M6.5: assess actual loadout size, lifetime, unique actions and fallback, discovery guidance, source availability, hybrid effectiveness and reward-free fun. No final reaction matrix, action timings, data schema, economy, VFX or full touch layout is approved.

## 17. Handover to remaining research

| Session | Carry-forward question | Status |
|---|---|---|
| R1 — Combat feel | Eight approved decisions remain in effect. | Closed |
| R2 — Emergent magic and discovery | Ten reviewed decisions; two interpreted tensions; gameplay validation pending. | Closed at design-direction level |
| R3 — Relaxing power fantasy and challenge | How forgiving are failure, experimentation and challenge? | Next |
| R4 — Hordes and encounters | How do encounters create natural creative opportunities? | Pending |
| R5 — Element identities/actions | What makes each discipline and Manipulate action unique? | Pending |
| R6 — Progression without grinding | Acquisition, upgrades, pacing and discovery relation to progression. | Pending |
| R7 — Touch ergonomics | Consistent inputs for unrelated actions; loadout switching and aiming. | Pending |
| R8 — Sandbox and endless survival | Configuration freedom, capacity and replayability. | Pending |
| R9 — World and environment | Sources, clues, atmosphere and materials. | Pending |
| R10 — Companions | Optional synergy and unexpected interactions without disruption. | Pending |
| R11 — Spectacle/technical feasibility | Readable production VFX and sustained performance. | Pending |

Proceed to R3 at the research level only. R2.1 is not required at this stage. Keep implementation on hold pending roadmap reconciliation and explicit authorization.

## 18. Sources, provenance and limitations

Selected links carried forward from the original R2 report and continuation (not newly reverified during Markdown export):

- [Exploring the Tech and Design of Noita — GDC](https://www.gdcvault.com/play/1025695/Exploring-the-Tech-and-Design) — falling-sand simulation and systemic design.
- [Breaking Conventions with Breath of the Wild — GDC presentation](https://www.youtube.com/watch?v=QyMsF31NdNc) — interacting world systems.
- [Spellbreak: Spells and Sorceries — community mechanics reference](https://spellbreak.fandom.com/wiki/Spells_%26_Sorceries) — spatial combinations. Community documentation, not primary developer evidence.
- [Magicraft developer announcements — Steam](https://steamcommunity.com/app/2103140/announcements/?l=english) — combination-related maintenance and performance concerns.
- [Ryan, Rigby & Przybylski (2006), The Motivational Pull of Video Games](https://selfdeterminationtheory.org/SDT/documents/2006_RyanRigbyPrzybylski_MandE.pdf) — autonomy and competence.
- George Loewenstein (1994), *The Psychology of Curiosity: A Review and Reinterpretation* — information-gap theory; bibliographic reference from earlier report.
- Robin Hunicke, Marc LeBlanc and Robert Zubek (2004), *MDA: A Formal Approach to Game Design and Game Research* — mechanics/dynamics/aesthetics; bibliographic reference from earlier report.
- [Element Weaver repository](https://github.com/farhaniqbalta/ElementWeaver) — repository evidence and milestone links pinned in section 11.
- Owner's R2 research brief, R1 approved decisions and ten R2 owner design review answers — conversation sources.

Limitations:

- This is a consolidated Markdown export of the prior research and review, not a verbatim transcript of every UI widget, nor new external research. Interactive diagrams, calculators and the owner questionnaire are represented by text, tables, Mermaid diagrams and the actual submitted answers.
- Some original inline citations were conversation-specific references without recoverable URLs in the visible report; the selected bibliography does not replace independent verification of all game-specific factual claims. The earlier report itself noted that not every citation was independently reverified during continuation. Secondary references and community feedback are qualitative and not exhaustive.
- No controlled player studies, code changes, or new device benchmarks were conducted. Scores, example spells, proposed thresholds and property vocabularies are design judgments/hypotheses.
- Main/PR merge status and M6.5 documentation were limited to the repository snapshot available at R2 review. Do not infer current repository state from this document.
- The report distinguishes owner decisions from designer interpretations: full secrecy with observable consequences and unrelated Manipulate behaviours with consistent input conventions require validation, not silent substitution for the owner's choices.

**Closure:** R2 design-direction review is complete. Gameplay validation and implementation remain pending. No repository modification has been made.
