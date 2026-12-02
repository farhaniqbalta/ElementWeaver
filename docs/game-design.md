# Element Weaver — Game design

## Authority and status

Use this document for the intended experience, [requirements](requirements.md) and adopted ADRs for technical boundaries, the [roadmap](roadmap.md) and milestone specs for delivery, and the [decision register](design-decisions.md) for approvals. Owner approvals govern product direction. Preserve established architecture through any design change. Document conflicts and obtain an approved ADR before changing an invariant. Designer-approved direction guides elaboration. Provisional mechanics and historical proposals carry the authority of their recorded status. Treat uncertain approval as unresolved.

**Approved** denotes accepted direction or obligation. **Provisional** denotes a candidate baseline. **Experimental** denotes a comparison requiring evidence. **Deferred** denotes work scheduled for later. **Unresolved** denotes an open design decision. Approval of a prototype authorizes evaluating it. The final mechanic requires evidence and review.

## Identity and loop

**Approved.** Single-player, offline, top-down elemental action for casual action players and players who enjoy discovering expressive systems. Target iPadOS first. The default experience is a relaxing magical destruction sandbox with fluid combat and deep elemental discovery.

Move, cast, notice a spatial opportunity, reshape it, enjoy the payoff and reposition. An ordinary cast should be satisfying in its own right. A surprising interaction can change the battlefield and prompt another experiment. Prioritize relaxing power, satisfying ordinary combat, extraordinary destruction, creative manipulation, natural discovery, accessible controls with depth, and voluntary replay. Keep the first session immediately playable. Story, secondary platforms and production art selection are outside the initial gameplay gates. Exclude mandatory grinding and reward-dependent combat from the core loop.

## Combat and enemies

**Approved.** Start capable and make extraordinary power reachable through positioning, dodging and creativity. Keep ordinary casting mobile and continuous without mana or element depletion. Use selective commitment, directional timing and recovery when they create meaningful choices. Use consistent Strike, Control, Manipulate, Dodge and Ultimate inputs with mechanically distinct elemental actions. Preserve intentional hybrid aiming and current action commitment semantics. Provide clear contact, impact, motion and defeat cues even with placeholders.

**Approved ([R51-C01](design-decisions.md#r51-c01)).** Combat is **elemental bending**: the player commands, shapes and redirects elements through space as extensions of their movement. Attacks reach, sweep, travel, extend and erupt with visible force, and often leave something to manipulate afterwards. It is not a shooter with elemental ammunition or melee with coloured effects. Projectiles appear only where they suit an element. Ordinary Strike has meaningful reach and is enjoyable on its own.

**Approved ([R51-C02](design-decisions.md#r51-c02)).** The **Ultimate** is the reward for combat: a different battlefield-scale bending technique per element (advancing fire front, long rainstorm, sequential eruptions, cyclone) that works alone, feeds existing reactions and lets the player keep fighting while it persists. Numbers are provisional.

**Approved.** Keep the default forgiving. Bound attack commitments, give clear warnings and recovery beats, and leave usable exits. Offer optional additional challenge. M4 compares one higher-pressure profile for meaningful positioning and timing. Enemy density, vulnerability and aggression are independent design levers. Start with fragile swarms and scarce telegraphed rushers. Vary timing, approach geometry and behaviour before widening the roster. Enemies should be vulnerable by default without mandatory elemental resistance counters. **Deferred:** spectacular readable boss phases with clear opportunities to retaliate.

**Experimental.** Compare hold-to-repeat and current hold-to-heavy on touch at comparable cadence while retaining manual intention and immediate light Strike. **Unresolved:** final hold behaviour, Ultimate readiness and specific commitments.

## Magic and discovery

**Approved.** Existing spatial effects interact through shared properties with curated signatures where they add surprise. Selected reaction products persist and remain available for deliberate repurposing. Advanced chains create a further gameplay transformation with a distinct tactical use. Manipulate behaves fundamentally differently by element across the same control vocabulary. Keep rules and recipes hidden, give clear feedback about what happened, and allow an optional journal of discoveries already made. Derived phenomena usually belong to reactions. Playable disciplines need an independent identity and purpose.

Fire, Water, Earth and Air are the first four distinct disciplines. Keep IDs extensible. **Provisional:** two equipped elements with viable solo combat and meaningful pair-only combinations. Optional sources can open further paths. **Experimental:** compare three elements and occasional special-enemy acquisition. Switching is intentional and committed effects keep their identity and attribution. **Unresolved:** exact spells, recipes, costs, capacity and pickup cadence. R5.1 selects candidates for validation.

## Modes and progression

**Approved.** Free combat sandbox and endless survival are first-class. Provide flexible session lengths and ways to stop, repeat or vary the setup voluntarily. Reward-free combat and discovery must stand on their own and are tested at the [M6.5 gameplay gate](milestones/M6.5-vertical-slice.md). Knowledge and expressive capabilities are meaningful progress. Prefer upgrades that change behaviour and tactical choices. **Provisional:** run-only growth can sustain stretches of overwhelming power, with new spatial or behavioural challenges and recovery opportunities. **Unresolved:** permanent progression, lateral unlocks, shop structure, and survival curves and session boundaries. R8.1 precedes survival design lock.

## Companions and arenas

**Approved.** Optional, temporary autonomous companions contribute a distinct signature element and protect the player's prepared setups. Solo play stands on its own. Automatic recovery is the owner's preference. **Provisional:** one Water primer. **Unresolved:** how downed recovery and summon expiration interact. Obtain an owner decision before implementing lifecycle. **Deferred:** broader rosters, squads and upgrade trees. [Companion requirements](requirements-addendum-001-companion.md)

**Approved.** Use open authored arenas, readable escape routes and environmental sources that invite creative use. Prototype a narrow environmental subset before M6.5 and expand the proven vocabulary at M9. **Provisional:** limited destructible objects and regional contrast in a dark, mysterious post-collapse world. **Unresolved:** mechanical darkness, production art direction and precise world tone. Visibility-dependent targeting or AI requires dedicated evidence and decision.

## Presentation

**Approved direction.** Responsive controls, accurate targeting, readable threats and accessibility take priority across presentation tiers. Preserve authoritative timing and geometry. Visual and audio packs can change the treatment independently of gameplay. Start with identifiable placeholder cues and measure actual device cost. Preserve important cues with reduced effects, non-colour affordances and adjustable sensory feedback.

| Spectacle dimension | Player-facing intent |
| --- | --- |
| Scale | Magic can occupy and transform a substantial portion of the battlefield. |
| Force | Impact visibly moves or changes enemies and effects. |
| Propagation | Consequences can travel and evolve across space. |
| Contrast | Baseline attacks and extraordinary peaks feel distinct. |
| Transformation | Interacting phenomena visibly change. |
| Aftermath | A significant event leaves brief, readable evidence. |

Choose dimensions that serve the moment and preserve responsiveness, clarity and bounded workload. R11.1 tests representative concepts before M6.5. Production rendering and asset workflow selection use matched samples, device measurements and authoring practicality.

**Provisional (M6.1 documentation checkpoint).** [Moveset, choreography and VFX creative directions](presentation/movesets/README.md) for Water, Earth and Air have been selected as creative direction, and Fire remains a candidate baseline. They describe intended presentation and proposed changes; the playable prototype stays authoritative until each move is separately reconciled and approved. Creative approval is not mechanical approval ([M6.1](milestones/M6.1-moveset-choreography-vfx-review.md), [decisions](design-decisions.md#m61-p01)). Several proposals (a physical stone wall, a travelling vortex, a finite water pool) would need new engine capabilities and do not change the approved invariants.
