# V-R2 — ElementWeaver: Celestial Fantasy Art Direction & Procedural Magic Feasibility

iturn172570image0turn172570image5turn172570image4turn172570image10

## Direction, evidence base, and reference translation

**Section 1 — Executive summary**

ElementWeaver should **not lock itself to V-R1’s stylised-real-time-3D + VAT-horde recommendation yet**. The clarified artistic target changes the optimisation problem materially: the camera is wide, characters may be visually simple, and the product’s distinguishing visual investment is explicitly **extraordinary, manipulable magic inside a colourful celestial-fantasy world**. The most promising first laboratory direction is therefore a **hybrid presentation architecture**: cheap, highly art-directed environmental layers and small readable characters, combined with renderer-neutral structural magic and selectively 2D or 3D procedural VFX. Real-time 3D remains a serious contender, but its value now comes chiefly from continuous geometry, depth, lighting, and animation reuse—not from character fidelity. VAT becomes an optimisation candidate to test only if skeletal or simpler instanced character approaches prove too expensive. This is a substantive revision of V-R1 rather than a rejection of its strongest architectural insight. fileciteturn1file0

The strongest V-R1 insight survives intact: **the renderer must visualise authoritative gameplay state rather than simulate a second version of magic**. The repository currently requires the standalone Rust core to own gameplay state, interactions, timing, fields, forces, attack redirection and reaction ordering; Godot presentation consumes snapshots and semantic events and may interpolate or decorate them, but cannot decide hits, cooldowns or reactions. citeturn239351view1 This makes a structural/decorative VFX split exceptionally appropriate for ElementWeaver.

The latest authoritative repository still says M0–M3b are complete and M4 is the next milestone awaiting explicit implementation authorisation. Production rendering remains deliberately undecided between Godot native 2D and orthographic 3D, while reusable Godot GPU particles, shaders and presentation primitives are already the selected VFX direction. citeturn951339view0turn239351view1 The visual-research brief likewise requires this phase to remain research-only, to design—not execute—the ten matched laboratory studies, and to keep production architecture open until local evidence exists. fileciteturn1file4

The current repository also confirms the performance gate that V-R1 weakened in its proposed testing table. The approved standard is **sustained 60 FPS on the physical M1 iPad Pro; 300 concurrently active, attack-capable enemies in representative combat; frame p99 ≤16.7 ms; no more than 1% of frames above 16.7 ms; simulation tick p99 ≤4 ms; flat memory across 30 minutes; thermal state recorded every minute; and 500 enemies characterised separately**. The representative workload must include navigation, attacks, projectiles, fields, reactions, spawn churn, drops, combat feedback and representative presentation. citeturn572141view0turn572141view1 **Performance is therefore a feasibility gate. A prettier architecture cannot “win” a weighted matrix if it fails this gate.**

The recommended V-R2 prototype order is:

1. **Hybrid 2.5D / magic-first presentation**, using simple 2D or very inexpensive 3D scenery and characters plus procedural structural magic.
2. **Native 2D + procedural VFX**, to establish the lowest-complexity, lowest-dependency baseline.
3. **Stylised real-time 3D**, using simplified opaque characters and restrained lighting.
4. **3D-authored directional sprites**, only after the fixed-camera assumptions and desired character animation quality are understood.
5. **VAT**, only as a targeted horde-animation optimisation if ordinary instancing, simple rigging, sprite atlases, or minimalist actors do not satisfy the device gate.

This ordering follows the brief’s instruction to start with native Godot and primitive geometry and to avoid requiring a complete character-production pipeline before testing spectacle. fileciteturn1file4

**Decision summary.** Established owner preferences are Astral Ascent’s colourful celestial wonder, Hades/Ravenswatch-level sophistication, Wizard of Legend’s elemental movement, a wide The Spell Brigade-like camera, BlazBlue Entropy Effect-like attack intensity, premium-indie ambition, optional pixel art, and no return to Ragnarok-style nostalgic MMO aesthetics. fileciteturn1file9 Recommended architectural principles are structural/decorative magic separation, renderer-neutral presentation contracts, small readable characters, magic as the premium visual layer, aggressive reuse, and gameplay-invariant quality scaling. Technologies worth prototyping are native Godot procedural meshes, GPUParticles, MultiMesh, shader deformation, texture scrolling/flow maps, flipbooks, instanced debris, 2D/3D ribbons and carefully bounded dynamic lighting. Technologies to defer are VAT, Blender-dependent content pipelines, Effekseer and other middleware until native primitives reveal a real need. Technologies to reject as the default foundation are full physical fluid simulation, GPU-authoritative magic, 300 full-detail skeletal characters, unrestricted dynamic lighting, and a content strategy based on hand-authoring large multidirectional frame libraries. Questions that require local experiments are whether 2D or 3D structural magic reads better at the target camera, whether character animation detail is visible enough to justify runtime skeletons, whether real-time lighting adds enough value for its GPU cost, and which horde representation actually survives the physical-device gate. These conclusions implement the V-R2 boundaries rather than beginning implementation. fileciteturn1file8

**Section 2 — Consolidated approved artistic direction**

The aesthetic north star is **celestial fantasy, not “pixel art” and not “3D”**. Astral Ascent’s official press material describes a modern fantasy world built from hand-crafted environments and fluid frame-by-frame animation; its production is explicitly pixel based, but that implementation detail should be treated as evidence of what the reference uses, not as a requirement for ElementWeaver. citeturn983199search2turn983199search3 The transferable qualities are luminous celestial colour, strong environmental silhouettes, magical motifs, deliberate contrast between muted structural forms and saturated effects, and an impression that magic belongs to the world rather than being an overlay.

Hades and Ravenswatch point to a different but compatible layer of sophistication. Supergiant has publicly described Hades as using 3D-authored characters rendered into thousands of 2D frames from many angles while much of the environment is hand-painted 2D; that is a useful reminder that **appearance and runtime renderer are independent variables**. citeturn639699search8turn639699youtube49 Ravenswatch’s own art director says the studio pursued an illustrative style with the goal that a screenshot could look hand-drawn, combining 2D illustration and 3D production techniques. citeturn983199search8turn983199search9 ElementWeaver should borrow their silhouette discipline, value grouping, surface stylisation and combat contrast rather than copying either production pipeline.

The owner’s wide-camera requirement changes the value hierarchy. At the intended scale, the battlefield, magic topology and crowd response will often occupy more perceptual importance than costume folds, facial detail, secondary skeletal motion or intricate material layers. The Spell Brigade is officially presented as a top-down 3D horde game, which validates it as a useful camera-and-scale reference but does not establish its rendering method as suitable for iPad. citeturn639699search13turn639699search17 BlazBlue Entropy Effect is useful specifically for fast, flashy, combo-heavy visual intensity; its own product description emphasises “action-packed flashy combat” and responsive combinations. citeturn639699search33

