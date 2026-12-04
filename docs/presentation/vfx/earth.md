# ElementWeaver — Earth VFX direction

**Revision:** 0.4 · 2026-12-04 (M6.1b: EH01, ED01)  
**Status:** Owner-selected creative direction; in review for design lock. No production implementation authorized.  
**Source:** [Earth moveset v0.3](../movesets/earth.md). **Companion:** [Earth animation](../animation/earth.md).

## Sovereign Geomancy

Owner selected hybrid: A Sovereign Bedrock as the primary body (coherent bold stone, strong facets and sparse structural cracks), C Primordial Geomancy as mythic geometry and natural dark mineral layering, B Seismic Fury as secondary fragmentation at strong impacts. Earlier 60/30/10 split is an illustrative creative recommendation, not a mandatory allocation. Warm sandstone and dark slate are concept palette suggestions, not locked colors. No generic brown energy, glowing runes, magical circles, thin crescents, unsupported floating chunks or particle-dominated main silhouettes.

Wide 3/4 top-down gameplay view; assess at actual camera scale with enemies present. Body mass must remain legible without particles. Maintain coherent volume, natural irregular silhouettes, contact shadows, recognizable extraction scars and low dust. Large stones may use stylized exaggerated motion, not full physical simulation. Active gameplay fields must read differently from decorative aftermath.

## Individual effects

<a id="e01"></a>

### E01 — Stone Fist

