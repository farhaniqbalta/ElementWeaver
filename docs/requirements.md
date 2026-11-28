# Elemental Action Game — Requirements & Architecture Direction

**Status:** Revised requirements / architecture baseline incorporating owner decisions  
**Audience:** Local implementation agent and project owner  
**Working title:** Undecided  
**Primary target:** iPadOS (M1 iPad Pro as reference hardware)

> This document establishes the intended product, technical direction, architecture boundaries, and constraints. It is not a detailed implementation plan or a commitment to a final art style. Use it as the source of direction when proposing development tasks and technical decisions.

## 1. Product vision

Build a responsive, top-down roguelite action game with fluid, combo-based combat, element stealing, large enemy hordes, and spectacular abilities. The game is an original elemental martial arts concept inspired by the elemental combat philosophy of Avatar. Fire, water, earth, and air form the initial gameplay pack, not the complete element set. Gravity and other elements may be added later.

The game may grow into a large project in terms of content, systems, levels, enemies, and progression. There is no predetermined small-game scope limit. The codebase must remain modular and purpose-built as content grows; this is not a mandate to build a general-purpose engine.

The game should emphasize the feeling of controlling powerful elements: attacks flow into one another, elemental effects occupy and interact within the world, and successful combinations produce large, satisfying visual and physical feedback.

The elemental roguelite is the adopted gameplay direction, not a commitment to an existing franchise, its characters, or its lore. The engine should not be unnecessarily tied to any particular element set. The final game identity and visual direction remain open.

### Core experience requirements

- Top-down or fixed three-quarter camera, with gameplay primarily taking place on a two-dimensional plane.
- Fast, responsive, combo-oriented combat designed for touch input.
- Fluid character movement and martial-arts-inspired attack choreography, including natural transitions between attacks, dodges, and elemental abilities.
- Massive, satisfying magic effects with readable targeting, strong impacts, and distinctive motion for each element.
- Dynamic, emergent interactions between elements, rather than only predefined button combinations.
- Element stealing, pickups, dropping, and runtime loadout swapping, including during combo chains.
- Large hordes as a core gameplay pillar, with destructible spawners/nests, arena hazards, and environmental element sources.
- Roguelite-style runs, between-level shop/implant upgrades, and a survival/endless wave mode.
- Single-player, offline gameplay; no network service or runtime AI dependency required for the initial game.
- Primary platform is iPadOS; preserve a practical path to other Godot-supported platforms without making all-platform release a first milestone.

## 2. Elemental combat direction

The initial gameplay content pack contains four distinct elements. These are the starting content, not a closed enumeration or engine limit. Additional elements, including force-like elements such as gravity, must be addable through gameplay packs using supported behavior primitives. These descriptions are design directions, not final balance specifications.

| Element | Combat identity | Example behavior |
| --- | --- | --- |
| Fire | Aggressive, explosive | Flame projectiles, bursts, persistent burning fields |
| Water | Flowing, adaptive | Sweeps, waves, displacement, wet or freezing effects |
| Earth | Heavy, grounded | Pillars, barriers, ground eruptions, powerful impacts |
| Air | Mobile, circular | Wind blades, cyclones, pulls, pushes, rapid movement |

### Open-ended element model

- Elements have stable data-defined identifiers, shared properties (for example heat, moisture, mass, and motion), and configurable behavior definitions. Core algorithms must not depend on a fixed four-element enum or a hardcoded list of named combinations.
- Treat elements as substances, forces, or other gameplay effects as appropriate. Gravity, for example, may attract or combine fields, alter their movement, and bend projectile trajectories rather than behave like a substance.
- Resolve general reactions from shared properties and compatible behavior primitives. Allow hand-authored rules to override general behavior for signature combinations. Explicitly define rule priority and tie-breaking; an unmatched combination produces no reaction by default.
- Adding an element that uses existing primitives must not require implementing a reaction for every existing element. New simulation primitives may require targeted core development when the desired behavior is genuinely new. Do not build an unrestricted scripting system simply to make every hypothetical element data-only.

### Runtime element ownership and swapping

