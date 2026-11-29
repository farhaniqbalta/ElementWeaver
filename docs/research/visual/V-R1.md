# ElementWeaver — Visual Engine & Technology Research

iturn813024image0turn813024image2turn813024image4turn813024image6

## Executive summary

**Recommendation:** prototype a **stylised orthographic 3D presentation built primarily from native Godot 4.7 facilities, with skeletal animation for the player and low-count focal actors, GPU-instanced vertex-animation-texture or similarly baked animation for the mass horde, and simulation-driven procedural meshes plus native GPU particles/shaders for magic**. Treat this as a *candidate architecture*, not a production-art decision. Maintain a **3D-derived sprite fallback** using the same source rigs and animations if sustained M1 iPad testing shows that real-time 3D transparency, lighting or animation costs cannot meet the production workload.

This is not a recommendation for “3D because 3D looks better”. It is a recommendation because ElementWeaver's hardest combined requirements—fluid martial-arts animation, deformable and redirected magic, dark scenes illuminated by spells, expansion to new elements, low manual art labour, and replaceable presentation—align unusually well with reusable 3D rigs, animation retargeting and procedural geometry. Godot 4.7 provides native humanoid retargeting, animation blending, GPU particles, procedural meshes, MultiMesh instancing, native Metal on iOS and automatic shader-pipeline precompilation mechanisms. citeturn158106search4turn398403search1turn158106search0turn178326search4turn158106search2turn911750search1turn967917search1

The recommendation is **not yet device-proven**. The repository's current M1/M2/M3b measurements establish that the Rust/GDExtension simulation and transform-upload architecture have considerable CPU headroom under placeholder workloads, but those workloads are deliberately unlike the required final case. M3b's 300-entity run measured 80 µs average/114 µs p99 simulation time per tick, 52 µs average/91 µs p99 buffer time and 8.75 ms p99 frame time on the M1 iPad, but the benchmark explicitly contains *bouncers with no actions or feedback*, lasts only five measured seconds after a one-second warm-up, and does not characterise thermal behaviour or representative rendering. The project roadmap itself separates the future attack-capable 300/500 workload from these historical bouncer tests. citeturn352076view2turn612569view2turn131375view2

The repository state checked on **29 November 2026** still matches the supplied preflight: `main` reports M0–M3b complete and M4 awaiting explicit implementation authorisation; the pinned stack is Godot 4.7.2, Rust 1.100.0 and `gdext` 0.5.6 with the Godot 4.7 API; the current project selects the Mobile renderer, 1366×1024 logical viewport, `canvas_items` stretch and ETC2/ASTC texture import. citeturn963955view0turn612569view0turn612569view1 The public `main` README and worklog observed during this research do not indicate a later implementation milestone than the pinned commit `37f0fa0450230f6abb3b417cad131c682e272b05`. citeturn963955view0turn963955view1

The strongest architectural constraint is therefore not “2D versus 3D”; it is that **presentation must consume authoritative state rather than become a second simulation**. The repository requires gameplay timing, positions, hitstop, knockback, effects and reactions to remain core-owned, while flashes, trails, telegraphs, camera work and other presentation effects remain replaceable and non-authoritative. citeturn131375view0turn131375view3 This fits a rendering design in which the Rust core exposes compact field geometry, transforms, state identifiers and events, while the visual pack turns those into ribbons, meshes, particle attractors, decals, lights and animation parameters.

My weighted decision matrix gives the proposed real-time 3D/VAT stack **4.31/5**, the 3D-derived sprite stack **4.16/5**, and native skeletal/procedural 2D **3.81/5**. Those scores are **engineering estimates**, not benchmark results. The ranking is narrow enough that the first two stacks should be tested against the same seven scenarios before production art money is committed.

## Repository constraints and visual technology landscape

### What the repository actually establishes

ElementWeaver is architected as an offline, top-down iPad game with a standalone Rust simulation behind a thin Godot/GDExtension bridge. Gameplay coordinates are planar and rendering is explicitly undecided between native 2D and orthographic 3D. Visual content is intended to be versioned and renderer-compatible rather than entangled with gameplay packs. citeturn131375view0

The design also makes presentation unusually demanding. Effects may persist after loadout swaps; selected reaction products remain spatially interactive; the Manipulate action can redirect, move, transform or combine existing effects; future disciplines such as gravity can act as forces rather than merely recoloured substances. citeturn131375view0turn131375view1 R11.1 explicitly calls for reactions that travel, reshape existing magic and alter routes, and asks presentation experiments to preserve equal timing, footprints and gameplay semantics while measuring readability and real frame pacing on the physical M1 iPad. citeturn352076view3

That rules out an important class of superficially attractive solutions: a VFX system that is excellent at playing canned explosions but poor at accepting changing paths, boundaries, masks and state transitions from the gameplay core cannot be the foundation of ElementWeaver's magic. It can still be useful as an **ornament layer**.

### Comparative framework

The following criteria are used throughout. The weights are discretionary and should be treated as an owner-reviewable research decision, not a project requirement.