The practical direction is therefore: **paint the world with celestial-fantasy colour logic; make characters graphic and readable rather than expensive; reserve high-frequency visual detail for magic; and make magical phenomena spatially legible before making them ornate.**

**Section 3 — Visual reference analysis**

**Astral Ascent — essential qualities.** [Verified] It is explicitly built around detailed pixel art and fluid frame-by-frame animation. citeturn983199search2 [Visual inference] Its strongest transferable characteristics are colour zoning, luminous accents against quieter local values, large simple celestial silhouettes, atmospheric depth layers, magical particles that carry hue families across environment and combat, and an almost storybook sense of “charged” scenery. These can be recreated with gradient textures, layered parallax or depth cards, emissive accents, stylised fog, procedural star/rune motifs and restrained bloom without recreating its pixel pipeline.

**Hades — essential qualities.** [Developer-reported] Hades’ characters were 3D-modelled/animated during production and rendered into large directional animation sets, while much of the environment was painted 2D. citeturn639699search8turn639699search26 [Verified production principle] Jen Zee has described choosing a pen-and-ink-influenced style partly because it was faster to produce for a content-heavy game. citeturn639699search15 The ElementWeaver lesson is not “use Hades sprites”; it is to pick a graphic language whose **production mechanics reinforce scope**.

**Ravenswatch — essential qualities.** [Developer-reported] Passtech describes the goal as an illustrative, hand-drawn-looking world realised by cooperation between 2D and 3D artists, with top-down-view implications explicitly considered during character production. citeturn983199search8turn983199search9 [Visual inference] What matters for ElementWeaver is clear edge hierarchy, dark or restrained grounds under saturated ability effects, readable projected attack shapes, and a willingness to simplify local surface detail so silhouettes and effects dominate.

**Wizard of Legend — essential qualities.** [Developer-reported] Contingent99 says it uses rapid prototyping and experimentation, and described spells as needing first and foremost to feel good to use; its combat design explicitly treats different spells as starters, extenders, finishers and other functional motion roles. citeturn983199search11turn983199search14 ElementWeaver should borrow the **kinetic grammar**: casting direction, body impulse, distinct elemental trajectories and clean phase transitions.

**The Spell Brigade — essential qualities.** [Verified] It is a top-down horde-oriented magic action game. citeturn639699search13 [Visual inference] Its relevance is camera breadth and the acceptance of relatively small actors inside a large visible battlefield. That supports spending production effort on environmental composition, silhouettes and large-scale magical choreography rather than close-up character detail.

**BlazBlue Entropy Effect — essential qualities.** [Verified] The game markets flashy, responsive combat, and its ongoing updates explicitly adjust attack audio-visual effects. citeturn639699search29turn639699search33 [Visual inference] The transferable lesson is event punctuation: high-contrast attack arcs, staged release frames, localised impact flashes, strong enemy reaction, line-of-action exaggeration and carefully timed secondary bursts. Its overall visual identity should not be adopted.

**Children of Morta — production ambition only.** It should remain an aspiration for density, cohesion and premium-indie finish, not an inferred budget, duration or headcount. The brief expressly forbids inventing those numbers. fileciteturn1file8

**Section 4 — Practical celestial fantasy art-direction guidelines**

The recommended visual hierarchy is **quiet structure → readable threats → colourful ordinary magic → exceptional celestial peaks**. Environments should use broad value masses and comparatively low-frequency texturing. Celestial motifs—constellations, crescent structures, astral rings, floating fragments, impossible distant architecture, chromatic nebula haze—can provide identity at low runtime cost through static textures, cards, decals and simple meshes. Expensive dynamic fog or volumetrics are not required to produce “volumetric-looking” atmosphere.

Palette construction should be role-based rather than element-colour-only. Give the **world** a limited regional base palette, the **player** a high-value or high-saturation recognition accent, **enemy threats** their own reserved danger treatment, and **magic** a controlled hue/value envelope. An element should not be identified solely by hue: shape, motion, edge quality, texture frequency, secondary particles and aftermath should also carry identity. This is particularly important for accessibility and when multiple effects overlap.

Use a three-band detail model. At gameplay scale, band one is silhouette and footprint; band two is the elemental motion signature; band three is decorative texture. Reduced-effects mode may remove most of band three and some band-two decoration, but never band-one geometry, telegraphs or targeting cues. This directly follows the repository requirement that reduced presentation must preserve important cues and that quality scaling cannot alter gameplay. citeturn239351view0turn572141view0

Lighting should function as **accent**, not the foundation of legibility. Atmospheric emissive materials and carefully painted gradients are cheap; a few bounded spell lights can enrich selected moments. Hundreds of overlapping dynamic lights or shadowed emissive sources are neither required nor desirable. This is especially important because Godot’s mobile renderer operates on tile-based mobile GPU assumptions and its documentation warns that shaders and certain advanced effects must be kept simple and tested on target devices. citeturn639699search6turn891493search6

## Magic language, element identity, and reusable VFX architecture

**Section 5 — Magical grandeur principles**

A powerful spell feels powerful when its **causal chain is readable**. Size alone is insufficient. The recommended sequence is:

**Anticipation → compression → directional release → propagation → impact → displacement/transformation → aftermath.**

Mass is communicated by inertia, delayed acceleration, slow-moving secondary chunks, occlusion, compression, ground response and enemy displacement. Velocity is communicated by elongated shapes, leading edges, sparse but fast tracers and very short anticipation-to-release intervals. Pressure is shown by converging flow, compressed rings, bow waves, displaced dust and local deformation. Heat is communicated by colour progression, unstable edges, rising secondary motion, brief distortion and scorched aftermath. Rotation needs strong helical or orbital landmarks rather than homogeneous swirling particles. Scale is communicated through world interaction: crossing multiple enemy bodies, bending debris trajectories, moving persistent fields, or leaving a large footprint behind.

[Engineering recommendation] The highest-value “power multipliers” are not particle count. They are **timing contrast, coherent direction, enemy response, world response and persistence**. A 200-particle explosion can feel weak if all particles simply expand at one speed; a twenty-object impact can feel huge if the launch front, hit pause, knockback, debris arc and aftermath all reinforce one impulse. Wizard of Legend’s developer commentary that spells must “feel good to use” and have distinct combo roles supports prioritising function and timing before ornament. citeturn983199search14

For ElementWeaver, magical grandeur should use three visual layers:

**Structural form** — the gameplay-aligned body: ribbon, cone, wave, ring, field, projectile path, eruption footprint, vortex core, gravitational basin.

**Energy skin** — shader deformation, scrolling texture, edge treatment, fresnel-like glow, animated masks, painterly streaks or anime cuts.

**Atmospheric debris** — sparks, droplets, dust, fragments, wisps, foam, motes, leaves or environment-reactive particles.

