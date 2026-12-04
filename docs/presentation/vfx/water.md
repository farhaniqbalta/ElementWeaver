# ElementWeaver — Water VFX direction

**Revision:** 0.6 · 2026-12-04 (M6.1b: WH01, WD01)  
**Status:** Owner-selected move intentions; revised basic-attack blocking pending motion review and design lock. No production implementation authorized.  
**Source:** [Water moveset v0.5](../movesets/water.md). **Companion:** [Water animation](../animation/water.md).

## Sovereign Waters (working title)

Selected hybrid: Oceanic Majesty supplies primary mass, irregular volume, momentum, rolling turbulence and collapse; Celestial Azure supplies refined deep azure/teal interiors, selective aqua translucency and broad surface highlights. Foam, splashes and droplets support, never replace, the coherent main body. Water must stretch, fold, compress, spread and settle naturally. No blue fire, glowing energy blades, glass sculptures, laser beams, uniform tubes, excessive additive glow, magical rings or decorative circles. No full fluid simulation or actual physical conservation required.

Wide 3/4 top-down gameplay view; assess with enemies and overlapping reactions. Primary water body must read without particles. Active water fields must differ from cosmetic wetness; no unsupported hits, collision or fields. Preserve W01 low outward sweep, W02 low folding return and W03 alone as the towering breaker among strikes. W04 is localized finite pool, W05 relocation, W06 atmosphere and rainfall.

## Individual effects

<a id="w01"></a>

### W01 — Rising Current

