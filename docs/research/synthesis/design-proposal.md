# Element Weaver candidate game design

**Review draft.** The [approved R1/R2 baseline](../00-approved-decisions.md) applies. New mechanics, milestone scopes and test interpretations require review. The [decision register](decision-register.md) is authoritative for approvals, including later M4 decisions. The [designer review resolution](designer-review-resolution.md) records this revision.

## Identity and player experience

Element Weaver is a single-player offline elemental action game for iPad. A first session should deliver competent movement, frequent satisfying kills and a chance to discover something surprising about the magic already in the player's hands. A returning player should be able to try a new arrangement, revisit a favourite encounter or play survival at a chosen pressure.

The main cycle is **move, cast, notice an opportunity, reshape it, enjoy the payoff, reposition**. A player can enjoy ordinary casting through the whole cycle. Extraordinary moments come from coverage, displacement and chained outcomes. They are earned by noticing space and opportunity, supported by a forgiving window to act. Use predictable warnings and cheap retries. Difficulty modes change selected pressures explicitly. Frequent relief can come from enemy composition and timing.

## Combat and magic

| Slot | Shared expectation | Candidate identity examples |
| --- | --- | --- |
| Strike | Immediate, ordinary offensive action. Tap follows bounded intent. | Fire pressure, a Water sweep, a brief Earth impact, quick Air reach. |
| Control | Aim placement or a path. Builds an opportunity while fighting. | Seed heat, send a moving surge, draw a fissure, create a directional lane. |
| Manipulate | Same general point/release interaction, with element-specific target and consequence. | Vent seeded Fire, recall a Water wake, displace along Earth geometry, redirect an eligible effect with Air. |
| Dodge | Responsive escape with consistent rules and clear recovery. | Preserve a recognizable escape across disciplines. Compare mobility character through other slots before changing Dodge. |
| Ultimate | Clear readiness and distinct scale. | Candidate encounter-sized transformation. Compare damage-earned availability, capped meaningful contribution and timer/encounter access. |

Treat these actions as candidates. Use Fire and Water to establish the first reproducible spatial transformation, then test how Earth and Air produce different tactical uses. A pair must be satisfying on its own. Optional sources add participants and timing opportunities. For example, Fire and Water contact can form lingering steam. A later Air input can move an eligible product into a crowded lane without changing the identity of the original committed casts. Action geometry, products and target cues make this repeatable through normal play. Confirm actual identities and chains in [R5](../R05-element-design.md).

Ordinary casting uses the existing vocabulary of timing, commitment and cancel windows without mana or element expenditure. Effects can transform, expire or be consumed. Point at eligible spell space with a visible target preview. Permanent recipes and undiscovered rule lists remain hidden. Record significant observed results in an optional journal after discovery. Make controls, impact and changes in effect state discernible before any journal use.

## Magical discovery at M6.5

The slice should show a small, meaningful tree of possibilities with four distinctive elements, each enjoyable in ordinary combat. Build one coherent sequence of opportunities that demonstrates all three levels. Treat the mechanics here as illustrative. The [R5.1 workshop](../followups/R05.1-creative-magic-workshop.md) will propose specific content.

| Level | Playable proof | Illustrative sequence |
| --- | --- | --- |
| 1. Elementary discovery | Spatial contact changes what exists in the arena and opens a meaningful choice. | Fire touches an existing Water effect and produces Steam with a visible boundary and useful lifetime. |
| 2. Creative manipulation | The player deliberately repurposes an existing effect or interactive product. | Use Air to redirect the Steam toward another lane instead of leaving it in place. |
| 3. Advanced transformation | The altered product triggers a further gameplay state change through a secondary interaction or deliberate input. Its outcome serves a different tactical purpose. | Redirected vapour crosses a second Fire patch and becomes a short-lived rising current that pushes enemies aside, opening a retreat or flanking route. |

