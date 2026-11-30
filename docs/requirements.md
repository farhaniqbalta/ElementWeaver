# Element Weaver — Requirements and architecture

**Status:** Revised requirements / architecture baseline incorporating owner decisions  
**Audience:** Local implementation agent and project owner  
**Project:** Element Weaver

**Primary target:** iPadOS (M1 iPad Pro as reference hardware)

> This document establishes the intended product, technical direction, architecture boundaries, and constraints. It is not a detailed implementation plan or a commitment to a final art style. Use it as the source of direction when proposing development tasks and technical decisions.

## 1. Product vision

Build a responsive single-player, offline, top-down elemental action game for iPadOS. The primary experience is relaxing magical destruction, satisfying ordinary combat and surprising elemental discovery. Free combat sandbox and endless survival are first-class modes with flexible sessions, voluntary replay and no mandatory grinding. See the [game design](game-design.md) for the experience and [decision register](design-decisions.md) for approval status.

- Support fluid touches for movement, casting, positioning and dodging. Keep ordinary casting free of mana and element depletion.
- Make dense vulnerable hordes enjoyable to clear while tuning attack pressure and escape space independently. Avoid default elemental resistance requirements.
- Preserve readable threats and targeting, strong impacts, distinctive elemental motion and reduced-effects accessibility.
- Support solo combat with no prerequisite progression, companion or environmental source. Optional sources and companions expand combinations.
- Keep offline gameplay independent of network services. Secondary platform releases remain open.

## 2. Elemental combat direction

The initial gameplay pack develops distinct Fire, Water, Earth and Air identities using the five action slots. Select specific abilities and interaction chains after R5.1. Compare hold-to-repeat with current hold-to-heavy before deciding the final Strike behaviour. The two-element provisional baseline is subject to a comparison against three.