The structural form carries meaning. The energy skin establishes style. Atmospheric debris carries richness. This order allows quality scaling without destroying gameplay readability.

Why large effects often feel soft: they may have no hard leading edge, no temporal contrast, no response from enemies, constant brightness throughout the event, uniform particle speed, no aftermath, too much homogeneous transparency, or camera shake that is not synchronised to physical-looking contact. ElementWeaver should therefore avoid treating bloom, shake and particle counts as universal “power” knobs.

**Section 6 — Reusable VFX technique catalogue**

Godot 4.7 already supplies a strong native baseline. `MultiMesh` is explicitly designed to draw thousands of repeated mesh instances with low API overhead. citeturn639699search1turn639699search5 `GPUParticles3D` supports subemitters and trails; particle shaders retain state between frames; 3D particle attractors can move, rotate and scale during gameplay. citeturn380627search1turn380627search2turn639699search2 `ImmediateMesh` and `ArrayMesh` support procedural geometry, although all of Godot’s documented procedural-geometry generation methods are CPU-side and must therefore be budgeted rather than treated as free. citeturn380627search5turn380627search8turn380627search13

| Primitive | Structural implementation | Decorative implementation | Reuse potential | Principal risk |
|---|---|---|---|---|
| Projectile | Core transform/radius + mesh/sprite | trail, sparks, halo | Very high | overdraw from stacked trails |
| Ribbon/whip | sampled polyline or strip mesh | scrolling mask, sparks | Very high | frequent geometry rebuild |
| Stream/beam | width-aware ribbon/tube | flow map, foam, refraction-like mask | Very high | transparency/fill rate |
| Expanding wave | ring/disc mesh | edge glow, debris emission | Very high | giant transparent quads |
| Persistent field | polygon/disc/mesh footprint | motes, noise, border motion | Very high | long-lived overdraw |
| Vortex/tornado | authoritative centre/radius/height + helix/shell | orbiting debris, wisps | High | particle excess |
| Ground eruption | footprint + instanced shards | dust, sparks, decals | High | debris count, aftermath lifetime |
| Fracture | decal/mask or low-poly crack mesh | glow travelling through crack | High | decal layering |
| Shockwave | thin ring/front | distortion at high quality | Very high | full-screen sampling |
| Force/gravity field | radius/contour + curved guide lines | orbiting fragments, vector-field particles | High | distortion cost |
| Volumetric-looking cloud | camera-facing cards or low-poly shell | scrolling density/noise | Medium | alpha overdraw |
| Transformation | same structural ID, visual-state transition | material/mask/particle crossfade | Critical | discontinuous replacement |

For turbulent-looking air, smoke and magical gases, Godot itself warns that built-in particle turbulence has a **high GPU cost** and should be used sparingly or disabled on mobile; vector-field attractors are an alternative when a shared flow field is visually useful. citeturn380627search0turn380627search12 The right default for ElementWeaver is therefore explicit controlled motion—spirals, flow maps, directional noise and attractor fields—rather than “turn turbulence on everywhere”.

Signed distance fields are useful as a **shader technique** for smooth shape borders, blending and stylised distance-based contours, but should not become an authoritative simulation representation unless a future gameplay need justifies it. Flow maps are particularly useful for water, wind, magical surfaces and curved energy motion because one texture can drive many material instances. Flipbooks are valuable for high-frequency decorative phenomena whose topology does not need to respond continuously. Instanced geometry is preferable for debris and repeating motifs. Decals are useful for cheap aftermath when supported efficiently by the chosen rendering mode, but should be tested against simpler projected or ground-aligned geometry because mobile cost varies with implementation.

The most important reusable abstraction is a **visual phenomenon grammar**, not a library of one-off spells: `Path`, `Front`, `Area`, `Orbit`, `Burst`, `FragmentSet`, `Surface`, `Pulse`, `TransformTransition`, plus parameters such as width, intensity, age, flow direction, semantic element family and quality tier. The Rust core should expose only gameplay-semantic geometry/state; the presentation pack maps that onto these visual primitives. This is consistent with the repository’s requirement that gameplay coordinates, state and timing stay independent of Godot node and render types. citeturn239351view1

**Section 7 — Element-specific visual identity exploration**

**Fire:** angular, forward-biased silhouettes; rapid acceleration; tapered shards and flame tongues; hard white/yellow cores surrounded by saturated warm colour; sparse sparks travelling faster than the main body; brief smoke/ash or scorch evidence. Fire should feel unstable and eager to propagate. Reduced mode retains the hard leading shape, strike flare and scorch/impact mark.

**Water:** broad, connected mass; smooth but forceful directional flow; high-cohesion ribbons; rounded fronts; foam and droplets separated from the main body; value contrast from dark body to bright crest. Water should communicate **weight**, not just translucency. Reduced mode retains ribbon width, motion direction and crest line; expensive distortion/refraction disappears first.

**Earth:** opaque, discontinuous, heavy and fragment-driven; strong anticipation as the ground compresses or fractures; large primary slabs plus a few secondary chips; low-frequency motion and long ballistic arcs. Earth is ideal for low-transparency spectacle and can serve as a performance-efficient element family.

**Air:** negative space plus motion evidence; curved edge lines, pressure rings, debris entrainment and selective translucent bands. A tornado should expose its rotation through a few unmistakable helixes or contour streaks rather than thousands of particles. Reduced mode keeps those helixes, pressure footprint and entrained gameplay-important objects.

Future gravity-like or force-based disciplines can reuse `Area`, `Orbit`, `Path` and `FragmentSet` primitives while changing their semantics: curved traces, inward motion, orbiting debris, lensing-like distortion and compressed colour fields. Because the repository explicitly treats gravity as a force rather than a recoloured substance, the visual architecture must support **different motion topology**, not merely different palettes. citeturn239351view1

## Production workflows, tools, and performance consequences

**Section 8 — Character and environment asset-production workflows**

The wide camera means ElementWeaver should first test **how little character detail is actually necessary**. The minimum viable actor can be a simple primitive or 2D graphic with strong facing, anticipation, release and recovery motion. If that already produces satisfying combat underneath high-quality magic, elaborate character pipelines become discretionary.

Five viable character-production routes remain:

**Native 2D/simple sprites.** Lowest dependency cost and excellent for experimentation. The downside is manual multidirectional animation if fluid martial-arts motion becomes important.

**Skeletal 2D.** Useful when one illustrated asset can be deformed across many motions, but V-R1 correctly identified hidden labour in cut-up art, weighting and deformation cleanup. fileciteturn1file0

**3D-authored directional sprites.** Hades demonstrates the production concept: character models and animations can be rendered into many directional frames while the shipping presentation remains 2D. citeturn639699search8turn639699search26 It is attractive if a fixed top-down camera makes eight or sixteen views sufficient, but animation counts and texture memory can grow rapidly. Supergiant itself noted the cost of huge frame counts; one example cited a 104-frame bow attack rendered at 32 angles. citeturn639699search26