| Criterion | Weight | Why it matters |
|---|---:|---|
| Magical expressiveness and runtime manipulability | 25% | Persistent streams, fronts, fields, tornadoes and reactions are the game's main differentiator. |
| 300-enemy iPad performance risk | 20% | 60 FPS on physical M1 hardware is non-negotiable; 500 is a separate stress case. |
| Sustainable asset production | 20% | Solo software-engineer workflow makes manual frame creation and bespoke rigging costly. |
| Character-animation quality | 15% | Martial-arts timing and multidirectional transitions are first-class requirements. |
| Maintainability and pack replaceability | 10% | Presentation should evolve without rewriting simulation. |
| Combat readability/accessibility | 5% | Dense magic must not obscure threats, targeting or routes. |
| Licensing/dependency risk | 5% | Core production should not depend on fragile or restrictive middleware. |

These weights deliberately favour *expressiveness and production sustainability over fidelity*. Increasing the performance weight to 30% and reducing expressiveness to 15% would make the pre-rendered sprite stack slightly more attractive; increasing animation quality would strengthen real-time 3D.

### Rendering architecture comparison

| Architecture | Runtime profile | Animation | Asset-production burden | Magic compatibility | Main risk | Phase-1 view |
|---|---|---|---|---|---|---|
| Traditional frame-based 2D sprites | Low CPU; potentially high fill-rate/texture memory with many large transparent sprites | Excellent if enough frames exist; expensive to author multidirectionally | **High** without a 3D source pipeline | Strong for stylised overlays; weak for arbitrary changing form unless procedural layers are added | Frame-count explosion and consistency | Reject as primary authoring method |
| Native skeletal 2D | Moderate per-character CPU/deformation; atlas-friendly | Good blending; Godot supports Skeleton2D and AnimationTree | Medium-high: cut-up artwork, weighting and deformation cleanup remain manual | Good with procedural CanvasItem shaders/lines | Deformation quality and art-rig labour | Viable shortlist |
| Procedural/minimalist 2D | Very low asset burden; runtime depends on shader/overdraw | Procedural motion easy, expressive characters hard | **Low** | Excellent for fields, fronts and abstract magic | Characters may look visually under-produced | Strong subsystem, weak complete style |
| 3D-derived sprite sheets | Excellent runtime predictability; texture-memory/overdraw trade-off | Fluid source animation but discrete rendered views | Medium initial pipeline, low repeat cost | 2D magic remains procedural; dynamic relighting of characters limited | Angle/frame atlas size | Strong fallback/shortlist |
| Fully skeletal real-time 3D for every actor | Highest flexibility | Excellent | Medium once reusable rigs exist | Excellent | 300 independent skeletons, materials and transparent VFX are unproven on M1 | Do **not** adopt without LOD/baking |
| Stylised 3D + baked/VAT horde | Low draw-call count possible; shader/texture cost must be measured | Excellent player; baked horde animation has limited transitions | Medium, automatable | Excellent | VAT texture bandwidth, transparency and lighting | **Lead shortlist** |
| Mixed 3D world + billboard/sprite horde | Intermediate | Hero fluid; horde discrete | Medium, same 3D source assets can feed both | Excellent 3D magic | Sorting/style cohesion | Strong contingency |

Godot's own documentation supports the performance rationale behind the instanced options: `MultiMesh` exists specifically to draw many mesh instances with very low submission overhead and can draw thousands of instances in a single draw call, though a MultiMesh is culled as one object and shares per-object light limits. citeturn158106search2 `MultiMeshInstance2D` likewise exists for high-volume 2D rendering and can reduce fill-rate waste when geometry more closely follows opaque sprite shapes. citeturn158106search3

Sprite-based rendering is not automatically cheap. Godot notes that large transparent regions are still rasterised and can be costly on mobile, especially when many transparent layers overlap; converting sprites to tighter 2D meshes can reduce that fill-rate usage. citeturn967917search3 The equivalent 3D problem is transparent-material overdraw and sorting: Godot's optimisation documentation recommends minimising transparent objects and warns that mobile lighting and shadows can be expensive. citeturn967917search2

### Character-animation approaches

Native Godot 3D is materially stronger here than it was in early Godot 4 releases. The 4.7 importer supports `SkeletonProfileHumanoid`-based retargeting, automated bone-name mapping and rest-pose normalisation, allowing a common animation library to be shared across compatible rigs. citeturn158106search4 `AnimationTree` supports state machines, 1D/2D blend spaces, filtered layered blends and cycle synchronisation in both 2D and 3D. citeturn398403search1 This is a good fit for locomotion direction, attack phase transitions, upper/lower-body overlays and animation-speed matching to core-owned action phases.

For 2D, Godot's own skeletal system is built in and described as performance-oriented, but producing a good rig still requires separating artwork, constructing bones, defining polygon meshes and painting weights; Godot's documentation shows that deformation often needs manually placed internal vertices and triangulation corrections. citeturn398403search0 That manual cleanup is the main reason native skeletal 2D does not win this study despite having low runtime complexity.

Adobe Mixamo remains useful as a source of **authoring-time** humanoid animations: Adobe says its characters and animations may be used royalty-free in games, and its automatic rigging/animation library is for bipedal humanoids. citeturn479646search0 It should be treated as an optional source, not a production dependency: assets should be downloaded, versioned locally and retargeted into the project's canonical skeleton. The game itself would remain offline.