A solo two-equipped setup must produce useful combinations. A reliable environmental source can supply an optional third participant, as in the illustrated Fire/Air setup. Include at least one environment-assisted interaction, with meaningful ordinary combat and pair-only opportunities independent of sources and companions. Give products time and cues to invite a second experiment. The gameplay gate requires independent discovery, deliberate reproduction, a different tactical use of the phenomenon, a satisfying advanced payoff and voluntary play without advancement incentives. The engineering path proves these rules work. The [playtest](gameplay-validation-plan.md#magical-discovery-and-reward-free-replay) evaluates whether players see and enjoy the possibilities.

## Enemies, encounters and arenas

Use opponents that read at a glance and can be cleared at scale. Start M4 with a fragile swarm pursuer and a scarce telegraphed melee rusher. Compare a third melee role only if the first two cannot supply useful contrast. A crowd can be dense while only a few opponents are actively committing to attacks. Keep an exit lane and let power visibly move bodies. Define tell, vulnerability, hit response and defeat cues for each role. Use selective interruption/displacement and scale by angle, timed arrivals, attack opportunity and objectives. Avoid default damage resistances. Later reactive enemies change behaviour when affected, leaving damage and alternate tactics viable.

Use a dense vulnerable showdown to let one ordinary well-placed cast clear a visible part of the battlefield. Keep attacker concurrency bounded and escape space usable. Give decisive impact, directional motion or brief traces of the route just opened. Preserve the same two roles and placeholder primitives. [R4.1 mass destruction](../R04.1-mass-destruction.md)

A boss can reclaim space in visible phases, then provide a satisfying vulnerability window. Large scale emerges from silhouette, motion, arena consequence and clearly timed payoffs. Test phase readability and player agency before authoring broad boss content.

Start with authored arenas that preserve open lanes and legible sources. A cool ruin with one ambient Water source and obvious paths can test discovery before M6.5. Make a reusable container/emit variant conditional on a real playtest question. Dark post-collapse ruins, reclaimed wetlands and other regional atmospheres offer variations. Preserve non-colour source and threat cues. Visibility and light as gameplay need M9 design evidence and an ADR. **Unresolved** production art, world tone, destructive topology and mechanical darkness.

## Loadouts and progression

Use two equipped elements as the provisional baseline and compare three. Place both choices visibly. Show pending versus active identity and bind spells at windup as today. Preserve the prepared effect when switching. A special enemy can demonstrate its discipline before a clear in-run acquisition offer. Keep existing equipment unless the player commits a replacement. Space acquisition for discovery and meaningful choice.

Sandbox exposes test content directly. Survival can add optional run-only implants that change a concrete behaviour after its reward-free baseline works. Initial permanent data can cover settings, presets and observed discoveries. A lateral unlock economy requires proof that it preserves first-session access and ordinary strength. Permanent combat statistics and economy structure remain open owner decisions. Shop requirements stay under consideration for M10b.

## Companions

The optional companion is temporary, autonomous and has a fixed signature element. Start with one Water primer that contributes a predictable side-lane opportunity. Offer a clear decision to pick up a summon. Give player-prepared fields precedence and make allied products and credit legible. Solo play must support its own valid chains and survive the same baseline demand. Automatic recovery follows the owner direction. Its interaction with expiry remains unresolved. Compare bounded recovery variants in M8 with equal encounter conditions.

## Modes

- **Free combat sandbox** opens with a playable ready preset and quick reset. Choose supported elements, set up a bounded crowd and choose a source/pressure preset. Include a clear-arena option. Leave, repeat or vary the setup freely. M6.5 tests this experience with one arena and no progression rewards. Keep replayable content definitions for the later mode.
- **Endless survival** uses short motifs and sets drawn from authored encounter data. Mix threat roles, routes and opportunities. Provide recovery beats and explicit stopping points. Keep spawned work and enemy durability bounded. Support future resume through deterministic run persistence. Validate enjoyable variation before including an economy. Aim for meaningful stretches when the player's magical potential outpaces enemy pressure. The [R8.1 brief](../followups/R08.1-survival-power-escalation.md) will compare escalation curves after M6.5.

## Controls and feedback

Preserve M3b touch-down Strike and Dodge and aim/release Control, Manipulate and Ultimate for the baseline. Manual precision remains authoritative. Test hold-to-repeat as an explicit alternative to hold-to-heavy at matched cadence. Avoid adding latency to the fast light Strike. Keep aiming independent of movement and compare repositioned/mirrored and resized controls on device. Controller paths should generate equivalent commands. Provide meaningful non-colour cues, reduced motion and flash, separate volume channels and optional haptics contingent on hardware.

Prioritize the player, live hazards and paths, target and action commitment, then significant reaction outcome, then ambient aftermath. Baseline effects confirm impact quickly. Peaks use large readable shapes and escalating motion without obscuring exit routes. The core owns hitstop, knockback, danger timing and results. Godot maps authoritative phases and semantic events to bounded feedback. Keep essential cues through quality changes.

## Positive spectacle principles

Give significant magic a visible consequence the player can connect to their action. Select only the dimensions that fit the moment. A basic cast can read through a single crisp impact. A discovery or exceptional clear can earn a wider, longer and more distinctive sequence.

| Dimension | What the player should experience |
| --- | --- |
| Scale | A cast can reach and reshape a substantial part of the battlefield. Shape and visible outcomes convey the extent. |
| Force | Enemies or effects react with clear direction and weight. Opened space is part of the payoff. |
| Propagation | Consequences travel across space and may evolve in a way the player can follow. |
| Contrast | A rare transformation changes tempo, footprint or sound enough to stand apart from the dependable baseline. |
| Transformation | The player sees one phenomenon become another and understands what remains usable. |
| Aftermath | The arena carries a brief readable record of what the player changed, with clear fading and no ambiguity about live threats. |

Match cue geometry and timing to gameplay. Protect accessibility and player agency at every quality tier. The deferred [R11.1 brief](../followups/R11.1-magical-spectacle.md) covers creative application and matched hardware experiments without selecting production art.

## Technical constraints and next gate

Retain Rust/Godot separation, replayed authoritative commands, validated pack data, opaque element IDs, and controller-agnostic actors. Bound both reaction detection and execution, with stale-checks, deterministic ordering, and clear ownership and attribution. Model magic with selected fields, projectiles, statuses and force interactions. Use shared flow fields, spatial indexing and instanced enemies. The planned M1 iPad gate is 300 attack-capable active enemies with the representative workload. The 500 scenario describes stress. Bouncer data gives an implementation baseline.

The owner approved the starting M4 enemy roster and pressure profiles. The owner also approved the destruction variant and its acceptance criteria, the three-level discovery bar and the gate policy. Final external designer review is pending. M4 implementation requires separate authorization. [Roadmap](roadmap-proposal.md) · [Validation](gameplay-validation-plan.md) · [Owner questions](owner-questionnaire.md)