**Simplified real-time 3D.** High flexibility and potentially low marginal content cost once a reusable rig exists. At the wide camera, models can use low complexity, stylised materials and modest skeletal detail.

**Minimalist characters with sophisticated magic.** This becomes much more attractive in V-R2. Characters might use shape language closer to board-game pieces, cel silhouettes, low-detail puppets or compact sprites, while magic receives the premium treatment. This maximises artistic value per production hour if experiments confirm the character detail is not missed.

For environments, the preferred production model is **modular layered composition**, not bespoke hero assets everywhere: large painted or generated backdrop textures; tiled or modular playable surfaces; cheap 2D foliage/rock cards; simple low-poly depth geometry only where parallax, shadows, occlusion or magic interaction provide visible value; procedural scatter for celestial motifs, rubble, grass, particles and floating fragments; reusable material families with palette parameters.

AI-generated artwork is best treated as a concept, texture-source or variant generator. [Engineering estimate] It can reduce first-draft cost significantly but does not remove style matching, licensing review, alpha cleanup, tiling, UV/layout constraints, normalisation, atlas construction, optimisation, import configuration and visual QA. V-R1’s distinction between “generated” and “production-ready” remains valid. fileciteturn1file0

Blender is **not required for the first laboratory stage**. It becomes justified only if local evidence favours real-time 3D characters, 3D-authored directional sprites, repeated automated mesh processing or VAT. Until then, introducing it adds pipeline and agent-maintenance cost before it answers a demonstrated need.

**Section 9 — Verified tools, libraries, repositories, and assets**

| Candidate | Verified capability | Licence/cost status | Godot 4.7 relevance | Recommended ElementWeaver role |
|---|---|---|---|---|
| Godot MultiMesh | GPU instancing of thousands of mesh instances with low draw-call overhead. citeturn639699search1turn639699search5 | Godot engine MIT | Native 4.7 | **Prototype immediately** for enemies, debris, repeated motifs |
| GPUParticles2D/3D + particle shaders | GPU particles, stateful particle shaders, trails/subemitters, 3D attractors. citeturn639699search2turn380627search1turn380627search2 | Godot engine MIT | Native 4.7 | **Prototype immediately** as decorative layer |
| ArrayMesh / ImmediateMesh | Runtime procedural geometry APIs. citeturn380627search5turn380627search8 | Godot engine MIT | Native 4.7 | **Prototype immediately** for ribbons/fronts/fields |
| EffekseerForGodot4 | External VFX authoring/runtime integration; releases include a Godot 4.7 script fix. citeturn380627search3turn380627search9 | Runtime project open-source; audit exact shipped asset licences | 4.7-relevant | **Defer** until native VFX limitations are demonstrated |
| antzGames VAT plugin | Instanced vertex-animation textures for MultiMesh; current repository reports Godot 4.7.1 use. citeturn380627search15turn380627search27 | Verify before adoption | Relevant | **Experiment only if horde animation requires it** |
| OpenVAT-for-Godot | OpenVAT-compatible animated MultiMesh support. citeturn380627search31 | Verify exact dependency licences before use | Godot 4 lineage | **Secondary VAT comparator** |
| WaffleAWT/Godot-VAT | Unique per-instance animation, blending and downsampling in example implementation. citeturn380627search24 | Verify before adoption | Example targets 4.5.1 | **Reference, not dependency** |
| GDQuest Godot VFX | Useful native shader/particle study material; V-R1 found mixed licensing in bundled assets. fileciteturn1file0 | Code and bundled art differ | Technique-relevant | **Study techniques; re-create production assets** |
| PixelFX/pixelfx-godot | Procedurally generated/bakeable pixel-effect workflow. fileciteturn1file0 | V-R1 reports MIT | Style-specific | **Defer unless pixel-art direction returns** |
| Godot shader/pipeline precompilation | Modern renderers use precompilation/ubershader mechanisms; dynamically introduced effects still need care, especially on Metal. citeturn639699search0turn639699search3 | Native | Directly relevant | **Include in lab methodology** |

VAT deserves particular caution. Besides being unnecessary until animation cost is proven problematic, there are current Godot issue reports involving MultiMesh/VAT-style high-frequency instance updates. An issue report is not proof that ElementWeaver will encounter the same problem, but it strengthens the case for treating VAT as a laboratory subject rather than an architectural assumption. citeturn380627search25

Effekseer has improved since V-R1’s snapshot: the current release page includes a fix specifically for Godot 4.7. citeturn380627search3 That makes it more credible as an optional authored-burst comparator, but not more appropriate as the authoritative representation of redirected water, persistent force fields or transforming magic. Those phenomena still require runtime geometry/state controlled by the Rust core.

**Section 10 — Wide-camera rendering and performance analysis**

The wide camera creates a **pixel-economy problem**. Hundreds of enemies may be individually cheap in geometry yet collectively expensive because they touch a large fraction of the frame, animate independently, overlap transparencies and trigger layered effects. The GPU cost of magical grandeur therefore depends more on **screen-space coverage, transparency depth and shader complexity** than on world-space polygon count alone.

Transparent overdraw is likely to be the most dangerous VFX failure mode. Large soft sprites, fog cards, shockwave layers, glows and distortion can repeatedly shade the same pixels. Mobile GPUs use tiled rendering architectures; Godot’s rendering documentation explicitly discusses tile-based processing on mobile hardware and warns that expensive shaders must be controlled. citeturn639699search6turn891493search6 The design response is to favour narrow ribbons, tight alpha bounds, opaque/alpha-clipped primary geometry, limited screen-space distortion, small numbers of high-value particles and short aftermath lifetimes over giant stacked translucent quads.

Draw calls should be attacked through instancing **only where repeated rendering actually exists**. MultiMesh is appropriate for horde characters, earth fragments, decorative stars, rubble and repeated environmental props. citeturn639699search1 Structural spell meshes that are unique and rapidly changing may be better kept as a small number of dynamic meshes than contorted into instancing schemes.

Character animation must be measured at actual camera scale. If a 20-bone or 60-bone skeleton produces no perceptible improvement over four-frame squash/stretch locomotion at the chosen zoom, the more complex approach is wasted cost. This is why V-R2 places minimalist actors in the top shortlist rather than assuming a full skeletal solution.

Lighting should be budgeted as a **spectacle tier**. Ordinary attacks should work without dynamic lights. Rare ultimates may use one or a few high-value lights if the physical iPad demonstrates headroom. Dynamic shadows from magic should be presumed expensive until proven otherwise. Environment lighting and readability should remain stable when the lights are disabled.