[Move specification](../movesets/water.md#w01) · [Animation](../animation/water.md#w01)

- **Shape and peak silhouette:** One medium-volume elongated asymmetrical body; broad rounded leading shoulder, tapering trailing volume, predominantly horizontal below waist height. No thin blade.
- **Major phases and motion:** Low left gather (P0) → stretch with right palm scoop → lateral sweep across forward space → decelerate at right-front (P1) → handoff or settle. In chain, retain current orientation and compatible flow into W02; no respawn or new hit on handoff.
- **Secondary components and aftermath:** Broad internal flow, selective foam at leading edge, few droplets and shallow splashes; no implied persistent field.
- **Technical/readability constraints:** No detached bullet, straight jet, rigid tube, complete orbit, tall breaker or thin energy crescent. Match contact to core; residual water cannot hit.
- **Reference status:** [W01 exploratory board](references/water/w01-exploratory-board.png) — use main body and general sweep only; timing/dimensions/pose labels illustrative. Correct isolated study outstanding.

<a id="w02"></a>

### W02 — Ebbing Current

[Move specification](../movesets/water.md#w02) · [Animation](../animation/water.md#w02)

- **Shape and peak silhouette:** Broad low folded water body, irregular open horseshoe with thick returning end, slightly fuller than W01. Keep main height low; no tall rolling crest.
- **Major phases and motion:** Inherit right-front current at P1 → bend leading end as right palm rolls inward → low right-to-left return sweep → fold inward as left palm receives → compact already-compressed collection at left-front (P2). Collection is W03 preparation, not a new hit or separate charge.
- **Secondary components and aftermath:** Curved internal currents, foam at turning edge, restrained separated droplets. No independent residual attack.
- **Technical/readability constraints:** No full orbit, vertical breaker, enemy suction, detached projectile, mirrored independent W01 cast or duplicated mass. Collection is not an attack.
- **Reference status:** Correct isolated study outstanding. Both attempted W02 images reproduced W01 boards and are excluded. Written trajectory governs.

<a id="w03"></a>

### W03 — Breaking Tide

[Move specification](../movesets/water.md#w03) · [Animation](../animation/water.md#w03)

- **Shape and peak silhouette:** One monumental broad ocean breaker, substantial base, deep blue-green interior, thick curling crest and irregular turbulent front.
- **Major phases and motion:** In chain, inherit already-compressed P2 mass → expand forward with double-palm extension → rise → rolling collapse → spreading wake. Standalone entry may gather/compress equivalent mass. Crest folds and deforms, not a rigid silhouette translating unchanged. After release, breaker remains independent while hands circle down for repeat; W01 forms new visual water, never recalls the breaker.
- **Secondary components and aftermath:** Heavy selective whitewater at collapse, directional currents, droplets, actual wake/fields and cosmetic splashes distinguished.
- **Technical/readability constraints:** No thin crescent, rigid wave-shaped projectile, independent water bullets, magical explosion or mandatory channel. Align moving front with core; no additional damage from foam.
- **Reference status:** [W03 isolated peak study](references/water/w03-breaking-tide.png) — selected silhouette and material; not motion, dimensions or contact validation.

<a id="w04"></a>

### W04 — Rising Spring

[Move specification](../movesets/water.md#w04) · [Animation](../animation/water.md#w04)

- **Shape and peak silhouette:** One broad shallow irregular pool centered on selected ground, fed briefly by modest bubbling water emergence. Natural wet edges, ground visible through shallow water.
- **Major phases and motion:** Moisture beads/seepage → short upward extraction → lateral spreading → stop supply → settling ripples and finite pool.
- **Secondary components and aftermath:** Small bubbles, short splashes, expanding ripples, wet ground; clear active field boundary without artificial magic ring.
- **Technical/readability constraints:** No river lane, continuous fountain, infinite spring, tall geyser, rock eruption, terrain deformation or actual groundwater requirement. Local pool mechanics need separate approval.
- **Reference status:** Correct isolated study outstanding. Earlier W04 attempt depicted W03 breaker and is excluded; earlier river concepts superseded.

<a id="w05"></a>

### W05 — Draw

[Move specification](../movesets/water.md#w05) · [Animation](../animation/water.md#w05)

- **Shape and peak silhouette:** One coherent elongated stream between actual source and destination during relocation; variable thickness, selectively lifted low-to-medium arc, not a rigid conduit.
- **Major phases and motion:** Source disturbance → extraction/stretch → directed travel → deposition → settle. Source reduces and destination grows only according to core; visual continuity not mass simulation.
- **Secondary components and aftermath:** Directional surface currents, restrained droplets, deposition splashes and settling ripples.
- **Technical/readability constraints:** No energy beam, rigid tube, detached projectile, towering wave, orbit, unsupported simultaneous sources or duplication. No mandatory link through caster’s hands; match actual movement and fallback.
- **Reference status:** [W05 isolated relocation study](references/water/w05-draw.png) — source-to-destination continuity and selective elevation only; actual path, target and volume unresolved.

<a id="w06"></a>

### W06 — Torrential Dominion

[Move specification](../movesets/water.md#w06) · [Animation](../animation/water.md#w06)

- **Shape and peak silhouette:** One monumental irregular storm mass with descending dense rain curtains; broad shallow flooding develops beneath according to actual field coverage. Cloud must not hide battlefield.
- **Major phases and motion:** Condense → expand over targeted region → intense persistent downpour → accumulation of water products → storm dissipates; surviving water settles.
- **Secondary components and aftermath:** Ground splashes, overlapping ripples, moving shallow water, restrained mist and local darkening. No decorative lightning.
- **Technical/readability constraints:** No lightning, tornado, water meteors, wave attacks, magic circles, opaque full-screen cloud or sustained channel. Preserve enemy telegraphs, silhouettes and actual source footprint; no new mechanics.
- **Reference status:** Correct isolated study outstanding. Both W06 generations reproduced W05 boards, excluded. Cumulonimbus is inspiration, not a copied shot or runtime reference.

<a id="wh01"></a>

### WH01 — Raging Current (Horizontal Orbit and Liquid Water Bolts)

[Move specification](../movesets/water.md#wh01) · [Animation](../animation/water.md#wh01) · Owner-approved creative direction (M6.1b)

- **Shape and peak silhouette:** A substantial horizontal water ring circulates around the caster at about waist height. It keeps recognisable ring geometry for the whole channel, with organic internal movement and subtle surface deformation.
- **Major phases and motion:** Gather → ring establishes → portions separate, compress and accelerate toward the aim as rapid successive bolts → release stops new bolts and the ring disperses. Bolts already launched resolve under authoritative rules.
- **Bolts:** Substantial, irregular, elongated liquid bodies with visible volume, flowing tails and restrained droplets. Bolts originate from the ring, not the hands. They splash and disperse on impact, and on a Stone Bastion where a wall stops them. **Splash is cosmetic only:** no impact pool, wet field or soaked status.
- **Technical/readability constraints:** Bolt count follows authoritative emission and live caps. Use pooled, bounded bolt visuals sized to the live bolts the core allows. The ring must not read as a shield or radial hit. No visual depletion of the reservoir.
- **Avoid:** ice shards, blue energy bullets, rigid magical rings, gun muzzle flashes, hand-origin bolts, persistent impact pools, shield visuals.

<a id="wd01"></a>

### WD01 — Water Ski

[Move specification](../movesets/water.md#wd01) · [Animation](../animation/water.md#wd01) · Owner-approved creative direction (M6.1b)

- **Shape:** One cohesive shallow body of flowing water beneath and around the feet; natural liquid deformation, flowing edges, restrained foam and spray.
- **Motion:** The current's movement shows the authoritative acceleration and deceleration. Spray must not obscure the character.
- **Aftermath:** A small visible pool at the **authoritative** destination, shown from the real wet field for its gameplay lifetime. That field is the only persistent element; there is no reactive trail along the path. Draw relocation moves the visual with the field.
- **Avoid:** solid blue platforms, ice surfboards, separate roller-skate shapes, excessive spray, a persistent trail.

## Basic combo continuity

Follow [animation shared poses and blocking](../animation/water.md#basic-combo-blocking-contract). W01 and W02 maintain the apparent same main body through the seam when chained; W02 ends with the compact mass already prepared for W03. Align deformation and velocity across seams without hiding a respawn behind foam. Visual continuity is not physical conservation or an extension of the hit window. On interruptions let only cosmetic residue settle; actual committed effects and fields remain authoritative. W03→W01 repeats use a new apparent mass, not reverse movement of the released breaker. All selected silhouettes and W04–W06 visual directions are unchanged.

## Reference register

| File / study | Permitted use | Limitation |
|---|---|---|
| [Initial hybrid benchmark](references/water/hybrid-style-benchmark.png) | Oceanic volume and refined azure surfaces | Static W03-like scene, not dimensions or runtime asset |
| [W01 exploratory board](references/water/w01-exploratory-board.png) | General body and outward sweep | Board includes unapproved numerical labels and superseded arm blocking; isolated study pending |
| [W03 isolated peak](references/water/w03-breaking-tide.png) | Thick curling breaker silhouette and material | Not motion or hit geometry validation |
| [W05 isolated relocation](references/water/w05-draw.png) | Connected source-to-destination stream, selective lift | Not authoritative target, elevation or volume |
| W02 attempts (excluded) | None | Repeated W01 boards |
| W04 attempt (excluded) | None | Repeated W03 breaker; river design superseded |
| W06 attempts (excluded) | None | Repeated W05 boards |
| Earlier combined boards and body pose studies (excluded) | None as production assets | Infographics, unapproved proportions and insufficient motion validation |

All included images are static generated exploration references, not runtime sprites, meshes or animation assets. Written decisions take precedence. Do not derive hit geometry, timing or scale from pictures. Generate isolated one-move studies without labels or infographics, actual wide 3/4 gameplay camera. Correct missing studies without reopening selected directions unless evidence warrants owner review.

## Implementation-aware exploration (not authorization)

Godot 4 presentation consumes independent Rust core state/events. Candidate reusable components: deformable spline/ribbon meshes with substantial cross-section and variable width for W01/W02/W05; deforming wavefront and crest for W03; field-driven ground meshes/decals for pools and wakes; broad directional flow textures, stylized normal shading and foam masks; bounded pooled droplets; layered cloud representation and batched localized rainfall for W06. These are options, not selected rendering architecture. Avoid full fluid simulation, mandatory screen-space refraction, heavy volumetric clouds and unbounded transparent particles. Preserve main bodies, enemy telegraphs and field footprints under load; reduce secondary effects first. Measure frame time, memory, draw calls, overdraw and effect counts on M1 iPad Pro with hordes and overlapping reactions before setting budgets.

### W04 feasibility gate

Owner selected finite extracted pool, not a replenishing spring. Existing directional four-wake baseline remains until gameplay change approval. Evaluate target placement, pool geometry, lifetime, field type and limits, overlap, reaction rules, Draw eligibility and cleanup. No environmental water availability constraint, terrain deformation, new resource economy or automatic refill. Return to owner if the selected source cannot be supported; do not silently revert to a river.

### W06 readability gate

Retain existing storm and child-field semantics; verify current core. Test dense rain, cloud occlusion, ground splashes and water accumulation with enemies and overlapping effects at wide camera. Cloud may need translucent/layered or offset presentation to preserve combat visibility; no rendering method locked. No lightning or new effects implying additional damage.