[Move specification](../movesets/earth.md#e01) · [Animation](../animation/earth.md#e01)

- **Shape and peak silhouette:** One small rock with blunt leading face and clear facets; smaller than the old character-sized study. No literal stone fist.
- **Major phases and motion:** Local fracture → short upward extraction → low directed flight → contact or authoritative endpoint → fragments settle.
- **Secondary components and aftermath:** Few angular fragments; low dust at extraction and contact; no energy trail, satellite rocks or lingering solid obstacle.
- **Technical/readability constraints:** Match projectile geometry and endpoint to core; use reusable rock forms and simple transforms.
- **Reference status:** [Early E01 study](references/earth/e01-early-study.png) — material and extraction only; scale, arm exchange and recovery incorrect.

<a id="e02"></a>

### E02 — Mountain Sweep

[Move specification](../movesets/earth.md#e02) · [Animation](../animation/earth.md#e02)

- **Shape and peak silhouette:** One massive, thick, irregular slab with long axis approximately along aim, broad side face leading lateral movement.
- **Major phases and motion:** Origin-side fracture → partial raise and detachment → continuous lateral slide in front of caster → endpoint deceleration → settle/break. Keep underside near ground; extraction overlaps sweep.
- **Secondary components and aftermath:** Scraping dust, exposed underside, extraction scar, lateral scrape trace and heavy fragments at endpoint.
- **Technical/readability constraints:** Swept lateral footprint requires review. Maintain same coherent volume during slide; no forward projectile, arc blade, second stomp or rotating orbit. Visual rubble nonblocking unless core says otherwise.
- **Reference status:** Corrected isolated visual study outstanding. Prior boards are rejected, not reference assets.

<a id="e03"></a>

### E03 — Tectonic Overturn

[Move specification](../movesets/earth.md#e03) · [Animation](../animation/earth.md#e03)

- **Shape and peak silhouette:** Broad, thick bedrock plates, not thin spikes; successive sections tilt and buckle, increasingly monumental along aim.
- **Major phases and motion:** Local fracture on stomp → first uplift on punch → successive directional overturns → partial settling. No whole-region collapse redesign.
- **Secondary components and aftermath:** Fragments and dust follow the leading geological motion; keep lane visible and separate from E05 active fault.
- **Technical/readability constraints:** Directional geometry, hit timing, widening, section count and persistence are candidates. No solid obstacles unless authorized. Use reusable plate variants, staggered transforms.
- **Reference status:** Corrected isolated visual study outstanding; previous boards misrepresented choreography.

<a id="e04"></a>

### E04 — Stone Bastion

[Move specification](../movesets/earth.md#e04) · [Animation](../animation/earth.md#e04)

- **Shape and peak silhouette:** Tall continuous Great Stone Wall, connected natural slabs with substantial foundation, open ends; not low rampart or single tilted slab.
- **Major phases and motion:** Fracture footprint → near-simultaneous upward rise → abrupt lock → stationary temporary barrier → expiry/collapse when core removes barrier.
- **Secondary components and aftermath:** Dust at foundation during rise, settling chips and structural seams. Collapse leaves low nonblocking rubble.
- **Technical/readability constraints:** Height, width, duration and collision onset/offset unvalidated. Avoid visual gaps in blocking wall; avoid covering enemies, use camera readability tests. Render physical wall only when authoritative barrier supported; prototype shock remains until approval.
- **Reference status:** [Great Stone Wall shape study](references/earth/e04-wall-shape.png) — selected formation reference, not approved dimensions/timing. Image was generated during E05 and is explicitly NOT Fault.

<a id="e05"></a>

### E05 — Fault

[Move specification](../movesets/earth.md#e05) · [Animation](../animation/earth.md#e05)

- **Shape and peak silhouette:** Continuous low displaced ground fault with restrained branch cracks and a visible offset. Traversable-looking, no tall rocks or deep chasm.
- **Major phases and motion:** Local origin → continuous directional fracture → subtle shear/offset → interactive fault remains → settle/expire with authoritative lifetime.
- **Secondary components and aftermath:** Small chips and local dust settle rapidly, clear main seam remains. Active fault visually distinguished from residual scars.
- **Technical/readability constraints:** Preserve existing fault_line geometry, lifetime and reactions. Use surface decals/meshes and small offsets, not actual terrain deformation or new movement block.
- **Reference status:** Correct isolated study outstanding; earlier wall image is not E05.

<a id="e06"></a>

### E06 — Cataclysm

[Move specification](../movesets/earth.md#e06) · [Animation](../animation/earth.md#e06)

- **Shape and peak silhouette:** Original monumental sequential rock bursts across battlefield; coherent large geological masses with visible fractures.
- **Major phases and motion:** Hammer and outward command visually cue existing sequence → original staggered eruptions → settling debris/fault and crater markers. Preserve existing target shape and event order.
- **Secondary components and aftermath:** Heavy selected fragments and localized dust; fault and crater markers reflect actual gameplay state; no new persistent mountains or damage field.
- **Technical/readability constraints:** No new collapse stage, radial expansion mandate, hits, reaction behavior or duration. Source baseline ~3 s, verify core. Align animation to existing commit/propagation rather than delay the sequence for new wind-up.
- **Reference status:** Isolated E06 visual study outstanding; previous A+C collapse proposal superseded.

<a id="eh01"></a>

### EH01 — Monument Drive

[Move specification](../movesets/earth.md#eh01) · [Animation](../animation/earth.md#eh01) · Owner-approved creative concept (M6.1b)

- **Shape and peak silhouette:** One massive upright geological formation, broad and wall-like, with substantial thickness and coherent mass. Natural irregular surfaces show layered bedrock and strata. The recommended formation is a Layered Bedrock Wall with the readable silhouette of a Flat Monolith.
- **Major phases and motion:** Ground fractures and restrained debris as it rises → heavy horizontal surge (Heavy Sudden Surge) with ground-contact dust and displaced fragments, staying upright → crushing interaction with enemies and ground → settles into a stationary physical wall → collapses or fragments naturally on authoritative expiry or removal.
- **Technical/readability constraints:** The visual footprint must match the authoritative moving and settled collider. Dust must not obscure the stone body. The settled wall should read as related to E04's wall but distinct in proportion (monolith vs bastion).
- **Avoid:** ballistic trajectories, catapult motion, falling meteors, rolling boulders, detached small rock projectiles, thin rectangular magical barriers, excessive dust, repeated eruptions resembling E03 or E06, continuous channelling.

<a id="ed01"></a>

### ED01 — Seismic Leap

[Move specification](../movesets/earth.md#ed01) · [Animation](../animation/earth.md#ed01) · Owner-approved creative direction (M6.1b)

- **Launch:** A compact, substantial angled pillar bursts from fractured ground with clear physical propulsion and small fragments, then crumbles shortly after. Cosmetic; no solid or hit.
- **Airborne:** A clear directional leap silhouette with visible ground separation, reading clearly as passing over enemies and walls it crosses; no flight trails; momentum and weight.
- **Landing:** A compact radial seismic shockwave with ground fractures from the landing point, small stones and restrained dust. Strong and brief. Coverage matches the authoritative damage and knockback radius. Must not resemble a large-scale Earth Ultimate.

## Reference register

| File / study | Permitted use | Limitation |
|---|---|---|
| [Style comparison](references/earth/style-comparison.png) | Material language A/B/C; hybrid selected | Scale exaggerated; not a final effect asset |
| [E01 early study](references/earth/e01-early-study.png) | Material, visible origin and low trajectory | Rock too large; raising/striking arm exchange and recovery inadequate |
| [E04 Great Stone Wall](references/earth/e04-wall-shape.png) | Tall natural connected wall shape | No approved dimensions or camera validation; generated at wrong checkpoint; not E05 |
| Earlier E02/E03 combined boards (excluded) | None as production reference | Infographics; slab travels forward, punch unclear; rejected |
| Earlier E04 Bedrock Rampart (excluded) | None for current formation | Owner chose tall wall, not ridge |
| E05/E06 | Pending | Need isolated correct visual studies |

All included images are static generated exploration references, not runtime sprites, meshes, animation assets or approved production frames. Written decisions take precedence. Do not derive hit geometry or timing from pictures. When developing further, generate one move per study, no text or infographic, actual wide 3/4 camera; review body-only, element-only and synchronized motion separately. Keep E02 lateral movement visibly distinct from E01 flight. E03 closed-fist punch must be clear. E05 must not render a wall. E06 must show original eruption behavior, not discarded collapse redesign.

## Implementation-aware exploration (not authorization)

Godot 4 presentation must consume independent Rust gameplay state/events. Reuse solid rock bodies, fracture variants, surface decals, simple transforms, pooled/instanced debris and localized dust. Mesh instancing or sprite-based methods are options, not a renderer selection. No full dynamic fracture physics, terrain deformation, or fragment rigid-body simulation is required. Test on M1 iPad Pro, with dense hordes and overlapping elemental reactions; measure actual frame time, memory, draw calls, overdraw and effect counts before budgets are set. Bound secondary effects and reduce them first under load; preserve primary telegraphs, footprints and authoritative field state. No new production implementation authorized.

### E04 feasibility gate

Owner selected temporary physical Great Stone Wall. Candidate initial rules (not individually owner-approved): open-ended barrier across aim, blocks ordinary player/enemy movement, enemy detours around ends, no initial destructibility, one active barrier limit, finite duration, projectile blocking separate. Verify Rust authoritative collision, pathing/avoidance, placement validity near existing obstacles and occupied cells, overlap resolution, anti-trap routes, enemy congestion, expiry/replacement cleanup, movement and dodge semantics, projectile/field interactions and actual camera occlusion. Test dense hordes on target hardware. If infeasible, return to owner with evidence and displacement-only Broken Ground fallback; do not silently replace. No actual wall in prototype until mechanics approved.