Shader first-use must be part of testing. Godot’s current documentation notes that pipeline compilation can be expensive, particularly on Metal, and describes precompilation/ubershader mechanisms while also warning about dynamically added effects. citeturn639699search0turn639699search3 Every laboratory recording should therefore distinguish **warm-run steady state** from **fresh-session first appearance**.

Adaptive quality should be semantic:

| Quality lever | High | Reduced | Must never change |
|---|---|---|---|
| Decorative particles | full | 25–50% | spell footprint |
| Distortion | selective | off | targeting geometry |
| Local lights | rare + strong | off/minimal | gameplay visibility rules |
| Aftermath | long decorative tail | brief marker | authoritative persistent field |
| Animation detail | extra secondary motion | core poses | attack phase timing |
| Geometry | smooth curves/high segment count | lower tessellation | shape extent |
| Shader noise | layered | one layer | element identity |
| Debris | many cosmetic fragments | few representative fragments | gameplay objects |

The repository explicitly says rendering quality may scale but combat rules and active enemy counts may not be silently lowered. citeturn572141view0

## Architecture shortlist, corrected matrix, and recommendation

**Section 11 — Revised rendering architecture comparison**

Scores below are **subjective engineering assessments**, not device benchmarks. “Gate risk” is not a score that can be traded away; every candidate must independently pass the physical-device acceptance requirements.

| Architecture | Artistic fit | Magic manipulation | Character motion | Production effort | Automation | Horde cost outlook | GPU risk | Dependency risk | V-R2 view |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Native 2D + procedural VFX | 4.2 | 4.5 | 3.5 | 4.2 | 4.3 | 4.5 | 4.1 | 5.0 | **Strong baseline** |
| 3D-authored directional sprites + procedural 2D | 4.6 | 4.2 | 4.5 | 3.6 | 4.5 once pipeline exists | 4.6 | 4.1 | 3.7 | **Strong if character polish matters** |
| Hybrid 2.5D: cheap scenery/actors + selective 3D magic | 4.9 | 5.0 | 4.0 | 4.1 | 4.3 | 4.3 | 3.8 | 4.5 | **Lead lab direction** |
| Stylised real-time 3D | 4.7 | 5.0 | 4.8 | 3.8 | 4.4 | 3.7 | 3.3 | 4.2 | **High-upside comparator** |
| Minimalist characters + sophisticated magic | 4.8 | 5.0 | 3.6 | 4.8 | 4.8 | 4.8 | 4.2 | 5.0 | **Strong dark horse / likely efficient** |

Native 2D is stronger in V-R2 than V-R1 gave it credit for because the clarified camera and character preferences reduce its primary disadvantage. Its magic need not be canned sprites: procedural polygons, lines, CanvasItem shaders and GPU particles can still provide dynamic forms.

3D-authored sprites are attractive because they turn reusable 3D motion into deterministic 2D runtime cost, but Hades demonstrates the content-growth danger of multidirectional frame counts. citeturn639699search26 This should not be chosen until the required direction count and animation vocabulary are known.

Hybrid 2.5D has the best conceptual alignment with “make magic extraordinary, everything else sustainably beautiful”. Static environment layers can be cheap 2D art; characters can be 2D or simple 3D; magic can use whichever representation best expresses its topology. The downside is sorting, style integration and possible complexity from crossing render domains. That complexity must be proved worthwhile in matched experiments.

Real-time 3D remains especially good for continuous ribbons, depth, lighting, martial-arts animation and future force effects. But its former “lead” status weakens because the owner does not require detailed characters and the wide camera reduces the value of continuous skeletal detail.

Minimalist characters plus sophisticated magic is no longer a fallback. It may be the **highest-value production strategy** if prototypes show that recognizable silhouettes, good timing and hit response are sufficient. Its risk is aesthetic underproduction: the environment and UI must then carry enough authored personality that “minimalist” does not become “placeholder-looking”.

**VAT reconsidered:** VAT should not be a baseline requirement. MultiMesh instancing and simple animation representations should be tested first. VAT is useful when hundreds of 3D actors genuinely require richer deformation than cheap vertex wobble, bone-reduced animation or sprite atlases can provide. Its texture bandwidth, authoring pipeline, animation-transition behaviour and current Godot implementation risks make it a **conditional optimisation**.

**Section 12 — Corrected weighted decision matrix**

V-R1 published the following weights and scores: magic 25%, performance 20%, production sustainability 20%, animation 15%, maintainability 10%, readability 5%, dependency risk 5%, with Alpha/Beta/Gamma values reproduced in the attached report. fileciteturn1file1

The published V-R1 final row says **Alpha 4.31, Beta 4.16, Gamma 3.81**. Those values are arithmetically incorrect. fileciteturn1file1

Independent multiplication of the *published* row values gives:

| Criterion | Weight | Alpha | Weighted A | Beta | Weighted B | Gamma | Weighted G |
|---|---:|---:|---:|---:|---:|---:|---:|
| Magic | .25 | 5.0 | 1.250 | 4.1 | 1.025 | 4.1 | 1.025 |
| Performance | .20 | 3.7 | .740 | 4.7 | .940 | 3.6 | .720 |
| Production | .20 | 4.4 | .880 | 4.5 | .900 | 3.2 | .640 |
| Animation | .15 | 5.0 | .750 | 4.1 | .615 | 3.9 | .585 |
| Maintainability | .10 | 4.1 | .410 | 4.5 | .450 | 4.2 | .420 |
| Readability | .05 | 4.2 | .210 | 4.6 | .230 | 4.5 | .225 |
| Dependency risk | .05 | 4.5 | .225 | 4.7 | .235 | 4.8 | .240 |
| **Correct total from published table** | **1.00** |  | **4.465** |  | **4.395** |  | **3.855** |

There is an important discrepancy with the correction figures included in the V-R2 instruction—**4.475, 4.405, 3.915**. I independently recalculated the attached V-R1 rows and **cannot verify those three requested totals from the table as published**. The mathematically reproducible totals are **4.465, 4.395 and 3.855**. Reporting the requested numbers as “verified” would fabricate arithmetic. The qualitative ranking remains Alpha > Beta > Gamma, with Alpha only **0.070** ahead of Beta, not a meaningful architectural lock.

More importantly, V-R2 should no longer use this matrix as the primary decision mechanism. It mixes artistic preferences with a performance-confidence score, whereas the repository says the physical-device requirements are hard gates. citeturn572141view0 The correct decision structure is:

**Stage A: eliminate any candidate failing the performance/readability gate.  
Stage B: among surviving candidates, compare art, production cost, automation and maintainability.**

That prevents a beautiful but non-viable renderer from mathematically “compensating” for a failed performance requirement.

**Section 13 — Recommended visual stack shortlist**