- Players can acquire, pick up, drop, and swap elements at runtime. They carry a limited number at once; exact capacity, slot types, swap costs/cooldowns, and pickup eligibility remain balancing decisions.
- Input commands address equipped slots and actions, not named elements. Combos are element-agnostic: the equipped element supplies the effect of the relevant action. A permitted mid-combo swap can continue the chain with a different element rather than automatically resetting it.
- The core owns loadout, slot assignments, enemy-carried elements, pickups, drop rules, swap rules, and authoritative command ordering. Enemies drop their carried element when defeated; pickup and replacement decisions are resolved by the core.
- Effects already active in the world persist after an element is dropped or swapped, subject to their normal lifetime, consumption, or destruction rules. They retain their gameplay identity and ownership attribution; swapping does not retroactively recolor, cancel, or change their damage. Define when an in-progress action binds its element so that swapping cannot ambiguously alter an already committed effect.
- No visual pack or input adapter may grant elements, bypass capacity limits, or change swap/combination rules.

### Action slots and combat controls

The selected baseline is **five primary action slots**: Strike, Control, Manipulate, Dodge, and Ultimate. Ultimate is a dedicated action, not deferred or merged into Strike. Inputs address action slots rather than named elements; the active equipped element supplies the appropriate elemental effect. Dodge is a universal action that may receive elemental or upgrade modifiers.

| Action slot | Role |
| --- | --- |
| Strike | Fast elemental attacks and combo chains; a hold/charge variant may provide a heavy attack. |
| Control | Establish or sustain elemental fields, crowd control, and reaction primers. |
| Manipulate | Redirect, move, transform, or combine compatible existing fields, projectiles, and environmental sources. |
| Dodge | Responsive evasive movement, independent of the active element by default. |
| Ultimate | A dedicated, spectacular high-impact elemental ability suitable for horde combat and large reactions. |

Keep action definitions configurable and reusable across an open-ended element set. Do not hardcode the five-slot baseline as an architectural limit, or require a unique implementation for each element/action pair when shared primitives suffice. Ultimate availability, charge/cooldown/resource rules, exact ability variants, loadout capacity, touch placement, and balance remain open. A combat/reaction-charged ultimate meter is a candidate, not a finalized rule. The core owns eligibility, costs, timing, damage, combo continuity, and active effects for all actions; the presentation renders feedback and input controls. Test five-action touch usability and representative overlapping ultimate/reaction workloads on the reference iPad. Quality scaling must not change authoritative gameplay.

### Dynamic interactions

An element should be able to interact with another element already present in the game world. For example, a moving air vortex that overlaps a fire field may become a firestorm. The player should be able to discover such interactions through normal combat rather than having to select a separate combined spell.

Illustrative pair reactions (subject to gameplay testing):

| Pair | Possible result |
| --- | --- |
| Fire + Air | Firestorm |
| Fire + Water | Steam cloud |
| Fire + Earth | Lava field |
| Water + Earth | Mud field |
| Water + Air | Ice storm or freezing mist |
| Earth + Air | Sandstorm |

These are stylized gameplay rules, not a requirement for physically accurate chemistry or thermodynamics.

**Initial simulation model:** represent gameplay-relevant elements using fields, projectiles, statuses, and other spatial primitives. Detect overlap, apply data-driven reaction rules, and create or transform gameplay objects. Decorative particles do not need to be simulated individually by the gameplay core.

Use a property-driven reaction resolver with signature overrides, rather than a growing exhaustive pair table. Begin validation with bounded pair reactions and prime-and-detonate interactions; support multi-element chains as the system matures. Define reaction priority, consumption, lifetime, and safeguards against repeated or unbounded reaction cascades. Resolve simultaneous overlaps in a stable order and make outcomes testable. Full fluid simulation, material-level physics, and arbitrary terrain destruction are not initial requirements; destructible gameplay objects such as nests and containers are required.

### Roguelite run and encounter direction

The intended loop is to enter arenas or levels, fight hordes, defeat enemies to steal their elements, discover environmental element sources, prime and detonate reactions, and change the equipped loadout to extend combo chains. Between levels, players can acquire shop or implant upgrades before continuing a run. Exact run structure, economy, upgrade persistence, and win/loss conditions remain open.

Required gameplay features:

- **Prime and detonate:** establish an elemental field or status, then trigger a compatible reaction using another action or environmental source. A primed effect remains available according to its lifetime and consumption rules.
- **Element stealing and chaining:** defeat element-carrying enemies, pick up their drops, and swap mid-combo to continue with another element.
- **Arena sources and hazards:** puddles, grass, oil drums, water tanks, and similar gameplay objects may expose, store, release, or react with elements. Containers and hazards use authoritative state and supported reaction primitives.
- **Attack redirection:** compatible elemental effects can redirect enemy attacks, including projectile trajectory changes. Collision, ownership/credit, and damage behavior are core-owned; exact redirection rules are configurable gameplay decisions.

Adopted from Alien Shooter as design inspirations, not a requirement to reproduce its content or assets:

- Large enemy hordes as a defining pillar, not merely a stress-test scenario.
- Destructible spawners/nests that generate enemies and can be targeted during encounters.
- Between-level shops and implant/upgrade systems.
- Dark levels where fire provides light. Visual lighting is rendered by Godot; if illumination changes gameplay visibility, targeting, or AI, the core owns the relevant light/visibility state and rules.
- Survival/endless wave mode, with scalable encounter intensity and bounded live resources through spawn/despawn policies.

## 3. Visual and animation requirements

**Pixel art is not mandatory.** The project owner will independently explore visual direction and affordable asset-generation workflows while gameplay engine work progresses.

Potential approaches include traditional pixel art, illustrated 2D, skeletal 2D, stylized 3D, cel-shaded 3D, and 3D-derived sprites. No production rendering style or asset vendor is selected yet.

The visual direction should be chosen based on:

- Animation fluidity and consistency, especially for martial arts and chained attacks.
- Affordable, repeatable asset production, including the cost and cleanup time of accepted assets rather than merely generation price.
- Reuse of animation libraries, characters, materials, and VFX assets where practical.
- Distinct elemental motion and visual identity, not simple recolors of identical effects.
- Readable combat despite large effects, and acceptable sustained performance on the reference iPad.
- Compatibility with AI-assisted and agent-driven development workflows, preferably with reproducible tooling.

Fluidity is a first-class requirement. Design gameplay contracts to support input buffering, allowed cancel windows, facing, movement momentum, action phases, and synchronized effects. Presentation should support anticipation, release, follow-through, and transitions appropriate to the selected visual medium.

For 3D, reusable rigs and skeletal animation blending are promising. For sprite-based 2D, consistent poses, reusable motion primitives, frame metadata, and well-designed transitions are promising. Neither pipeline is mandatory until evaluated.

Magic effects should combine reusable procedural techniques where appropriate: particles, trails, expanding shockwaves, mesh or sprite effects, shaders, lighting, controlled camera shake, and layered audio. The actual visual implementation may differ for 2D and 3D. Do not assume maximum particle counts or full-screen effects alone produce satisfying gameplay.

## 4. Technology stack

| Layer | Direction | Status |
| --- | --- | --- |
| Game framework | Godot 4, stable compatible release | Selected |
| Gameplay simulation | Rust, standalone library/crate | Provisional; validate deployment |
| Godot integration | Godot-Rust (`gdext`) / GDExtension | Provisional; validate on iPad |
| Application orchestration | GDScript | Selected |
| Gameplay coordinates | Planar two-dimensional world | Selected |
| Rendering | Godot native 2D or orthographic 3D | Undecided |
| VFX | Godot GPU particles, shaders, reusable presentation primitives | Selected direction |
| Gameplay content | Versioned declarative element/property, reaction, loadout, encounter, and upgrade definitions; JSON proposed | Proposed |
| Visual content | Versioned manifests, renderer-compatible assets and effect definitions | Selected direction; format details open |
| Build and testing | Cargo, Rust tests, Godot tooling, Xcode/iOS export | Proposed |
| Asset authoring | Existing/free assets and optional AI-assisted tools | Undecided |

Rust is preferred for memory safety, native CPU performance potential, standalone testing, and a presentation-independent simulation. It is not expected to automatically improve GPU-bound VFX performance. C++ via official Godot GDExtension bindings is a fallback candidate if Rust's iPad integration is not sufficiently reliable; GDScript is also a viable baseline for comparison.

Do not finalize exact dependency versions until compatibility between Godot, `gdext`, Rust, Xcode, and iPadOS has been validated. Pin the compatible versions after validation. Do not introduce a custom rendering engine, a server, or additional implementation languages without a concrete reason.

## 5. Architecture direction