Blender is therefore **optional for native skeletal 2D, practically necessary for a maintainable 3D/VAT or 3D-derived-sprite pipeline, and unnecessary at runtime**. It can run without a UI and execute Python scripts or batch renders from the command line, making deterministic sprite-sheet rendering, animation cleanup, LOD generation and asset conversion agent-friendly. citeturn479646search1turn479646search2 Godot recommends glTF 2.0 for 3D interchange and can import `.blend` files by invoking Blender's glTF exporter, although explicit `.glb` artefacts are preferable for reproducible CI boundaries. citeturn479646search3

## Magic VFX, horde rendering and verified references

### Native Godot should be the foundation

Godot 4.7's GPU particles support particle process materials or custom particle shaders, subemitters, trails and collisions. In 3D, particles can also respond to moving attractors and vector-field textures. citeturn158106search0turn178326search0turn178326search1 This is valuable for embers, droplets, dust, debris, wisps and secondary motion, but GPU particles should **not** be the canonical representation of a stream, tornado or gameplay field: they cannot safely feed authoritative state back to the Rust simulation, and the repository explicitly forbids presentation from controlling gameplay. citeturn131375view3

For persistent magic, use a two-layer model:

**Structural layer:** core-provided geometry/state rendered as procedural ribbons, discs, meshes, masks, decals or signed fields. Godot provides `Line2D`, `ArrayMesh` and `ImmediateMesh`; `ImmediateMesh` is explicitly intended for simple geometry that changes each frame. citeturn178326search2turn178326search3turn178326search4

**Decorative layer:** GPU particles, shader distortion/noise, trails, decals, lights, sound and camera response sampled from that structural representation. These may be aggressively quality-scaled without altering gameplay.

That split directly supports ElementWeaver's architecture and makes a redirected water stream fundamentally different from “a beam particle effect”: the core owns the polyline/width/flow semantics; presentation rebuilds or deforms a ribbon around it, scrolls a water material along it and emits droplets tangentially. A transformation such as water becoming steam switches the structural visual class and spawns a bounded steam-particle layer without changing gameplay ordering.

### Element technique palette

**Fire:** low-poly/noise-distorted emissive ribbon or shell, additive/scissored sparks, small local light budget and heat-distortion only at high quality. Fire can expose temperature/intensity parameters but should avoid large stacked alpha sheets.

**Water:** structural ribbon/tube driven from authoritative points, scrolling normal/noise flow, foam crest particles and droplets. In 2D, `Line2D` already supports width curves and tiled textures; in 3D a low-segment procedural ribbon is more flexible. citeturn178326search2turn178326search4

**Earth:** geometry-first presentation—instanced shards, ring/front meshes, decals and dust. It is the least dependent on transparency and therefore useful as a performance baseline.

**Air:** sparse distortion/ribbons, moving contour geometry and dust/debris tracers rather than trying to render “air” as dense translucent particles. A tornado should have one or a few controlled structural helices/shells plus decorative particles, not thousands of independent transparent sprites.

**Gravity/force:** visualise the authoritative force region with lensing, orbiting debris, curved traces or particle flow. Godot's 3D particle attractors and vector fields are useful *visual mirrors* of core-owned force geometry; they can be moved and rescaled at runtime, and vector fields allow spatially varying particle directions. citeturn178326search0turn178326search1 Godot warns that particle turbulence is GPU-expensive and specifically suggests caution on mobile, so turbulence should be an optional detail layer rather than a default technique. citeturn178326search6

### Effekseer

Effekseer for Godot 4 is a real GDExtension plugin with prebuilt iOS support and an external authoring tool. citeturn558670search0turn139903search1 Its project-level controls include maximum instances, rectangles and draw calls, which is useful for explicit VFX budgeting. citeturn139903search8 Its runtime is MIT-licensed. citeturn260342search2

However, I recommend **optional use for authored bursts/ultimates, not the foundational persistent-magic representation**. The strongest reason is architectural: Effekseer primarily plays authored effect graphs, whereas ElementWeaver needs topology and state that can change continuously from simulation. A second reason is version/support ambiguity: the 1.80.5.1 release notes say Godot support was updated and mention GPU particles, while Effekseer's current GPU-particle tool documentation still lists the Godot target as unsupported. citeturn139903search4turn139903search2 That discrepancy is a prototype blocker, not something to assume away.

### pixelfx and pixelfx-godot

`patch-gg/pixelfx` is a code-generated library of 244 pixel-art effects that can export sprite sheets, and `winkidney/pixelfx-godot` ports the library to Godot with a Claude-oriented workflow. citeturn558670search2turn558670search3 The Godot port reports that live GDScript evaluation ranges from roughly 0.2–20 ms per effect, with baked SpriteFrames recommended to turn that into a one-time generation cost. citeturn558670search3

It is therefore attractive as an **offline procedural texture/sprite generator** and as evidence that agent-driven effect generation can be reproducible, but it is unsuitable as ElementWeaver's primary runtime magic system unless the production art direction deliberately adopts pixel art. Its strongest contribution here is the pipeline idea: generate/iterate effects as code, bake them, then ship conventional resources.

### GDQuest and community libraries