**Shortlist A — Hybrid celestial 2.5D, magic-first.** Cheap illustrated or layered environment; simple 2D/3D actors; procedural 2D/3D structural magic; GPU-particle decoration; minimal spell lighting. This is the **first visual target to prototype**, not a final architecture.

**Shortlist B — Native 2D celestial presentation.** Illustrated/tiled environment, sprite or simple skeletal actors, procedural CanvasItem magic, MultiMesh-style repeated actors where appropriate, baked flipbooks only for decorative detail. This establishes the least-dependent baseline.

**Shortlist C — Simplified stylised real-time 3D.** Low-poly or graphic actors, modest skeletons, opaque materials, orthographic camera, procedural mesh magic, sparse GPU particles. This should answer whether continuous 3D motion and lighting produce enough visible gain at target camera distance.

**Conditional shortlist D — 3D-authored directional sprites.** Only pursue after experiments establish that polished martial-arts character animation materially affects the experience but runtime 3D character cost or style is undesirable.

**Defer VAT** until the ordinary 3D horde test proves an animation bottleneck that VAT could solve. **Defer Effekseer** until native Godot effects reveal a repeatable authoring problem. **Reject full physical fluid simulation** as a visual requirement: the repository explicitly excludes full material/fluid simulation from the initial roadmap, and procedural ribbons, flow maps, meshes and particles are sufficient for visually fluid magic. citeturn572141view0

## Laboratory programme and physical-device methodology

**Section 14 — Incremental local visual laboratory experiment plan**

All ten experiments must live in a **standalone visual research playground**, not production gameplay architecture. They should use the same viewport/camera, deterministic timing, gameplay footprints and representative transform traces across candidate renderers. The brief explicitly requires this matched methodology and prohibits repository modification during this research phase. fileciteturn1file4

| Experiment | Required assets/dependencies | Minimum scope | Visual acceptance | Measurements | Failure condition | Artefacts | Physical iPad? |
|---|---|---|---|---|---|---|---|
| **Celestial environment** | Godot only; gradients, primitive meshes/cards | One arena with astral sky/depth layers, readable ground and celestial motifs | recognisable celestial-fantasy atmosphere at gameplay zoom; actors/telegraphs remain readable | frame/GPU time, draw calls, memory, overdraw proxy | atmosphere requires heavy full-screen effects or destroys contrast | fixed screenshots, 30 s capture, profiler snapshot | **Yes**, after desktop composition pass |
| **Ordinary elemental attack** | primitives + one character token | anticipation, release, travel, hit, aftermath for one attack in 2D/3D variants | satisfying without ultimate-level brightness or particle count | first-use hitch, steady frame time, particle/geometry count | looks weak without full-screen shake/glow | side-by-side capture, timing sheet | **Yes** |
| **Persistent moving tornado** | helix/shell mesh, sparse debris particles | moving persistent footprint under enemy crowd | rotation and danger footprint readable; feels volumetric without dense alpha fog | GPU time, transparent coverage, update CPU | particle-heavy version required to read; severe overdraw | high/reduced mode video | **Yes** |
| **Redirected water stream** | dynamic ribbon/strip, scrolling texture, droplets | same stream control points redirected continuously | path change is continuous; width/mass remain legible | dynamic mesh update cost, GPU cost | visible rebuild popping or frame spikes | deterministic control-point trace + video | **Yes** |
| **Earth eruption** | instanced primitive shards + dust | anticipation crack, eruption, debris, aftermath | heavy impact; debris hierarchy apparent | instance count, draw calls, aftermath memory | only convincing at unsustainable debris counts | capture + instance-budget table | **Yes** |
| **Magic transformation** | two visual-state families sharing same structural ID | water-like phenomenon transforms into steam/ice/force analogue without gameplay respawn | identity change visible immediately; geometry continuity preserved | transition frame timing, allocations | obvious despawn/re-spawn discontinuity | before/during/after frames + event trace | Desktop first, **iPad later** |
| **Crowd ultimate** | primitive enemies + one large structural spell | attack hits dense 300-enemy crowd and drives defeat/knockback visuals | unmistakably above ordinary attack while cues remain readable | frame p99, >budget %, GPU time, effect peak | spectacle requires hiding threats or breaks frame gate | normal/reduced capture + performance CSV | **Mandatory** |
| **Hundreds of animated enemies** | primitive/sprite/simple skeletal/3D/VAT comparators as warranted | matched 300 and separate 500 population traces | readable independent motion at wide camera | CPU animation, render/GPU, draw calls, memory | representation fails gate or visible animation gain is negligible for added cost | A/B recordings, frame captures | **Mandatory** |
| **Overlapping phenomena** | outputs of prior tests | tornado + stream + eruption/field + ordinary attacks over dense crowd | elemental identities and threats remain separable | frame p99, overdraw, texture bandwidth proxy | clutter or GPU collapse under representative overlap | high/reduced recordings | **Mandatory** |
| **Reduced-effects mode** | same scenarios, quality-switch controls | disable or reduce decoration only | footprints, targeting, danger, element identity and transformation remain obvious | performance gain and cue comparison | any gameplay-relevant shape disappears or changes | split-screen/reference captures | **Mandatory** |

The experiments should begin with **Godot primitives and native facilities**. No purchased character pack, Blender pipeline, Effekseer graph, VAT bake or AI-produced production art is needed to answer the first six questions. Expensive dependencies should enter only when a test explicitly demonstrates a deficiency.

The first elimination checkpoint is after experiments 1–6: determine whether native 2D, hybrid and simple 3D can each deliver the desired celestial/magic language at all. The second is after 7–10: determine whether they survive actual crowd, overlap and accessibility conditions.

**Section 15 — Physical M1 iPad benchmarking methodology**

The V-R1 proposed benchmark table substituted weaker discretionary thresholds, including shorter sustained periods and different tail metrics. That proposal should be discarded. The current authoritative repository is unambiguous: **300 concurrently active, attack-capable enemies; representative release combat; 30-minute sustained run; frame p99 ≤16.7 ms; ≤1% frames over 16.7 ms; sim tick p99 ≤4 ms; flat memory; thermal state recorded each minute; 500 characterised separately.** citeturn572141view0turn572141view3

Each candidate architecture’s device campaign should therefore use:

**Warm-up:** fixed pre-run sufficient to populate caches and reach representative steady state; record but exclude only if the benchmark specification explicitly defines the exclusion.

**Production gate workload:** 300 moving, attack-capable enemies using shared navigation; active melee and ranged attacks; projectiles; persistent fields; reactions; spawn/despawn churn; drops; combat feedback; and representative presentation. This exact representative-content requirement is in the repository. citeturn572141view0

**Duration:** 30 minutes, continuous.

**Required pass metrics:** sustained target 60 FPS, frame-time p99 ≤16.7 ms, no more than 1% of frames over 16.7 ms, simulation tick p99 ≤4 ms, stable/flat memory trend. citeturn572141view0

