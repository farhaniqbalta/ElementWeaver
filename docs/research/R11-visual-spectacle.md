# R11 — Visual spectacle, readability and technical feasibility

## 1. Executive summary

Make each cast confirm a specific consequence, then use large motion, space and timing to distinguish rare transformations. Reserve a readable layer for urgent hazards, the player and aim. Budget decoration by coverage and concurrency as well as particle count. Prototype equivalent 2D and stylized 3D shots later and use actual M1 iPad release measurements to choose. M3b provides a narrow historical baseline.

## 2. Research questions

How do attack feedback, elemental motion and chain presentation communicate power? Which effects can disappear during overload? What is the cost of transparency, light, trails, animation, sound and asset work in each renderer candidate? How should frame pacing and sustained thermals be measured?

## 3. Applicable owner preferences and approved decisions

**OWNER-APPROVED** R1-A01/A03/A06/A07/A08 prioritize continuous flow, movement and creativity, satisfying baseline plus peaks, distinct identity and reward-free replay. R2-D02–D04 establish spatial interactions and reusable products. R2-D07 hides rules. Let consequences be visible. Preserve M3b's authoritative action phases and hitstop/knockback split. [Owner baseline](00-approved-decisions.md) · [P02](sources/source-index.md)

## 4. Methodology and evidence limitations

Read project code, benchmark and milestone artifacts, a preregistered experimental paper, developer production and clarity articles, official Godot/Apple tool documentation, accessibility guidance, and player reports. Published examples establish techniques and limitations. None tests this game's delivery on M1 hardware. Suggestions about shaders, pool sizes, light counts, or 2D versus 3D cost remain hardware hypotheses.

## 5. Relevant research findings

- **EVIDENCE** Kao and colleagues found success-dependent feedback enhanced the motives studied in a short online action RPG experiment. The amplified condition without success-dependent cues reduced some measured motives. They discuss impaired action–outcome binding as a plausible explanation. This supports testing legible consequential effects separately from amplitude. S11-01.
- **DOCUMENTED** Riot uses a gameplay importance hierarchy and identifies inaccurate hitbox depiction as a clarity issue. Blizzard describes separate authored controls for size, intensity and duration, with adjustments to emission rate, velocity and output instead of uniform scaling. S11-02/03.
- **DOCUMENTED** Godot MultiMesh trades reduced draw submission for coarse visibility. Transparency can be fill-rate limited, and trail subdivisions increase mesh complexity. GPU particle systems shift work and can still incur GPU fill, geometry and shader cost. S11-04–06.
- **DOCUMENTED** Apple Instruments exposes graphics, threads and thermal information. Apple lists iPad among devices without Core Haptics feedback. Keep iPad communication complete through visual/audio cues and test controller vibration only on supported connected hardware. S11-07/08.
- **DOCUMENTED** Microsoft accessibility guidance calls for controls for visual motion and testing combined rendered content for photosensitivity. Evaluate overlap of unrelated animations, not just independent effects. S11-09/10.

## 6. Comparative game analysis

| Reference | Use in Element Weaver | Limit |
| --- | --- | --- |
| League of Legends | Allocate audiovisual emphasis to urgency and communicate actual geometry. | Its competitive team information hierarchy differs from an offline horde game. |
| Diablo IV | Map one skill to authored envelopes for intensity, size and duration. Use palette, motion and shape to carry elemental signatures. | Large production teams and a different renderer make estimates non-transferable. |
| Hades | The developer acknowledges clarity issues in a player thread. Its dark-versus-bright example motivates testing readable threats against atmospheric floors and overlap. | Thread opinions and curated clips provide no controlled readability measure. S09-09/10. |

## 7. Successful design patterns

**INFERENCE** Compose three cue moments. Anticipation shows when and where an action will matter. The impact binds consequence to an action. Aftermath keeps boundaries, trajectory or transformable state visible long enough to plan another action. A spray of debris is cheap to omit when equivalent information remains. Use streaks, rings and directional wobbles to imply scale and movement. A broad, thin shockwave with sparse fragments can depict a huge event while leaving the arena readable. Treat actual displacement and state change as the primary cue.

Example motion language: Fire climbs and flickers around emissive edges, Water flows and breaks into smooth directional arcs, Earth bulges and settles with discrete angular displacement, and Air traces a visible bend with stretched ribbons and moving dust. Distinguish through silhouette and motion without relying on colour. Align warnings to real danger timing and approximate exact geometry with a minimal overlay when art is irregular.

## 8. Failure modes and player complaints

**COMMUNITY** A Hades thread includes difficulty locating the player and parsing combat effects, as well as disagreement on severity. A developer response acknowledges ongoing clarity work. Treat plausible masking as a playtest condition. S09-09.

**HYPOTHESIS** Repeated, equally loud spell layers flatten peaks. Full-screen fog or bloom hides the border of a safe lane. Effects that linger after a kill can resemble active threats. Camera impulses may make near-simultaneous aim gestures unstable or uncomfortable. Sound from every hit can mask telegraphs even with a fixed voice pool. Test aggregate flashes, arrival order and audio masking in actual overlap.