Use a modular monolith with a standalone simulation core and a thin Godot integration layer. Keep module boundaries explicit but avoid building a general-purpose game engine or introducing unnecessary services/frameworks.

```text
                  Input / UI / application (Godot + GDScript)
                                      |
                               Input commands
                                      v
                    Godot bridge (Rust / GDExtension)
                                      |
                                      v
                  +-------------------------------------+
                  | Standalone Rust gameplay core       |
                  | Movement, collision, combat, AI,    |
                  | abilities, statuses, reactions      |
                  +-------------------------------------+
                          ^                    |
                          |                    | World snapshots,
                   Gameplay packs             | gameplay events
                                               v
                             Godot bridge / presentation
                                               |
                          +--------------------+--------------------+
                          |                                         |
                 Debug renderer                          Selected production
                (placeholders)                           2D or 3D renderer
                                                                    |
                                                        Visual / audio packs
```

### 5.1 Gameplay core (Rust)

The authoritative game simulation. It should compile, run, and be tested without Godot or graphical assets.

Responsibilities:

- Game clock, fixed simulation timestep, and world state.
- Entity lifecycle, movement, facing, collision queries, and a spatial index for local neighbors, projectiles, fields, pickups, hazards, and reactions.
- Horde navigation using shared flow fields (reused across agents with compatible goals and movement constraints), including updates for relevant obstacle and arena changes. Avoid per-enemy full-path searches as the default.
- Combat phases, damage, health, cooldowns, dodge rules, ultimate eligibility and resource rules, input buffering, combo and cancel rules.
- Slot-based ability execution, data-defined elements and shared properties, elemental fields, status effects, property-driven reactions with signature overrides, and force interactions including attack redirection.
- Player and enemy element loadouts, pickups, drops, runtime swaps, combo continuity, and persistent world effects.
- Enemy behaviors, horde encounters, destructible spawners, arena hazards and containers, run/wave state, shop transactions and upgrade effects.
- Gameplay-relevant illumination/visibility when used by dark-level mechanics.
- Semantic commands, gameplay events, and render snapshots for external consumers.

Keep gameplay coordinates, entity identifiers, data structures, and timing independent of Godot scene nodes, textures, skeletons, and render-specific types. Do not maintain a second authoritative copy of gameplay state in Godot. In particular, presentation physics must not independently resolve damage or movement that the core already owns.

### 5.2 Godot bridge

Translate between Godot and the standalone Rust simulation through a narrow, documented interface. The bridge is the part of the Rust implementation that may depend on `gdext`.

- Submit player and application commands to the simulation.
- Advance or coordinate simulation ticks consistently.
- Expose batched state snapshots and gameplay events to presentation.
- Handle conversion and integration-specific lifecycle concerns.

Avoid individual cross-boundary property calls for every entity and every frame when batched data is practical. Profile actual bridge costs before optimizing further. Do not introduce multithreading initially unless justified by measurement and supported by Godot's threading constraints.

### 5.3 Godot application and presentation

Godot provides the application shell, touch/controller input handling, rendering, camera, animation, VFX, audio, and debug tooling. GDScript is the initial orchestration language.

The presentation consumes authoritative state and semantic gameplay events. It may interpolate positions and animate or display them, but visual playback must not determine whether an ability hits, a cooldown ends, or a reaction occurs.

Initially, use a simple debug renderer with shapes, arrows, field boundaries, and health/status indicators. This is enough to validate mechanics without requiring final art. Include a way to observe performance and inspect active fields, reactions, slots/loadouts, pickups, spawner state, and horde navigation.

Instanced rendering or equivalent GPU-batched instancing is required for repeated horde visuals in the selected production renderer (for example Godot MultiMesh/MultiMeshInstance2D where applicable). The approach must account for animation, depth ordering, culling, and per-instance variation as needed. A node/draw-call-per-enemy approach must not be the default horde rendering design; validate the actual selected renderer under the target workload. Rendering remains non-authoritative.

Later, implement the chosen production renderer and visual-pack loader. Switching between traditional 2D and real-time 3D requires renderer-specific work; it is not merely a change of visual pack. The standalone planar gameplay core should remain reusable in either case.

### 5.4 Gameplay packs versus visual packs