**Thermals:** record thermal state at least once per minute as the repository requires, together with screen refresh rate and fixed test conditions. citeturn572141view0 Brightness, charging state, OS build and ambient conditions should also be recorded as experiment metadata because they can confound repeated thermal comparisons; this is an engineering-control recommendation rather than an existing repository rule.

**500-enemy characterisation:** separate from the 300 gate; do not silently interpret it as a required 60 FPS production pass. Report frame distribution, sim cost, memory, GPU symptoms and thermal trajectory. The roadmap explicitly distinguishes the sustained 300 gate from 500 characterisation. citeturn572141view5

**Cold/first-use pass:** every unique spell family should be exercised from a clean app session to expose pipeline compilation or resource-loading hitches. Godot documents pipeline compilation as a potentially expensive operation and highlights Metal as a platform where initial compilation can be particularly costly. citeturn639699search0turn639699search3

**Quality tiers:** run full and reduced presentation using identical authoritative simulation. A reduced tier may lower particle counts, shader complexity, light counts, animation detail, aftermath lifetime and geometric subdivision, but not enemy count, collision/field geometry, damage semantics or targeting cues. citeturn572141view0

**No invented performance claims:** nothing in this report establishes that 2D, 2.5D, 3D, sprites, VAT or any middleware will meet the M1 gate. That remains deliberately unresolved until the local physical-device campaign.

## Costs, next-phase decisions, handover, and sources

**Section 16 — Production costs, risks, and limitations**

[Engineering estimate] The dominant long-term cost is likely to be **content consistency and tuning**, not raw asset generation. Every additional bespoke visual family creates requirements for reduced-effects behaviour, overlap handling, palette compatibility, first-use warming, mobile profiling and future element extensibility. A procedural primitive library has a higher initial engineering cost but potentially a much lower marginal cost per element than hand-authored spell-by-spell animation.

Native 2D carries the least tool risk but may accumulate animation labour. 3D-authored sprites shift labour into rigging/baking and texture memory. Real-time 3D shifts cost into character pipeline, shader/material tuning and mobile GPU validation. Hybrid 2.5D risks integration complexity. Minimalist characters risk insufficient visual prestige if environment, UI and magic art direction do not compensate.

VAT’s principal risk is premature optimisation: a bespoke or third-party bake pipeline, texture-memory/bandwidth load, transition handling and plugin maintenance can be introduced before the project knows that skeletal animation is even a bottleneck. Current community VAT tools demonstrate that the technique is viable in Godot, but their existence is evidence to prototype—not evidence that VAT is required. citeturn380627search15turn380627search24

Effekseer’s principal risk is architectural mismatch, not raw quality. It may greatly accelerate authored “hero” bursts, but ElementWeaver’s defining phenomena can change geometry and state continuously. A canned VFX graph should decorate those states rather than become their owner.

The largest project blocker remains **absence of representative production-presentation evidence on the physical M1 iPad**. The repository explicitly states historical M1/M2/M3b mover/bouncer figures are not sustained representative-combat acceptance. citeturn572141view0

**Section 17 — Recommendations for the next development phase**

After owner approval of this research, the next phase should be **visual laboratory construction only**, not production renderer implementation.

Build the smallest renderer-neutral harness capable of replaying fixed transform/effect traces. Implement experiments in the sequence listed above. Do not begin with character art. Establish the celestial environment, ordinary attack, structural tornado, redirected stream and transformation language first. These answer the project’s most important differentiator.

Use three initial comparison arms only: **native 2D**, **hybrid 2.5D**, and **simple real-time 3D**. Do not create VAT or directional-sprite pipelines until these reveal whether sophisticated runtime character animation matters at the wide camera.

Define a “magic silhouette” acceptance test: every structural phenomenon should remain understandable when rendered as one flat colour with decoration disabled. If it fails that test, it is relying on noise rather than shape.

Add reduced-effects mode during the laboratory, not after. Every effect family should have structural, standard decorative and optional premium decorative tiers from its first prototype.

Treat the first physical M1 run as an **elimination gate**. If a technique only looks impressive in a desktop capture and cannot approach the required device workload, remove or redesign it rather than arguing from theoretical optimisation.

**Section 18 — Remaining owner decisions**

The following decisions are discretionary and should remain with the owner after reviewing matched visual evidence:

**Camera:** exact zoom, orthographic/perspective feel, and whether any camera rotation is allowed. This strongly affects sprite-direction count and environment production.

**Character prestige:** whether small actors should still carry Hades/Ravenswatch-like authored detail, or whether graphic/minimal actors are acceptable when magic and world atmosphere are premium.

**Environment dimensionality:** preference between visibly layered illustrated scenery and a more spatial 3D world once matched samples exist.

**Magic brightness ceiling:** how much ordinary combat may glow before ultimates lose contrast.

**Painterly versus anime balance:** whether sharp directional shapes should dominate with painterly texture inside them, or whether painterly volumes should dominate with anime-shaped accents. The recommendation is the former for readability, but it is an artistic choice.

**Dynamic-light tolerance:** whether spell-driven illumination is important enough to spend scarce GPU budget once device data exists.

**Pixel-art tolerance:** pixel art remains optional. Astral Ascent’s atmosphere can be translated without reproducing its pixels. citeturn983199search2

**Third-party authoring tools:** authorise Blender, Effekseer or another major dependency only after a laboratory result identifies a concrete benefit that native Godot cannot achieve economically.

No decision is required now on VAT, Spine, full 3D character production or a final renderer.

**Self-contained local-agent handover prompt**