## 9. Candidate design alternatives

| Presentation | Advantages to test | Costs and failure modes |
| --- | --- | --- |
| Layered 2D | Reuse current transform path, draw crisp outlines, atlas silhouettes and reusable flipbooks. | Directional animation frames, texture memory, alpha overdraw, depth ordering and animation variation in batches. |
| Stylized real-time 3D on planar core | Shared rigs, pose interpolation, geometric scale and authored lighting landmarks. Opaque rendering can reduce some layer costs. | Rig/animation/shader pipeline, instanced animation and shadows, depth readability, CPU submission and transparent effects. |
| Combination of simple meshes and screen-space graphics | Consistent tactical cues over one selected renderer. | Extra passes and synchronization. Avoid maintaining two complete art pipelines. |

## 10. Trade-off analysis

Moving fog gives a persistent product identity but transparency covers large areas. Keep a crisp contour and sparse motion accents, then measure optional fill. Large reactions gain contrast from timing and enemy response as much as brightness. Increasing outlined footprint may increase clarity until multiple borders overlap. Static shadows and mostly opaque shapes can add world depth, but verify scene and resolution costs. Lowering decorative density preserves authoritative power only if meaningful boundaries and target indicators remain legible.

## 11. Recommended direction for Element Weaver

| Priority in overlap | Protected information | Feedback choice |
| --- | --- | --- |
| 1 | Imminent threat, active danger area, player, safe paths | Stable contour and direction, conspicuous motion/sound cue, reduced-motion fallback. |
| 2 | Aim, resource readiness, action commitment and allies | Predictive reticle, distinct actor and friendly effect patterns, accessible labels. |
| 3 | Player contact, interruption, defeat, significant reaction | Small dependable local cue for hits. Distinct response for displacement, death and transformation. Aggregate burst confirmations by location and consequence. |
| 4 | Large payoff | Shape changes and staged escalation, purposeful sound accents, optional camera impulse with constrained frequency. |
| 5 | Decoration and aftermath | Smoke, extra lights, debris, trail samples and bloom have bounded time, coverage and priority. Drop these first. |

Use distinct audio layers for urgent alerts, player cast, impact group, reaction peak, damage received and ambience. Duck or coalesce decorative sounds when an urgent cue arrives. Limit per-class voices and event admission per frame separately. Consider optional controller haptics for significant contact or damage with capability detection and its own control. Visual feedback remains sufficient with audio and haptics disabled. Offer flash reduction, camera shake off, independent loudness controls and robust non-colour distinctions. Follow photosensitivity guidance for the default build too.

## 12. Concrete gameplay scenarios

- A committer winds up through an occupied lane as basic Fire hits land. Its direction and timing stay distinct from friendly effects. A short impact sound and displacement confirm the player's interruption. A dead target loses its threat cue immediately.
- Water touches heated space near a basin. A visible transformation begins at the overlap, persists with a boundary, and bends into a second lane under Air. The sound evolves from local contact to a single chain peak. The player can trace where it came from without recognizing every contributing particle.
- During an optional companion prime and player detonation, rim shapes distinguish the ally's product from hostile danger. In a worst-case burst, lower tier keeps both boundaries but sacrifices tertiary spark layers.
- A large boss footprint announces a directional sweep. Motion and an aligned warning show a clear refuge. After a phase, staged debris outside the threat layer celebrates a kill while the player can still aim and move.

## 13. Architectural implications

Consume authoritative phases, geometry, stable event ordering and generation-safe actor/effect IDs. Capture enough origin/shape/identity information for committed effects whose owner already despawned. Never approximate a dangerous boundary through decorative lifetime. Effects can vary without entering the gameplay hash. Coalesce duplicate decoration in presentation, with an explicit fallback for missing mappings. Reduce overhead by profiling full snapshot scans and per-damage player lookup before changing the bridge.

Use reusable edge contour, anticipation, impact, trail, ring, debris, dissipate and sound envelopes. Batch archetype visuals with MultiMesh or equivalent, measuring culling and animation constraints. Pool emitters and sound sources if creation churn appears, instrument queue admission, and cap active lifetimes, sectors/screen coverage, shader-heavy layers, voices and trail samples. Particle render bounds, local lights and shadows need separate budgets. Prototype low and standard tiers and stress toggles as distinct workloads. Add quality tiers that degrade atmosphere and decoration first, with protected states fixed even at dropped frame rates.

## 14. Milestones

| Stage | Proposed work |
| --- | --- |
| M4 | Keep placeholder art while testing warning, hit, stagger/displacement and defeat. Profile per-entity and per-event feedback costs with real attacking crowds. |
| M5/M6.5 | Build minimal reaction edges, product/ownership cues, branch confirmations and audiovisual controls. Evaluate high and reduced sensory conditions on a crowded identical replay. |
| M7 | Run the sustained 300-enemy gate with stand-in effects and 500 stress characterization. Include dense overlaps and representative workload definitions. The written M7 workload names active companions before M8. Preserve numeric thresholds, disclose absent companion behaviour or clearly mark an actor proxy, and repeat with the real companion at M8. |
| M8/M9 | Add ally attribution and preserve arena coverage/contrast in the worst source and reaction overlaps. |
| Production decision | Compare timeboxed matched 2D and stylized 3D samples, including a benchmark and an artist task. Choose one and re-gate under actual production content. |