GDQuest's Godot 4 VFX assets provide reusable Godot-native particle/shader examples, but the repository's licensing is mixed: Godot-generated source/shaders are MIT, while bundled art assets are CC-BY-NC-SA 4.0. citeturn558670search4 That makes the code useful as a study/reference but the non-commercial art unsuitable for a commercial production pack unless replaced. GDQuest's shader repository also contains useful examples such as top-down water, shockwaves, stylised fire and particle-to-material communication, though it notes that its Godot 4 port is still in progress. citeturn558670search5

### Horde rendering

For **2D hordes**, the strongest low-risk path is atlas animation plus `MultiMeshInstance2D`, with animation frame index encoded in instance custom data and a shader selecting an atlas tile. This removes hundreds of scene-node draw submissions while retaining per-instance position, facing, tint and animation phase. Godot specifically documents `MultiMeshInstance2D` as a higher-performance alternative for many sprites. citeturn158106search3

For **3D hordes**, ordinary `Skeleton3D` animation on 300 actors is the high-flexibility but high-risk baseline. The intended optimisation is to retain full skeletons for the player, bosses and a small near/focal cohort, while converting mass enemies to baked animation.

A current open-source implementation, [antzGames/Godot_Vertex_Animation_Textures_Plugin](https://github.com/antzGames/Godot_Vertex_Animation_Textures_Plugin), extends `MultiMeshInstance3D` with per-instance VAT animation. It supports multiple baked tracks, unique track/FPS per instance and interpolation, but explicitly does **not** support blending between animation tracks; it also reserves `custom_data`/instance colour and imposes an 8192-vertex and 8192-combined-frame ceiling. citeturn479646search6 It is a useful prototype/reference, **not a production dependency recommendation**. Its limitations tell us exactly what an ElementWeaver horde VAT experiment must test: state-transition popping, memory bandwidth, per-instance event timing and shader cost.

Godot's `MultiMesh` limitation that all instances share one culling object and the same maximum-light-per-object restriction matters here. citeturn158106search2 The practical response is to partition the arena into several spatial MultiMeshes rather than one world-sized batch, and to avoid expecting hundreds of horde instances to receive many independent dynamic lights.

### Verified references and lessons

The following references are useful because their demonstrated technology is documented by the project itself; no inference about proprietary game technology is required.

| Reference | Verified use | ElementWeaver lesson |
|---|---|---|
| [Godot 3D Particles Demo](https://godotengine.org/asset-library/asset/2745) | Native GPU particles; official demo | Baseline subemitters, collisions, trails and attractors before buying middleware. citeturn158106search0turn178326search5 |
| [EffekseerForGodot4](https://github.com/effekseer/EffekseerForGodot4) | GDExtension effect runtime, iOS support | Good authored-effect comparison; benchmark plugin overhead and feature compatibility rather than assuming parity with native particles. citeturn558670search0turn139903search1 |
| [Godot VAT MultiMesh plugin](https://github.com/antzGames/Godot_Vertex_Animation_Textures_Plugin) | Instanced VAT animation on MultiMesh | Direct reference for the 300-enemy baked-animation experiment. citeturn479646search6 |
| [Spine Godot runtime](https://esotericsoftware.com/spine-godot) | 2D/3D Spine playback, AnimationPlayer integration, interactive benchmark | Useful performance comparator for skeletal 2D, but licensing/runtime dependence is heavier than native Godot. citeturn398403search2 |
| [pixelfx](https://github.com/patch-gg/pixelfx) / [pixelfx-godot](https://github.com/winkidney/pixelfx-godot) | Code-generated/bakeable sprite VFX | Strong example of agent-driven procedural asset authoring; style-specific. citeturn558670search2turn558670search3 |
| [GDQuest Godot 4 VFX](https://github.com/gdquest-demos/godot-4-VFX-assets) | Native particle/shader examples | Technique reference; audit asset licences individually. citeturn558670search4 |
| [Godot AnimationTree documentation](https://docs.godotengine.org/en/4.7/tutorials/animation/animation_tree.html) | Native blend/state-machine system | Prototype locomotion/attack blending without adding middleware. citeturn398403search1 |
| [Godot humanoid retargeting](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html) | Native rig retargeting | Build one canonical skeleton/profile and buy/generate motion around it. citeturn158106search4 |

## Asset production, licensing and maintenance economics

### Recommended production workflow

The most sustainable 3D workflow is:

**source model or purchased stylised base → canonical humanoid rig → reusable animation library → Godot retarget/import → automatic LOD/VAT/sprite derivation → presentation manifest**.

Animation sources can combine licensed packs, Mixamo, hand-authored correction and later AI-assisted motion. Mixamo is suitable for generic locomotion and martial-arts starting material but is humanoid-only. citeturn479646search0 Hero/signature moves will still need cleanup because “usable motion” is not synonymous with good combat timing.

Blender should be treated as a **build-time compiler for visual assets**, not as a manual DCC bottleneck. Its command-line and Python facilities support headless scripted processing. citeturn479646search1turn479646search2 The same rig/animation can therefore emit:

- a full skeletal `.glb` for the player or boss;
- a simplified/VAT mesh for mass enemies;
- eight- or sixteen-direction sprite sheets for a fallback renderer;
- thumbnails and automated turntable renders for visual regression;
- collision-independent attachment metadata such as hand sockets and weapon origins.

That is much more valuable to an AI-assisted engineer than a pipeline whose only output is manually painted final frames.

### AI and MCP

MCP should be considered an **authoring convenience**, never a required build dependency. Current Godot community MCP servers can run Godot headlessly, inspect scenes, execute tests and take runtime screenshots; for example `OREBRON/godot-mcp` explicitly supports Godot 4.4+ and reports development testing against 4.7.2. citeturn988313search4 Godot itself already supports headless import, script execution and command-line export, which should remain the canonical automation surface. citeturn988313search6turn988313search8

Likewise, Blender's own command-line/Python API is a more stable automation contract than any third-party MCP. As of the cited 2026 survey there was no Blender Foundation-published MCP server, so MCP integrations should be pinned and reviewed like any other code-execution tool. citeturn988313search0

### Generation cost versus usable-asset cost

This distinction is important enough to make explicit:

| Asset operation | Raw generation cost | Usable production cost | Frequent hidden work |
|---|---|---|---|
| AI concept image | Very low | Medium | Style matching, orthographic consistency, legal/source review |
| AI 3D model | Low–medium | Medium–high | Topology, UVs, materials, rig compatibility, LOD |
| Mixamo motion | Free service | Low–medium | Foot sliding, timing, root motion, attack contacts |
| Purchased rigged character | Low | Medium | Skeleton normalisation, material simplification, silhouette consistency |
| Generated 2D sprite frames | Low | High if multidirectional | Pose drift, costume drift, silhouette cleanup, missing transition frames |
| Procedural VFX | Medium initial | Low repeat | Mobile shader budget, overdraw/readability tuning |
| VAT bake | Medium initial tooling | Low repeat | Transition design, texture size, compatibility checks |
| Pre-rendered 3D sprites | Medium tooling | Low repeat | Atlas/mip/angle management, sorting and light consistency |

These are **engineering estimates**, not vendor price claims. The key conclusion is that AI generation reduces *first draft* cost far more than it reduces *consistency and optimisation* cost. That favours workflows in which one approved source asset can automatically generate multiple runtime representations.

### Licensing and dependencies

| Technology | Licence/dependency finding | Recommendation |
|---|---|---|
| Godot | MIT; attribution obligations apply to engine/third-party components. citeturn260342search0turn260342search3 | Core production dependency; low risk |
| Blender | GPL applies to Blender itself; Blender states artwork/output is yours to use. citeturn260342search7turn260342search18 | Build-time tool; acceptable |
| Effekseer runtime | MIT. citeturn260342search2 | Optional authored-VFX experiment |
| Effekseer contributed effects | Site says almost all are CC0; each asset still needs its own manifest check. citeturn260342search36 | Safe source only after per-asset verification |
| pixelfx / Godot port | MIT code/effects according to project. citeturn558670search3 | Useful generator/reference |
| GDQuest VFX | Code/shaders MIT, bundled art CC-BY-NC-SA 4.0. citeturn558670search4 | Reference code; do not casually ship bundled NC assets |
| Spine runtime | Separate Spine runtime/editor licensing applies; current licence includes a revenue threshold. citeturn398403search2turn260342search25 | Avoid as default unless native 2D prototype proves inadequate |
| Mixamo assets | Adobe says characters/animations may be used royalty-free in games. citeturn479646search0 | Authoring-time source; archive locally |

### Development and maintenance estimate

These estimates assume one experienced software engineer with AI assistance, using marketplace/source assets rather than making production art from scratch. They exclude gameplay implementation and all owner review time.

| Stack | Phase-1 matched prototype | Production pipeline hardening | New humanoid enemy after pipeline | New element visual family | Maintenance risk |
|---|---:|---:|---:|---:|---|
| Stylised 3D + skeletal hero + VAT horde | **3–5 engineer-weeks** | **4–8 weeks** | **0.5–2 days** plus art QA | **3–8 days** for reusable primitives + tuning | Medium |
| 3D-derived sprite characters + procedural 2D | **3–5 weeks** | **3–6 weeks** | **1–3 days** including bake/atlas QA | **3–7 days** | Low–medium |
| Native skeletal/procedural 2D | **3–6 weeks** | **5–10 weeks** | **2–5 days** if artwork already exists | **2–6 days** | Medium |
| Hand-drawn/frame-based 2D | **2–4 weeks** for placeholders | potentially very high | **days to weeks** | variable | High content cost |

The apparent irony is that real-time 3D has the highest technical ceiling but may have the **lower marginal content cost**, because skeletons, animation libraries and material families are reusable. Traditional 2D has the simplest renderer but can become the most expensive content factory.

## Shortlisted complete visual stacks and scenario comparison

### Stack Alpha — Stylised orthographic 3D with baked horde animation

**World and characters:** orthographic 3D, simple opaque/stylised materials; skeletal player and focal enemies; VAT/MultiMesh mass enemies.  
**Magic:** core-driven procedural ribbons/meshes + native GPUParticles3D + bounded local lights; particle attractors only for decorative force motion.  
**Animation:** Godot retargeting + AnimationTree; Blender canonical rig and VAT bake.  
**Asset pipeline:** glTF/GLB source, scriptable Blender transforms, automated LOD/VAT exports.  
**Lighting:** one main environment light, spell lights with strict budget/distance fade, emissive materials carrying most of the spectacle.

This architecture takes advantage of Godot's Mobile renderer rather than relying on Forward+-only automatic instancing; explicit MultiMesh is important because Godot documents automatic 3D instancing as Forward+-only. citeturn967917search2 Godot 4.7's native Metal driver works with the Mobile renderer on Apple hardware, and iOS defaults to the Metal rendering-device driver in current Godot settings. citeturn911750search0turn911750search1

**Scenario fit:** ordinary attacks are excellent because animation contacts, sockets and 3D trails remain continuous. Tornadoes and redirected water are excellent because geometry can deform continuously. Effect transformation is excellent because materials/geometry classes can change in place. Ultimates are excellent but likely GPU-fill-rate limited. Three hundred enemies are promising only with VAT/LOD batching; full skeletons for all 300 are not recommended. Dark magic lighting is strongest of the three stacks, but dynamic shadowed lights must remain tightly budgeted.

### Stack Beta — 3D-authored, pre-rendered directional sprites plus procedural 2D

**World and characters:** conventional Godot 2D; characters originate as 3D rigs but are batch-rendered to directional sprite atlases.  
**Horde:** `MultiMeshInstance2D` atlas animation with per-instance phase/direction.  
**Magic:** procedural CanvasItem shaders, `Line2D`/polygon meshes, GPUParticles2D and baked flipbooks.  
**Animation:** Blender/Mixamo source rig; no runtime skeleton for mass characters.  
**Lighting:** 2D lights/emissive overlays or deliberately fake rim/glow layers rather than realistic dynamic relighting.

This is the most defensible **performance fallback** because runtime work is simple and predictable while animation production still benefits from reusable 3D source assets. Godot's 2D renderer performs lighting in a single pass, but overdraw remains a concern for large transparent effects. citeturn967917search5turn967917search3

**Scenario fit:** ordinary attacks are very good if enough directional/transition frames are rendered; camera freedom must be fixed. Tornadoes and water are good when built procedurally rather than as sprite-sheet spells. Effect transformation is good. Ultimates are strong but transparency-heavy effects may become fill-rate bottlenecks. Three hundred independently phased enemies are likely the lowest-risk of the three shortlisted stacks. Dark scenes can look excellent artistically but character relighting is less physically coherent than real-time 3D.

### Stack Gamma — Native skeletal 2D plus procedural 2D

**World and characters:** Skeleton2D/Polygon2D cutout characters, AnimationTree blending.  
**Horde:** full Skeleton2D only for a small subset; mass enemies switch to baked sprite/MultiMesh LOD.  
**Magic:** procedural CanvasItem shaders/meshes, GPUParticles2D, atlas particles and 2D lights.  
**Asset pipeline:** layered source art, automated texture packing, Godot-native rig templates; Blender optional.

This stack minimises 3D runtime machinery but does **not** minimise art labour. Godot's native 2D skeleton system avoids third-party middleware, yet its documented rigging workflow still involves polygon layout, bone synchronisation, weight painting and deformation fixes. citeturn398403search0

**Scenario fit:** ordinary attacks can be fluid but require good source artwork and rig cleanup. Tornadoes, water and transformations work well procedurally. Ultimates are strong. Three hundred full skeletal actors are not something to assume; baked LOD remains necessary. Dark lighting is workable, although a large luminous magic layer can still create overdraw.

### Equivalent-scenario comparison

Scores are **engineering estimates: 1 poor, 3 workable, 5 excellent**.

| Required scenario | Alpha: 3D + VAT | Beta: 3D-derived sprites | Gamma: skeletal 2D |
|---|---:|---:|---:|
| Ordinary attacks + fluid movement | **5** | 4 | 4 |
| Persistent moving tornado | **5** | 4 | 4 |
| Dynamically redirected water stream | **5** | 4 | 4 |
| Reaction visibly transforms existing effect | **5** | 4 | 4 |
| Large ultimate in dense crowd | 4 | **5** | 4 |
| 300 independently animated enemies | 4* | **5*** | 3* |
| Dark environment lit by magic | **5** | 3 | 4 |
| **Average** | **4.71** | **4.14** | **3.86** |

Asterisks indicate **unverified physical-device performance**. The table expresses architectural suitability, not FPS proof.

### Weighted decision matrix

| Criterion | Weight | Alpha | Beta | Gamma |
|---|---:|---:|---:|---:|
| Magic expressiveness | 25 | 5.0 | 4.1 | 4.1 |
| M1 horde-performance confidence | 20 | 3.7 | 4.7 | 3.6 |
| Asset-production sustainability | 20 | 4.4 | 4.5 | 3.2 |
| Character animation | 15 | 5.0 | 4.1 | 3.9 |
| Maintainability/replaceability | 10 | 4.1 | 4.5 | 4.2 |
| Readability/accessibility | 5 | 4.2 | 4.6 | 4.5 |
| Licensing/dependency risk | 5 | 4.5 | 4.7 | 4.8 |
| **Weighted result / 5** | **100** | **4.31** | **4.16** | **3.81** |

The 0.15-point gap between Alpha and Beta is intentionally not treated as decisive. A single device experiment showing VAT bandwidth or transparent-3D overdraw problems could reverse them.

## Performance, compatibility and prototype experiments

### Known facts versus unknowns

**Verified repository fact:** the simulation architecture is already inexpensive under the current placeholder workload and the transform bridge is not the dominant bottleneck at 300 entities. citeturn352076view2turn612569view2

**Verified Godot fact:** Mobile and Forward+ on modern Godot can use native Metal; Godot's Mobile renderer trades features for simpler/faster mobile rendering. citeturn911750search1turn911750search2

**Verified Godot fact:** shader/pipeline compilation can cause first-use hitches. Since Godot 4.4, Mobile/Forward+ use ubershaders and load-time pipeline precompilation; Godot 4.5 also provides an export-time shader baker. Dynamically created effects can still require explicit hidden instances so their pipelines are known before combat. citeturn967917search0turn967917search1

**Untested assumption:** the recommended 3D/VAT visual workload will sustain 60 FPS and acceptable thermals on the physical M1 iPad.

**Untested assumption:** Godot 4.7's current native Metal path plus the intended shaders/VAT textures produces no driver-specific or import issues for this project.

**Untested assumption:** 300 visible VAT characters plus the target level of transparent spell VFX is bandwidth/fill-rate safe.

### Prototype experiments

No implementation should begin without separate owner authorisation. When authorised, the local research agent should build **matched throwaway presentation scenes**, not game features.

**Horde representation A/B/C.** Feed the same recorded 300-entity transform/animation-state trace into: A) 300 skeletal 3D actors; B) VAT MultiMesh actors; C) pre-rendered atlas MultiMesh2D actors. Add a 500-entity run separately. No AI or gameplay differences. Record CPU, GPU, frame pacing, draw calls, memory and thermals.

**Persistent-water test.** Render one continuously redirected 8–16-control-point stream for 60 seconds. Compare a 3D ribbon + droplets with a `Line2D`/mesh + GPUParticles2D implementation. Change curvature and width every simulation tick. The test passes only if there is no visible rebuild hitch and reduced-quality mode preserves the stream's core shape.

**Tornado test.** One persistent moving tornado crosses the arena while 300 enemies animate underneath it. Compare structural helix/shell + sparse particles against particle-heavy treatment. Measure fragment cost and overdraw; do not compare only particle counts.

**Reaction-morph test.** Change an existing water-like structure to steam/ice/force-distorted state without despawning and replacing it in a visibly discontinuous manner. Verify that presentation consumes exactly the same event/state trace in all renderers.

**Ultimate saturation test.** Trigger the largest permissible presentation workload against a 300-enemy crowd. Measure the peak 0.1%, 1% and p99 frame times, not only average FPS. Repeat with reduced-effects mode.

**First-use pipeline test.** Fresh-install the app, trigger every unique shader/material/effect family once and compare against a run where hidden instances are loaded during startup. Godot explicitly recommends making dynamically spawned effects visible to the RenderingServer ahead of use for precompilation. citeturn967917search1

**Lighting stress test.** In the dark-environment scene, sweep 0/2/4/8 moving spell lights and shadow configurations. Godot documents an eight-light-per-mesh-resource limit for each omni/spot/area category in the Mobile renderer and warns that dynamic lights/shadows are expensive on mobile. citeturn967917search9turn967917search2

### Physical-device benchmark methodology

Use the existing `scripts/bench-ios.sh <udid>` path as the repository's repeatable launch/logging mechanism where possible, but replace the five-second characterisation window for visual research with a **minimum 20-minute sustained phase** after a fixed warm-up. The existing short benchmark is valuable as a regression anchor, not a thermal test. citeturn612569view2turn352076view2

Run on the actual **iPad13,4 M1** with release export, the exact pinned Godot version and fixed visual settings. Record the OS version, display refresh mode, brightness, charger state, ambient conditions and whether the device began in nominal thermal state. Apple Instruments' Game Performance template records GPU activity, display timing and thermal state; Apple also provides Metal frame capture, GPU counters and a device Metal Performance HUD with FPS, GPU time and frame interval. citeturn432647search4turn432647search0turn432647search2turn432647search5

Run each candidate at **60 Hz as the acceptance mode**. A second uncapped/120-Hz run is useful only as headroom information. The current bouncer benchmark's 8.33 ms framing reflects a 120-Hz display, whereas the shipping requirement is sustained 60 FPS. citeturn352076view2

Proposed acceptance thresholds are discretionary engineering thresholds:

| Metric | 300-enemy production gate | 500-enemy stress characterisation |
|---|---|---|
| Sustained duration | ≥20 min | ≥10 min |
| Frame p99 | **≤16.67 ms** | report; no production pass required |
| Frame p99.9 | **≤20 ms** | report |
| Non-load frame max | **≤33.3 ms**, with every excursion classified | report |
| Thermal state | no sustained `serious`/`critical` state | report time to state change |
| Gameplay sim p99 | preserve large headroom under 16.67 ms tick | report |
| Visual quality reduction | must not alter gameplay geometry/cues | same |
| First-use hitch | no >33.3 ms gameplay hitch from an effect first appearing | same |
| Memory trend | no monotonic growth across repeated waves | report |
| Input/readability | threats, aim and routes remain visible | observational |

Apple defines `serious` and `critical` thermal states as progressively higher thermal pressure, with critical significantly impacting device performance. citeturn432647search6turn432647search7 If power analysis is wanted, Apple's current Power Profiler is available on iPads running iPadOS 26 or later and records device thermal state alongside power use. citeturn432647search8

For every visual stack, capture one representative Metal frame during the 300-enemy + ordinary-magic case and one during the ultimate. Record draw/dispatch counts, GPU time, vertices, fragment/texture limiters and resource memory. Apple's Metal debugger exposes these categories and GPU counter sets specifically for identifying shader, bandwidth and occupancy bottlenecks. citeturn432647search1turn432647search2turn432647search3

## Final recommendation, fallback and owner decisions

### Final recommendation

Adopt **Stack Alpha as the lead prototype direction**, with these constraints:

Use **orthographic stylised 3D**, not a fidelity-oriented PBR pipeline. Prefer opaque or alpha-tested materials for actors and environment; spend transparency on magic where it has perceptual value. Use a skeletal/retargeted player and only a bounded number of full skeletal focal actors. Put mass enemies on a baked representation—VAT first, 3D-derived sprite impostors second—behind one presentation interface.

Make **native Godot procedural geometry + native GPU particles/shaders** the magic foundation. Treat the procedural geometry as the visible counterpart of authoritative Rust fields and paths. Treat particles as secondary decoration. Keep Effekseer as an optional authored-effect comparison, not a dependency of the elemental interaction model.

Build the art pipeline around **one canonical 3D source that can emit several runtime forms**. This is the most important sustainability recommendation in the report. A rigged character should be convertible into skeletal 3D, VAT and directional sprite representations without changing gameplay or animation semantics. Blender is justified because it can automate those conversions headlessly; it should not become a requirement that the developer manually sculpt or animate every asset. citeturn479646search1turn479646search2

Preserve the existing render-pack boundary. The simulation should expose compact, renderer-neutral presentation data such as actor transform/facing/state, field IDs, sampled path/control points, radii/contours, effect phase, ownership/team, reaction transition and event intensity. Do **not** expose particle positions as gameplay data or create visual-side reaction logic. That is directly consistent with ADR 0008's presentation boundary. citeturn131375view3

### Fallback strategy

If Alpha fails the sustained device gate primarily because of **character rendering**, retain all source rigs/animation and switch mass actors to Beta's directional sprite MultiMesh renderer.

If Alpha fails primarily because of **transparent 3D VFX**, keep 3D characters/world but replace the heaviest magic with camera-facing ribbon/flipbook impostors and stricter light budgets.

If the 3D source pipeline proves too cumbersome for a software-engineer-led project, move to **Gamma**, but keep mass-enemy baked sprite LOD; do not attempt 300 richly deformed Skeleton2D characters merely because the medium is “2D”.

If production art eventually selects pixel art, `pixelfx` is a strong authoring reference and generator, but adopting pixel art should be an artistic decision validated with matched animation and magic tests—not an optimisation shortcut. citeturn558670search2turn558670search3

### Risks and blockers

The largest blocker is **absence of representative M1 visual data**. Nothing in the current repository proves that 300 attack-capable enemies plus production magic meet 60 FPS; the repository correctly postpones that evidence to later physical-device gates. citeturn131375view2turn352076view2

VAT is promising but not native high-level Godot functionality. The open-source implementation researched here has concrete limitations including no cross-track blending and reserved instance custom data. citeturn479646search6 Therefore the project should evaluate the technique, not inherit the plugin architecture unquestioned.

Effekseer has a documentation/release-note discrepancy around Godot GPU-particle support and therefore must not be assumed production-ready for the pinned configuration until a local iOS test resolves it. citeturn139903search2turn139903search4

Real-time lighting is a spectacle amplifier, not a gameplay requirement. The project already leaves gameplay visibility mechanics unresolved, and atmospheric lighting must remain non-authoritative unless a later ADR changes that. citeturn131375view1 This is an important discipline: do not make darkness mechanically meaningful merely because the chosen visual stack can render beautiful spell lighting.

### Remaining owner decisions

The owner still needs to decide **how much camera/view freedom is desired**. A fixed orthographic camera makes pre-rendered sprites and impostors much more attractive; freely rotating or strongly tilting the camera substantially increases sprite-direction and sorting complexity.

The owner also needs to determine the desired **character-to-magic visual emphasis**. If characters are intentionally small silhouettes and spectacle is overwhelmingly field-driven, Beta becomes more competitive because the player will not perceive the missing real-time skeletal subtleties at gameplay scale.

A production decision is needed on **style tolerance for reused marketplace motion/models**. Reusable rigs make 3D cheap only if stylisation, material unification and motion cleanup can create a coherent identity from mixed source assets.

The acceptable **quality-scaling envelope** must be defined before spectacle is authored. R11.1 already requires reduced-effects modes to preserve threats, aim, routes and gameplay semantics. citeturn352076view3 The owner should decide whether reduced mode may remove local spell lights, secondary particles, distortion and aftermath entirely; my recommendation is yes.

Finally, the owner should explicitly approve or amend the matrix weights before production art selection. The current recommendation assumes that **magical manipulability and repeatable content production matter more than maximum rendering fidelity**, and that a 0.15-point matrix advantage is only enough to choose the *first prototype*, not to lock production presentation.