> You are the local ElementWeaver visual-research agent. The owner has approved V-R2 research and is authorising only an isolated visual laboratory, not production-game implementation.
>
> Repository context: ElementWeaver is a single-player offline top-down elemental action game targeting a physical M1 iPad Pro. The standalone Rust core is and must remain authoritative for gameplay; Godot 4 presentation consumes state/events. Do not move gameplay authority into Godot, particles, physics or shaders. Do not modify production gameplay architecture unless separately authorised.
>
> Visual objective: test a colourful celestial-fantasy direction inspired primarily by Astral Ascent’s atmosphere, with Hades/Ravenswatch sophistication, Wizard of Legend-like directional elemental motion, a wide The Spell Brigade-like gameplay camera, and BlazBlue Entropy Effect-like attack intensity. Characters may be visually simple. Magic should receive the highest visual investment. Do not pursue Ragnarok Online-style aesthetics.
>
> Architecture principle: represent magic in two layers. Structural magic visualises authoritative paths, fronts, areas, fields, vortices and transformations. Decorative magic adds particles, shader motion, debris, distortion, lights and aftermath but never controls gameplay. Reduced-effects mode must preserve structural geometry, targeting, threat visibility and elemental identity.
>
> Create an isolated laboratory with deterministic matched scenarios. Start with Godot-native nodes, shaders, primitive geometry, procedural meshes, GPU particles and MultiMesh. Do not install Blender, Spine, Effekseer, VAT plugins or other substantial dependencies merely because they are available. Add a dependency only when an experiment demonstrates a concrete need and record why.
>
> Compare initially: (A) native 2D + procedural VFX, (B) hybrid 2.5D using cheap environment/character representations with selective 3D magic, and (C) simplified real-time 3D. Keep camera framing, gameplay footprints, timings, entity traces and effect semantics identical across arms.
>
> Implement these ten matched laboratory scenarios, in order where practical: colourful celestial fantasy environment; ordinary elemental attack; persistent moving tornado; dynamically redirected water stream; earth eruption with debris and aftermath; existing magic transforming visibly into another phenomenon; large ultimate destroying a dense crowd; hundreds of independently animated enemies; simultaneous overlapping magical phenomena; reduced-effects mode preserving gameplay readability.
>
> For each scenario record: dependencies/assets, exact scope, visual acceptance criteria, CPU/frame/GPU-observable metrics, draw calls where available, memory, failure conditions, captures and profiler artefacts. Explicitly distinguish desktop observations from physical-iPad results. Do not invent device results.
>
> Physical-device gate: use representative release-style combat with 300 concurrently active moving attack-capable enemies. The approved gate is sustained 60 FPS; frame-time p99 ≤16.7 ms; no more than 1% of frames above 16.7 ms; simulation tick p99 ≤4 ms; stable/flat memory across a 30-minute sustained run; record screen refresh and thermal state each minute. Include navigation, melee/ranged attacks, fields/projectiles/reactions, spawn churn, drops, feedback and representative presentation. Characterise 500 enemies separately; do not silently lower the active enemy count or weaken these thresholds.
>
> Test first-use effects from a clean session to expose pipeline/shader compilation. Test both full and reduced presentation tiers with identical authoritative simulation.
>
> Do not build a complete character pipeline before experiments prove that character detail materially matters at the intended camera. VAT is not assumed. If ordinary simple instancing/sprites/skeletal approaches meet the visual and performance goals, document that VAT is unnecessary. If they fail specifically because of animation cost, then propose a small VAT comparator as a separate decision.
>
> Deliver evidence, recordings, metrics and a recommendation. Do not commit to the final production renderer without owner review.

**Section 19 — Sources and references**

The V-R2 research brief supplied by the owner defines the artistic references, all workstreams A–I, ten laboratory demonstrations, research-only boundaries and required nineteen-part deliverable. fileciteturn1file8 The attached V-R1 report supplies the prior technology analysis and its published weighted matrix. fileciteturn1file0

Authoritative ElementWeaver project sources: [ElementWeaver repository](https://github.com/farhaniqbalta/ElementWeaver), [README](https://raw.githubusercontent.com/farhaniqbalta/ElementWeaver/main/README.md), [game design](https://github.com/farhaniqbalta/ElementWeaver/blob/main/docs/game-design.md), [requirements and architecture](https://github.com/farhaniqbalta/ElementWeaver/blob/main/docs/requirements.md), [roadmap](https://github.com/farhaniqbalta/ElementWeaver/blob/main/docs/roadmap.md), and [decision register](https://github.com/farhaniqbalta/ElementWeaver/blob/main/docs/design-decisions.md). These establish the current milestone state, renderer undecided status, authoritative simulation boundary, visual-pack separation and exact sustained-performance gate. citeturn951339view0turn239351view0turn239351view1turn572141view4turn572141view6

Primary/developer reference-game sources: [Astral Ascent official press kit](https://hibernian-workshop.com/aa-press-kit.html), [Hibernian Workshop studio page](https://hibernian-workshop.com/studio.html), [Ravenswatch ArtStation Blast / art-director statement](https://www.passtechgames.com/ravenswatch-news/ravenswatch-artstation-blast/), [Ravenswatch “How to Make a Hero”](https://www.passtechgames.com/ravenswatch-news/behind-the-scene-ep-2/), [Wizard of Legend developer press page](https://wizardoflegend.com/press/index.html), and Contingent99’s spell-design interview as reported by Game Developer. citeturn983199search2turn983199search8turn983199search9turn983199search11turn983199search14

Hades production sources: Supergiant’s [Inside Hades — 3D Modeling & Rigging](https://www.youtube.com/watch?v=cYJ6d1ifSqA) and developer statements on its 3D-authored/pre-rendered character pipeline. citeturn639699youtube49turn639699search8turn639699search26 The art-direction interview with Jen Zee provides the production-efficiency rationale behind the chosen graphic style. citeturn639699search15

Scale/intensity references: [The Spell Brigade Steam page](https://store.steampowered.com/app/2904000/The_Spell_Brigade) and [BlazBlue Entropy Effect Steam page](https://store.steampowered.com/app/2273430/Blazblue_Entropy_Effect/). citeturn639699search13turn639699search33

Godot 4.7 primary technical references: [MultiMesh](https://docs.godotengine.org/en/4.7/classes/class_multimesh.html), [MultiMesh optimisation](https://docs.godotengine.org/en/4.7/tutorials/performance/using_multimesh.html), [particle shaders](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/particle_shader.html), [ParticleProcessMaterial](https://docs.godotengine.org/en/4.7/classes/class_particleprocessmaterial.html), [GPUParticlesAttractor3D](https://docs.godotengine.org/en/4.7/classes/class_gpuparticlesattractor3d.html), [ImmediateMesh](https://docs.godotengine.org/en/4.7/tutorials/3d/procedural_geometry/immediatemesh.html), [ArrayMesh](https://docs.godotengine.org/en/4.7/classes/class_arraymesh.html), [internal rendering architecture](https://docs.godotengine.org/en/4.7/engine_details/architecture/internal_rendering_architecture.html), and [pipeline compilation guidance](https://docs.godotengine.org/en/latest/tutorials/performance/pipeline_compilations.html). citeturn639699search1turn639699search5turn639699search2turn380627search0turn380627search1turn380627search5turn380627search8turn639699search6turn639699search0

Optional/tooling references for later experiments: [EffekseerForGodot4](https://github.com/effekseer/EffekseerForGodot4), [Effekseer releases](https://github.com/effekseer/EffekseerForGodot4/releases), [antzGames Godot VAT plugin](https://github.com/antzGames/Godot_Vertex_Animation_Textures_Plugin), [OpenVAT-for-Godot](https://github.com/antzGames/OpenVAT-for-Godot), and [WaffleAWT/Godot-VAT](https://github.com/WaffleAWT/Godot-VAT). They demonstrate available techniques but do not establish ElementWeaver device feasibility or justify production adoption without local matched testing. citeturn380627search3turn380627search15turn380627search31turn380627search24