## 15. Proposed gameplay experiments

| Experiment | Variants and controls | Decision evidence |
| --- | --- | --- |
| Feedback hierarchy | Same replay, reduced/short/saturated effects; hold action semantics and geometry fixed. Ask players to identify attack, exit, product and success. | Compare warning misses, recognition, perceived power and comfort. Pinpoint when decoration hides causality. |
| VFX budget | Hide ambient particles, cut alpha footprint, remove light/shadow or reduce trail samples separately. Same scripted crowd counts, camera and inputs. | CPU/GPU profiles, event counts, frame quantiles and cue preservation at each step. |
| Sustained hardware | Release M1 iPad. Cold start and soak. 300 attack-capable enemies with a melee/ranged mix, churn, field/projectile load and declared reaction peaks. Test 500 stress plus clustered and separated effect workloads. Controlled brightness, Hz, power and ambient conditions. | Record thermal state, GPU where observable, CPU budgets and input-to-visible latency. Apply M7 planned gate: frame p99 ≤ 16.7 ms, at most 1% over budget, sim p99 ≤ 4 ms, flat memory over 30 minutes and thermal state each minute. Stress measures headroom. Re-gate production visuals. |
| Audio and accessibility | Individual and coalesced hit audio, low flash, shake off, sound muted, optional supported controller vibration. Same encounter cadence. | Identify damage and threat source at equivalent pressure. No state/aim predictability loss between settings. Test captured worst overlap for photosensitivity. |
| Pipeline sample | One enemy, one normal attack, one persistent reaction and one peak in each renderer. Match camera, animated action phases, projected effect coverage and equivalent cue tiers. | Compare shader cost, memory, frame pacing, legibility and measured author time to produce and revise assets. New assets and iteration hours are part of the comparison. |

**Measured baseline.** On the historical M3b release benchmark's second run, 300 bouncers used 80 µs average and 114 µs p99 per simulation tick and 8.75 ms frame p99. Work windows were five seconds and omitted active actions/feedback. The 56.9 ms median press-to-active closure measure includes windup. These observations establish neither representative 300-enemy capacity nor sustained thermals. P02.

## 16. Dependencies and cross-session considerations

R4 supplies vulnerable bodies, lane threats and death contrast. R5 supplies unique motions, participant ownership and links between transformations. R7 needs a reticle and comfort across drag/hold/pause. R9 supplies routes and atmospheric contrast. R10 requires ally primes and recoveries to remain local and visually distinguishable. Preserve these task-critical semantics before visual quality reduction.

## 17. Recommended decisions

| ID | Status | Decision and alternatives | Evidence and confidence | Dependency, impact and approval |
| --- | --- | --- | --- | --- |
| R11-D01 | ADOPT RECOMMENDED | Cue priority based on gameplay consequence and distinguish baseline from peak. Alternative intensity by raw hit count. | S11-01/02/03, S09-09. High rationale, medium relative effectiveness. | R4/R5/R7/R9/R10. Cue mapping and accessibility. Review before M4 feedback. |
| R11-D02 | PROTOTYPE AND COMPARE | Bounded presentation admission, spatially aggregated audio/decoration, protected telegraphs. Alternative per-entity maximum effects. | S11-04–07 and P02. High cost rationale, low exact budget confidence. | M4/M7, target device requirements. Choose any structural change from profiles. |
| R11-D03 | PROVISIONAL | Independently adjustable motion, flash and audio. Haptics auxiliary only via supported hardware. Alternative fixed feedback. | S11-08/09/10 and P01. High rationale. | R7/M6.5/M11. Accessibility controls and device capability. Owner review before production. |
| R11-D04 | OWNER DECISION REQUIRED | Choose production renderer after matched asset and hardware sample. Alternatives layered 2D or stylized planar 3D presentation. | S11-04–07 and P02 document trade-offs. Low prior selection confidence. | M7/production re-gate. Large effects on art cost and runtime. Decide after prototypes. |

## 18. Remaining uncertainties

Per-encounter costs of emitters, event grouping, culling, lighting and post-processing require measurement. The right counts and tolerances depend on assets and gameplay cadence. Accessibility settings depend on actual combined cue output in bright and dim conditions. No art solution is selected here.

## 19. Questions requiring owner approval

Can the project fund a tightly matched 2D and stylized 3D experiment before choosing a production path, or should one art direction be picked for a single reversible feasibility spike? Which default spectacle intensity and sensory settings should the playtest compare? M4 needs cue priorities, not a renderer choice.

## 20. References and verified source links

[P01–P04, S09-09/10 and S11-01–10 in the source index](sources/source-index.md).