| Gameplay pack | Visual / audio pack |
| --- | --- |
| Ability IDs and rules | Character and environment appearance |
| Damage, range, timing, cooldown | Sprites or models, textures, animation clips |
| Element IDs, properties, force/field behaviors, reaction rules and overrides | Particle, trail, shader, and lighting styles |
| Status effects, enemy loadouts, pickup/drop/swap and combo rules | Sound effects and presentation metadata |
| Encounter, spawner, shop, implant and upgrade definitions | Models/sprites, icons and decorative feedback for those systems |
| Gameplay-relevant map/collision, hazard and visibility data | Decorative environment assets and visual lighting |

Gameplay packs define what happens; visual packs define how it is presented. The engine supplies reusable behavior primitives. Element definitions and reaction configuration must be data-driven, including properties and signature overrides; avoid a universal scripting or modding framework. Validate references, property values, rule priorities, and required primitives when loading gameplay packs.

Use stable semantic IDs and versioned contracts. For example, a `reaction.firestorm` event may resolve to different visual assets in different packs, while the damage, radius, and lifetime remain unchanged. Missing presentation assets should fall back to debug representations or report clear validation errors rather than changing simulation behavior.

Animation timing must follow authoritative action phases. Visual attachment points (hands, feet, body, etc.) may control decorative effect origins, but must not override authoritative hit detection or gameplay timing.

## 6. Suggested source organization

This layout is illustrative. Adjust it to fit actual tooling and project conventions while preserving the dependency boundaries.

```text
<project>/
  Cargo.toml
  crates/
    game-core/          # Pure Rust simulation; no Godot dependency
    godot-bridge/       # Native extension and integration
    pack-schema/        # Shared data contracts, if separation is useful
  godot/
    app/                # Menus and application orchestration
    input/              # Touch / controller adapters
    presentation/
      contracts/        # Semantic presentation mappings
      debug/            # Placeholder renderer
    playground/         # Combat and VFX development tools
  packs/
    gameplay/
      elemental/        # Initial elements, reactions, loadouts, encounters and upgrades
    visuals/
      debug/            # Asset-free or minimal fallback presentation
    audio/
  tests/                # Integration and regression tests as appropriate
  scripts/              # Repeatable build/export tooling
  docs/                 # Requirements, decisions, validation evidence
```

Prefer simple modules inside a crate until a separate crate has a clear purpose. A production visual pack and a production 2D/3D renderer are intentionally absent from the initial structure.

## 7. Performance and quality requirements

- Target sustained 60 FPS on a physical M1 iPad Pro; 120 FPS is a stretch target, not a release requirement.
- Use a fixed gameplay simulation rate (initially 60 Hz) and decouple rendering from simulation timing where practical.
- Maintain responsive touch input and consistent game behavior during frame-rate variation, interruption, and resume.
- Measure CPU simulation time, bridge overhead, frame-time distribution, GPU/rendering cost where observable, memory usage, and sustained thermal behavior.
- Large hordes are a gameplay requirement. **Provisional concrete benchmark target (pending owner confirmation and device validation): 300 concurrently active enemies at sustained 60 FPS on the M1 iPad Pro in a release build.** These are simulated, moving, attack-capable enemies, not only visible sprites or inactive pooled objects. Use a representative arena with shared flow-field navigation, spatial queries, collisions, enemy attacks, element drops, player combat, overlapping fields/reactions, destructible spawners, and representative layered VFX; document the exact workload and visual quality tier. A 500-active-enemy stress scenario should characterize headroom and degradation, not serve as a release promise. Run a sustained test (proposed 30 minutes) and record frame-time distribution, CPU/GPU cost, memory and thermal behavior; do not equate a short peak or average FPS with sustained success.
- Required horde architecture: shared flow-field navigation, a spatial index for local interactions, and instanced/batched rendering of repeated enemies. Profile field updates, query costs, simulation/bridge overhead, instance updates, and GPU overdraw at the target count. Keep encounter intensity and rendering quality scalable without changing combat rules or silently lowering the benchmark's active enemy count.
- Test representative simultaneous enemies, projectiles, elemental fields, reactions, and layered large-area VFX, not just isolated microbenchmarks.
- Keep effect budgets and visual quality adjustable independently of gameplay behavior. Protect targeting indicators and combat readability.
- Prefer release-build measurements on the physical reference device over desktop-only or editor-only performance claims.
- Keep automated tests for core mechanics, property-driven reactions and signature override precedence, unmatched/no-reaction behavior, reaction ordering/consumption and cascade limits, runtime loadouts and swap continuity, persistence of pre-existing effects, enemy drops, attack redirection, environmental sources, spawner destruction, flow-field updates, spatial queries, upgrades, repeated spawn/despawn, and content validation. Where practical, use repeatable inputs and seeded randomness for regression testing.