**Combat fantasy ([R51-C01](design-decisions.md#r51-c01), owner-approved):** Avatar-inspired elemental bending, not projectile shooting. Ordinary Strike has meaningful reach and varied, element-specific geometry (sweeping, extending, travelling, expanding, remote). It is expressed through reusable core-owned primitives: authoritative geometry drives both hits and placeholder presentation, and decoration never stands in for missing gameplay behaviour. No fluid, per-particle or unrestricted physics simulation, and no spell scripting.

### Open-ended element model

- Elements have stable data-defined identifiers, shared properties (for example heat, moisture, mass, and motion), and configurable behavior definitions. Core algorithms must not depend on a fixed four-element enum or a hardcoded list of named combinations.
- Treat elements as substances, forces, or other gameplay effects as appropriate. Gravity, for example, may attract or combine fields, alter their movement, and bend projectile trajectories rather than behave like a substance.
- Resolve general reactions from shared properties and compatible behavior primitives. Allow hand-authored rules to override general behavior for signature combinations. Explicitly define rule priority and tie-breaking; an unmatched combination produces no reaction by default.
- Adding an element that uses existing primitives must not require implementing a reaction for every existing element. New simulation primitives may require targeted core development when the desired behavior is genuinely new. Do not build an unrestricted scripting system simply to make every hypothetical element data-only.

### Runtime element ownership and swapping

- Support intentional runtime loadout switching. Evaluate occasional acquisition from special enemies and require explicit replacement at capacity. Exact capacity, drop and pickup policy, swap cost and timing remain open.
- Input commands address equipped slots and actions, not named elements. Combos are element-agnostic: the equipped element supplies the effect of the relevant action. A permitted mid-combo swap can continue the chain with a different element rather than automatically resetting it.
- The core owns loadout, slot assignments, enemy-carried elements, pickups, drop rules, swap rules, and authoritative command ordering. The core resolves eligible drops, pickups and replacement decisions from the selected rules.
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

**Ultimate ([R51-C02](design-decisions.md#r51-c02), approved direction):** each element's variant is a distinct battlefield-scale technique built from data and reusable core primitives. Its own damage does not recharge the meter; reactions and Manipulate do. Persistent effects are bounded, keep their element, owner, team and credit after a swap or death, and never lock the player.

Keep action definitions configurable and reusable across an open-ended element set. Do not hardcode the five-slot baseline as an architectural limit, or require a unique implementation for each element/action pair when shared primitives suffice. Ultimate availability, charge/cooldown/resource rules, exact ability variants, loadout capacity, touch placement, and balance remain open. A combat/reaction-charged ultimate meter is a candidate, not a finalized rule. The core owns eligibility, costs, timing, damage, combo continuity, and active effects for all actions; the presentation renders feedback and input controls. Test five-action touch usability and representative overlapping ultimate/reaction workloads on the reference iPad. Quality scaling must not change authoritative gameplay.

### Dynamic interactions

Enable players to discover meaningful spatial interactions between existing magical effects through normal play. Use property-driven rules and curated signature interactions. Selected products persist and respond to deliberate manipulation. Advanced chains create a further consequence with a distinct tactical use. Keep recipes hidden and support an optional journal of significant discoveries. Treat derived phenomena primarily as reaction products. Each playable discipline needs independent justification.

Use fields, projectiles, statuses, forces and fixed reaction primitives. Resolve participant roles, eligibility, priority and stable ordering. Bound candidate detection, queued work, processing and cascades. Define lifetime, consumption, ownership, team and attribution even when the source changes or despawns. Compatible attacks can be redirected through core-owned trajectory, collision, team and credit rules.

### Modes, environment and progression

- Bring a narrow authored source interaction into the prototype before M6.5. Expand source vocabulary and limited destructibles at M9 where play supports them. Mechanical illumination and visibility-dependent targeting or AI require a later decision and ADR.
- Keep the sandbox accessible without advancement incentives. Investigate survival capability growth and varied pressure through R8.1. Prefer behaviour-changing upgrade candidates. Permanent progression and detailed shop and reward structures remain unresolved.
- Preserve the optional autonomous companion requirements in [addendum 001](requirements-addendum-001-companion.md), including player agency protection. Obtain an owner decision on recovery and expiry before lifecycle implementation.
- Complete the [M6.5 vertical slice](milestones/M6.5-vertical-slice.md) three-level discovery and reward-free validation under [ADR 0009](decisions/0009-gameplay-quality-gates.md) before dependent expansion.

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
| Gameplay simulation | Rust, standalone library/crate | Selected and validated on reference iPad |
| Godot integration | Godot-Rust (`gdext`) / GDExtension | Selected and validated on reference iPad |
| Application orchestration | GDScript | Selected |
| Gameplay coordinates | Planar two-dimensional world | Selected |
| Rendering | Godot native 2D or orthographic 3D | Undecided |
| VFX | Godot GPU particles, shaders, reusable presentation primitives | Selected direction |
| Gameplay content | Versioned declarative element/property, reaction, loadout, encounter, and upgrade definitions in JSON | Selected |
| Visual content | Versioned manifests, renderer-compatible assets and effect definitions | Selected direction; format details open |
| Build and testing | Cargo, Rust tests, Godot tooling, Xcode/iOS export | Selected |
| Asset authoring | Existing/free assets and optional AI-assisted tools | Undecided |

[ADR 0002](decisions/0002-toolchain-versions.md) records the pinned toolchain and completed M1 device check. Rust provides an independent simulation and leaves GPU-bound presentation costs to be measured on device.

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
- The [M7 sustained gate](milestones/M7-hordes-full.md) uses 300 concurrently active, attack-capable enemies in representative release combat on the physical M1 iPad Pro. Require frame p99 ≤ 16.7 ms, ≤ 1% of frames over the 16.7 ms budget, sim tick p99 ≤ 4 ms and flat memory over 30 minutes. Record screen Hz and thermal state each minute. Characterize 500 separately.
- Include shared navigation, active melee and ranged attacks, field/projectile/reaction load, spawn churn, drops, combat feedback and representative presentation. Record the exact workload and tier. Label any stand-in team workload, rerun the relevant gate with real companions after M8, and rerun with production presentation once selected.
- [M4](milestones/M4-horde-slice.md) establishes attack-capable 300-enemy characterization, concentrated-crowd testing and a separate 500-enemy stress run. Rerun the horde benchmark on device at subsequent checkpoints. Tune designed encounters by play evidence.
- Required horde architecture: shared flow-field navigation, a spatial index for local interactions, and instanced/batched rendering of repeated enemies. Profile field updates, query costs, simulation/bridge overhead, instance updates, and GPU overdraw at the target count. Keep encounter intensity and rendering quality scalable without changing combat rules or silently lowering the benchmark's active enemy count.
- Test representative simultaneous enemies, projectiles, elemental fields, reactions, and layered large-area VFX, not just isolated microbenchmarks.
- Keep effect budgets and visual quality adjustable independently of gameplay behavior. Protect targeting indicators and combat readability.
- Prefer release-build measurements on the physical reference device over desktop-only or editor-only performance claims.
- Keep automated tests for core mechanics, property-driven reactions and signature override precedence, unmatched/no-reaction behavior, reaction ordering/consumption and cascade limits, runtime loadouts and swap continuity, persistence of pre-existing effects, enemy drops, attack redirection, environmental sources, spawner destruction, flow-field updates, spatial queries, upgrades, repeated spawn/despawn, and content validation. Where practical, use repeatable inputs and seeded randomness for regression testing.

The [M1](bench/m1-poc.md), [M2](bench/m2-core-sim.md) and [M3b](bench/m3b-actions.md) records measure historical mover or bouncer workloads. Sustained representative combat acceptance remains pending.

## 8. Development boundaries and immediate direction

M0–M4 are complete. Follow the [roadmap](roadmap.md). M4 balancing is deferred to the M6.5 gameplay gate; R5.1 precedes M5. Use usable placeholder feedback throughout, with each gameplay gate alongside its engineering and device evidence. Select the production renderer and production asset workflow through matched representative samples, measured device cost and authoring practicality.

Keep new capabilities tied to concrete gameplay evidence and separate planning. Exclude general-purpose scripting, arbitrary effect graphs, full material or fluid simulation, GPU-authoritative gameplay, per-enemy pathfinding, speculative multithreading, a second production renderer, broad procedural generation, and advanced physical destruction from the initial roadmap.

## 9. Open decisions

See the [decision register](design-decisions.md) for content, control, encounter, lifecycle, visibility, mode progression and presentation decisions and their review windows.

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