These are acceptance directions, not verified performance results. The enemy-count benchmark and stress duration are proposed engineering targets, not measured capacity or owner-approved final balance. No particle count, native-language performance improvement, or deployment reliability has been measured for this project yet.

## 8. Development boundaries and immediate direction

Engineering and visual research can proceed in parallel. The initial engineering objective is a working gameplay foundation, not finished game art.

Before committing to the Rust integration, establish a minimal physical-iPad proof of concept: Godot release export, working Rust calls, touch input, placeholder rendering, basic performance instrumentation, and repeatable build/install behavior. Document results and integration limitations. If this fails, evaluate the alternatives before committing substantial gameplay implementation to a binding-specific architecture.

After feasibility is established, proceed incrementally toward a playable debug combat sandbox covering movement, slot-based combat, runtime element pickups/swaps, elemental fields and reactions, environmental sources, enemies, horde navigation, spawners, and input. Establish the horde benchmark and test the scalability of the architecture early, without waiting for final art. Keep each milestone testable. Early focused animation/VFX experiments are useful to validate contracts; they must not require choosing the final art direction prematurely.

Do not build both production renderers, generate a large animation library, or purchase asset subscriptions before the owner selects the direction and validates the asset pipeline. The required roguelite progression, shop/implant upgrades, and endless mode remain in product scope; their detailed content and balancing can be staged independently of the visual pipeline. Do not interpret the example abilities or reaction table as final content requirements, or initial development milestones as a cap on the eventual game.

## 9. Open decisions

The following require later evaluation or project-owner approval:

- Final game name, identity, original world/lore, and characters.
- Production rendering style (2D versus 3D) and art direction.
- Asset creation, animation, rigging, and generation tools and budgets.
- Exact element additions, property schema, signature overrides, ability list, loadout capacity, swap timing/costs, pickup rules, combo behavior, and reaction balance.
- Run structure, shop economy, implant/upgrade persistence and effects, encounter progression, spawner variants, darkness/visibility mechanics, survival scaling, and balancing.
- Owner confirmation and physical-device validation of the proposed 300-active-enemy target, 500-enemy stress scenario, representative workload, and sustained benchmark duration.
- Exact touch controls and placement for the five selected actions, ultimate charging/resource rules, hold/charge behavior, camera parameters, animation formats, renderer backend, and quality tiers.
- Rust/Godot version combination, iPad deployment feasibility, and any fallback stack.
- Secondary platform release scope.

## 10. Non-negotiable architecture rules

1. Gameplay core is independently testable and does not depend on Godot or art assets.
2. Gameplay state and timing have one authoritative owner.
3. Visual and audio packs cannot change gameplay behavior.
4. Production art choices must not block initial engine development.
5. Fluid animation, responsive combat, dynamic interactions, and satisfying effects are product requirements, not optional polish.
6. Validate iPad feasibility and performance early; do not assume native code solves GPU bottlenecks.
7. Keep the codebase modular and purpose-built while allowing content scope to grow without a predetermined small-game limit. Introduce abstractions only when they solve a concrete need, including demonstrated extensibility and horde scaling requirements.
8. Elements and their properties are data-defined; general reactions use shared properties and signature overrides, with no reaction as a valid default. Do not hardcode the initial element set into the core.
9. Slot-based input, loadout, pickups, swaps, combos, enemy drops, and persistent elemental effects are core-owned; a swap must not invalidate effects already committed to the world.
10. Horde combat is a core pillar. Shared flow-field navigation, spatial indexing, and instanced/batched rendering must be part of the architecture and validated against a concrete physical-device enemy-count target.

**Success direction:** a responsive elemental roguelite action game with scalable hordes, runtime element stealing and swapping, emergent reactions, and fluid combat, whose simulation can be tested headlessly, demonstrated with debug visuals, and later brought to life through a coherent, affordable production art pipeline without rewriting its gameplay foundation.
