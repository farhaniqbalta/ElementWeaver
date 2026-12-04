# ElementWeaver — Air VFX direction

**Revision:** 1.1 · 2026-12-04 (M6.1b: AH01, AD01)  
**Status:** Owner-approved creative direction; gameplay reconciliation and design lock pending. Not implementation authorized or validated.  
**Source:** [Air moveset, revision 0.2](../movesets/air.md) · [Master moveset, revision 0.2](../movesets/README.md)  
**Companion:** [Air animation](../animation/air.md) · [Reference register](../references/air/README.md)

## 1. Approved visual identity

**Hybrid C+B: Living Current + Atmospheric Fury.** Living Current defines the default wind material: coherent, layered translucent airflow with continuously deforming shape, irregular internal circulation and porous edges. Atmospheric Fury supplies localized compression, powerful turbulence, pressure distortion and environmental displacement at high intensity. This is one coherent material with varying intensity, not two unrelated effects. Celestial Wind was not selected as a separate direction; restrained pearlescent highlights may support readability but should never dominate the atmosphere.

Air expresses freedom, circulation, acceleration, pressure and redirection. It is not transparent Fire, colorless Water, generic white energy or a collection of tornadoes. Use wide 3/4 top-down gameplay framing. Nature references (dust devils, atmospheric storm bands, turbulent jets, vortex visualization) inform motion rather than requiring physical simulation.

### Shared wind anatomy

| Component | Direction |
|---|---|
| Primary atmospheric body | Substantial readable volume even with secondary particles and distortion disabled; porous translucent layers, not an empty outline |
| Internal currents | Directionally coherent streamlines and local eddies, varying speed, phase and thickness; motion along and around the intended axis |
| Organic deformation | Continuous axis/edge deformation and irregular thickness; avoid fixed symmetrical helices or rigid spinning shells |
| Pressure | Local compression, expansion and controlled refraction; avoid full-screen distortion or misleading force boundaries |
| Secondary particles | Restrained dust, leaves and environmental debris following apparent airflow; support rather than substitute for body |
| Material/value | Neutral silvery gray-white, subtle cool undertones; layered value contrast, restrained highlights, no solid emissive core or ice-like shine |
| Dissipation | Lose coherence into smaller currents that disperse naturally; no abrupt deletion or generic energy dissolve |

Use organic instability within a clear silhouette. More density is not automatically more powerful; preserve environmental reference points and readable threat silhouettes. Color, lighting, opacity and exact parameters are unapproved tuning values. No particle color or glow should be the only means of identification.

## 2. Individual moves

<a id="a01"></a>
### A01 — Wind Sweep

[Moveset A01](../movesets/air.md#a01) · [Animation A01](../animation/air.md#a01) · `air_strike_1`  
**Approval:** Keep current wind body; Turning Palm + Circle Step.  
**Primary identity:** Directional sweeping force, broad curved atmospheric front. Preserve the approved peak study rather than substituting a different shape.

![A01 approved peak visual reference](../references/air/a01-peak.png)

- **Body:** Substantial curved bank of air with depth; open, asymmetric arc follows caster's lateral palm sweep, then escapes forward. Existing reference has a crescent-like outline; retain the approved overall appearance while avoiding a thin solid blade or repeated extra crescents.
- **Internal motion:** Flow along the sweep, localized rolling eddies and pressure buildup at advancing edge, organic trailing separation. The direction of propagation must remain obvious.
- **Phases:** Local gathering during yield → wind grows along rotating gesture → compression and directional release at authoritative commit → broad peak gust propagates → trailing currents separate and disperse. No required persistent aftermath.
- **Secondary:** Sparse ground dust and debris following actual apparent direction; restrained edge distortion at peak. No decorative rings or luminous cutting core.
- **Readability:** Distinct curved directional front, not radial dome or axial beam. Align moving contact and release with authoritative geometry; no damaging-looking extension beyond agreed region.
- **Technical candidates:** Reusable deformable curved body, directional flow/noise and limited supporting particles; no renderer decision.

Reference: [integrated study](../references/air/a01-integrated.png). Timings and hit-area diagram are not approved.

<a id="a02"></a>
### A02 — Air Dome

[Moveset A02](../movesets/air.md#a02) · [Animation A02](../animation/air.md#a02) · `air_strike_2`  
**Approval:** A, rapidly expanding atmospheric dome; choreography A+B.  
**Primary identity:** Radial pressure release, coherent hemisphere around caster.

![A02 isolated peak reference](../references/air/a02-peak.png)

- **Body:** Translucent hemispherical atmospheric volume with coherent enclosing shape and readable ground footprint. Dome itself is the manifestation; do not attach crescents or separate slashes around or within it.
- **Internal motion:** Irregular circulating airflow within the volume, expanding radially with organic deformation and outward pressure. No rigid glass shell or shield texture.
- **Phases:** Compact gathering near torso → establish circulating volume → rapid expansion synchronized with opening palms → momentary full dome → lose coherence and disperse outward. Avoid prolonged hold or separate slow compression phase as default.
- **Secondary:** Restrained ground displacement cues, dust/leaves driven outward; subtle localized distortion. No barrier sparkle, protection iconography, or visible blocking cues.
- **Readability:** Distinguish from A01 by full hemispherical shape and outward radial motion; distinguish from A06 by momentary expansion rather than persistent inward gathering. Visual expansion must align with eventual radial contact semantics.
- **Technical candidates:** Deformable hemispherical surface or layered volume approximation, radial expansion and moving flow, limited distortion. Keep character and enemies visible through body.

The prototype's expanding 70-degree sector conflicts with this creative direction. Evaluate radial band/contact and displacement separately. No shielding, invulnerability or projectile blocking is approved. [Integrated study](../references/air/a02-integrated.png) is a shape/phase reference, not sustained bubble behavior or timing authority.

<a id="a03"></a>
### A03 — Spiral Gale

[Moveset A03](../movesets/air.md#a03) · [Animation A03](../animation/air.md#a03) · `air_strike_3`  
**Approval:** C, Oscillating Gale; choreography A+B.  
**Primary identity:** Concentrated rotational propagation, horizontal spinning wind pillar of approximately constant width.

![Living Current body study](../references/air/a03-living-current.png)
![Atmospheric Fury body study](../references/air/a03-atmospheric-fury.png)

These two images illustrate the source treatments for the approved C refinement, not a final isolated C render. C means the axis and local thickness deform, not merely a rotating texture over a static mesh.

- **Body:** Substantial horizontal cylinder from near the hand to the rounded/full leading tip. Maintain approximately consistent width from origin to tip, aside from modest organic oscillation. No conical taper, rigid helical ribbon, drill, dragon/animal head or pointed energy beam. The origin should not narrow substantially just because it is near a palm.
- **Internal motion:** Simultaneous rapid axial rotation and strong forward flow; slight centerline oscillation, local sections independently expanding/contracting, irregular turbulent edges separating and reforming. Moderate overall oscillation, stronger edge turbulence; preserve recognizable cylindrical body and overall direction.
- **Phases:** Local air gathering during torso coil → horizontal axis established → full-width release at commit → advancing rotating body with organic axis movement → independent propagation → dispersal into fast-moving air. No sustained beam-firing posture or mandatory channel.
- **Secondary:** Small entrained particles and local pressure distortion that follow forward/rotational motion, not decorative orbiting sparks. Body must read without them.
- **Readability:** Clear horizontal axis, distinct from A04's vertical vortex and A01's curved front. If only the advancing front has contact, visual language must clearly distinguish active front from non-contact wake. Do not imply whole-column contact without approval.
- **Technical candidates:** Flexible centerline/deforming cylindrical body with axial flow and separate noise/deformation controls. Avoid static funnel mesh rotated as a rigid object. Match world-space orientation to authoritative aim and shape.

The current travelling circular projectile is a comparison baseline. Leading-region versus full-column contact is unresolved; full-column contact was the creative lead's preference to explore, not an owner-approved mechanic. [Integrated study](../references/air/a03-integrated.png) shows phases but has an excessively tapered origin and inaccurate timing labels; disregard them.

<a id="a04"></a>
### A04 — Wandering Cyclone

[Moveset A04](../movesets/air.md#a04) · [Animation A04](../animation/air.md#a04) · `air_crosswind`  
**Approval:** Inferred from acceptance of recommendation: Dancing Vortex B with C-type base turbulence; Rolling Palms + Dancing Vortex choreography.  
**Primary identity:** Compact travelling vertical vortex, inspired by a dust devil.

![A04 travelling cyclone visual reference](../references/air/a04-peak.png)

- **Body:** Localized vertical funnel/column with flexible swaying axis, organic uneven silhouette and visibly grounded rotating base. Retain a coherent atmospheric body without relying on dust alone. Smaller than Tempest in battlefield coverage, not a miniature hurricane.
- **Internal motion:** Continuous upward and rotational flow, varying shape/lean; stronger irregular turbulence near lower body. Slightly irregular travel should be readable, not erratic visual teleportation. Sway is cosmetic unless authoritative footprint changes.
- **Phases:** Local circulation during opposing palms → vertical form rises → gentle release/detach → independently travels while maintaining rotation → gradually widens/weakens and disperses at expiry. No permanent caster connection.
- **Secondary:** Dust/leaves near ground, short turbulent wake, restrained distortion; no implied enemy airborne lift or additional damage from cosmetic debris.
- **Readability:** A04 owns the tornado silhouette; vertical height and local moving footprint must remain obvious at wide 3/4 view. A06 owns the broad hurricane silhouette. Keep ground interaction aligned with authoritative area.
- **Technical candidates:** Deformable vertical centerline/funnel with reusable flow material and ground accents, anchored to actual independent field positions. Cap density and active effects only after measurement/gameplay review.

Path decided: straight travel only ([M61-D07](../../design-decisions.md#m61-d07)). Moving fields ignore map colliders, so the cyclone passes through walls and stops at the arena edge until it expires; show that honestly. Speed, duration, force, active limits and interaction rules remain open. No autonomous targeting or new target types are approved. [Integrated A04 crop](../references/air/a04-integrated.png) shows formation and travel; dedicated dissipation artwork remains missing.

<a id="a05"></a>
### A05 — Carry

[Moveset A05](../movesets/air.md#a05) · [Animation A05](../animation/air.md#a05) · `air_carry`  
**Approval:** B+C, Enveloping Current + Flowing Path; choreography A+B.  
**Primary identity:** Brief targeted redirection of an existing eligible phenomenon, not a new independent wind attack.

![A05 redirection example](../references/air/a05-peak.png)

The depicted fire projectile is illustrative only; it does not establish eligibility. A mobile steam-field example is preferred for a later reference, conditional on actual eligibility; no such dedicated artwork was successfully generated.

- **Body:** Readable but subordinate atmospheric wrap around target. Brief initial current may communicate caster-to-target intent, then airflow follows the selected phenomenon. Its original elemental visual identity remains dominant.
- **Internal motion:** Curved local airflow aligns with existing target motion, wraps, turns and releases. Show actual change of velocity/orientation, not an invented curved gameplay trajectory. No persistent magical tether, long beam or independent tornado.
- **Phases:** Subtle eligible-target feedback → brief connection with guiding palm → enveloping current and authoritative redirection → connection disperses → target continues its actual motion and retains properties/attribution. No continued channel or extra attack.
- **Secondary:** Minimal turbulence and directional cues; selection feedback must not falsely imply all nearby fields are controlled. Standalone fallback requires its own presentation after existing behavior is confirmed.
- **Readability:** Wind body must remain legible without particles but not overwhelm target or resemble A03. Water Draw gathers material; Air Carry changes motion. Distinguish steam from the wind wrap by preserving original body and localized flow direction.
- **Technical candidates:** Short-lived procedural curve/wrap driven by authoritative target position, motion and committed result. No predicted path or continuous control unless actual mechanics support it.

Preserve mobile eligibility, fallback and attribution; do not broaden to arbitrary projectiles, constructs, lightning, ice, enemies or environmental objects based on generated art. [Integrated crop](../references/air/a05-integrated.png) illustrates timing relationship qualitatively, not mechanics.

<a id="a06"></a>
### A06 — Tempest

[Moveset A06](../movesets/air.md#a06) · [Animation A06](../animation/air.md#a06) · `ult_air`  
**Approval:** Atmospheric Dominion; B+C, Atmospheric Maelstrom + Living Atmosphere; choreography B+C.  
**Primary identity:** Persistent battlefield-scale, hurricane-like circulation, stationary target region independent of caster.

![A06 mature storm reference](../references/air/a06-peak.png)

- **Body:** Wide low-lying atmospheric spiral system with substantial layered bands, a relatively readable central region and gaps that reveal terrain/enemies. Main silhouette is broad horizontal coverage, circulation about a vertical axis; no dominant vertical funnel. Moderate overall density with strong local intensity. The eye is not a gameplay safe zone.
- **Internal motion:** Multiple atmospheric layers with different flow speeds and deformation, coherent inward gathering and rotation, localized violent turbulence. Irregular bands should evolve over the lifetime, not rotate as a fixed disc or repeat an obviously short loop.
- **Phases:** Gather toward target region during choreography → establish coherent circulation → accelerate and expand to authoritative coverage → commit storm → mature and persist while caster resumes combat → weaken and disperse naturally when authoritative field ends. Formation and recovery timing must agree with commit and actual duration; no need for caster to maintain or remain at center.
- **Layering:** (1) soft upper atmospheric bands establish scale; (2) dominant substantial main circulation communicates force; (3) ground turbulence marks terrain interaction; (4) localized pressure/refraction reinforces the strongest currents. These are presentation layers, not additional independent force sources.
- **Secondary:** Restrained entrained dust, leaves and debris; confirmed enemy/field motion and redirected projectile cues should convey actual impact. No standalone rain, lightning or standing water. No visual promise of new reactions or additional vortex forces.
- **Readability:** A06 owns hurricane silhouette; A04 owns tornado silhouette. Keep threats, caster and other effects legible within bands. No full-screen distortion, opaque wall, or implied safe zone in the eye. Respect stationary target location even when caster leaves.
- **Technical candidates:** Layered procedural meshes, animated noise/flow shaders, restrained GPU particles, selective distortion; no full fluid simulation. Large screen coverage means transparency overdraw and overlapping effects are significant performance risks; measure on M1 iPad Pro.

Preserve documented approximately 10-second prototype baseline for comparison (not a final tuning value), stationary source, enemy pulling/swirl and enemy-projectile redirection. Mobile fields drift inward according to approved rules, not necessarily orbit. [Integrated study](../references/air/a06-integrated.png) is illustrative; ignore timings and any implied caster-centered or sustained control behavior.

<a id="ah01"></a>

### AH01 — Heaven's Breath (Atmospheric Torrent, A)

Owner-approved creative direction, M6.1b ([moveset](../movesets/air.md#ah01), [animation](../animation/air.md#ah01)).

- **Body:** A massive expanding body of mainly forward-flowing air. It has broad coverage, clear directional propagation, continuous forward currents, translucent layered bodies, readable pressure and flow direction, and subtle internal turbulence in the established Air material.
- **Support:** Restrained ground dust, leaves and entrained particles. Affected enemies and eligible phenomena visibly move, following their authoritative motion.
- **Phases:** Expansion on commit → sustained torrent that follows steering → natural atmospheric dispersal after the channel ends.
- **Selected shape:** Atmospheric Torrent. Organic motion is part of Air's style, but do not replace the directional shape with the alternative Living Wind formation.
- **Avoid:** horizontal tornado silhouettes, constant-width rotating cylinders (A03), rigid drills, laser beams, thin crescents, opaque white or blue cones, particles replacing the body, pressure-wave barrages as the default.

<a id="ad01"></a>

### AD01 — Whirling Sphere

Owner-approved creative direction, M6.1b ([moveset](../movesets/air.md#ad01), [animation](../animation/air.md#ad01)). Supersedes the Rotational Evade wind trail (historical).

- **Body:** A compact sphere of rapidly circulating air beneath the character. It has translucent layers, clear rotational flow and organic turbulence, with restrained ground interaction and local distortion.
- **Behaviour:** It persists for the whole ride and deforms with movement and direction changes. It disperses rapidly when the ride ends. It must read as moving air, not a solid magical ball.
- **Aftermath:** none persistent or reactive.
- **Avoid:** solid glowing spheres, mechanical wheels, water-like platforms, prolonged flight, persistent tornado trails, damaging airflow, enemy displacement visuals, and any cue implying continuous invulnerability.

## 3. Combo VFX relationships — approved

A01 → A02 → A03: **Sweep → Expand → Concentrate**. The character's motion provides continuity; already committed effects need not transfer material, momentum resources or state between actions. A01 moves away as A02 gathers; A02 expands and dissipates as A03 coils; A03 propagates independently. No idle resets, mandatory combo order or visual overlap that falsely implies extra hits. Preserve independent standalone casts, whiffs, repeated casts, interrupted actions, movement, dodge and switching. Visuals obey authoritative phases, target state and field expiry. See [animation combo](../animation/air.md#3-integrated-combo--approved).

![Integrated combo and silhouette review](../references/air/air-combo-review.png)

The image is a concept review, not validated gameplay or a timing sheet. A03's narrow origin, A02's shield appearance and A06's caster proximity are known issues; this text takes precedence.

## 4. Distinctiveness and cross-element review — approved direction

| Move | Dominant silhouette | Force | Persistence |
|---|---|---|---|
| A01 | Broad curved front | Directional sweep | Momentary |
| A02 | Hemisphere | Radial outward expansion | Momentary |
| A03 | Horizontal cylinder | Concentrated axial propagation | Short-lived |
| A04 | Vertical vortex | Moving local disruption | Independent persistent phenomenon |
| A05 | Target wrap/curved current | Deliberate redirection | Brief; target continues |
| A06 | Broad regional spiral | Persistent inward gathering | Independent stationary storm |
| AH01 | Broad forward torrent | Sustained directional push | Only while held |
| AD01 | Compact rotating sphere under the rider | Mobility only | Only while riding |

Body-only, grayscale, no-secondary-particle and sound-off tests should preserve these distinctions. Particularly test A01 versus A02, A03 versus A04, A04 versus A06, A05 versus A03, and A02 versus A06. A05 subtlety and Tempest's density/steam overlap are highest-priority readability risks. Earlier qualitative design scores are not empirical validation.

**Air commands motion; Water commands material.** Air has porous atmospheric boundaries, turbulence and dispersal; Water has cohesive liquid volumes, recognizable surfaces, splashes/droplets and material flow. Carry redirects an eligible phenomenon; Water Draw gathers eligible wet material. A06 is horizontal inward circulation; W06 Torrential Dominion should emphasize descending water and ground interaction per the earlier torrential storm intent. This cross-element comparison is provisional pending review against complete Water animation/VFX specifications. Do not create rain/lightning from standalone Air or change reaction rules.

<a id="gameplay-dependencies"></a>
## 5. Gameplay dependencies — separate approval required

The supplied revision 0.2 source is the baseline, not a fresh audit of current repository code. Before implementation, verify actual core contracts and resolve the following.

| ID | Baseline / unresolved question | Required reconciliation |
|---|---|---|
| A01 | Existing swept sector | Align sweep contact/propagation and aim with visual |
| A02 | Existing expanding 70-degree sector | Radial contact, expanding band and displacement; no shield/invulnerability/projectile blocking |
| A03 | Travelling circular projectile | Leading-region vs full-column contact, timing and repeated-hit semantics |
| A04 | Stationary directional crosswind | Straight travelling field (M61-D07; passes through walls, stops at the arena edge), speed, lifetime, force, target/field interactions and active limits |
| A05 | Existing mobile eligibility and fallback | Confirm target eligibility, actual velocity/orientation result, fallback appearance, attribution and interaction semantics |
| A06 | Stationary source, ~10 s baseline | Confirm coverage, pull/swirl, projectile redirection, field drift, lifetime and visual formation; no cosmetic extra sources |
| AH01 | `air_strike_heavy` (full-circle burst today) | Held channel, steering, caster-attached flow, flow on eligible mobile fields ([M6.1b](../M6.1b-heavy-dodge-reconciliation.md#ah01--heavens-breath)) |
| AD01 | Shared `dodge` | Held ride, initial-only invulnerability, Air dodge variant and cooldown ([M6.1b](../M6.1b-heavy-dodge-reconciliation.md#ad01--whirling-sphere)) |
| All | Current authoritative actions, movement and reactions | Aim sampling, phase/commit/contact, cancellation, movement permissions, expiry, ownership, reaction timing and event mapping |

No new damage, knockback, resource, cooldown, range, targeting, duration, reaction or collision rules are approved here. Rust owns authoritative gameplay. Godot only presents confirmed state/results; no visual-driven hits. Do not alter committed effects due to animation reset or element switch unless actual rules require it.

## 6. Technical exploration boundaries

Target Godot 4 with renderer-independent planar Rust simulation and M1 iPad Pro performance reference. Favor reusable scalable real-time visual representations over bespoke expensive effects. Candidate shared controls: shape/axis, local flow direction and speed, opacity/contrast, turbulence, expansion, pressure cues, secondary particle density, field lifecycle. These describe creative needs, not selected interfaces or code architecture.

Consider shared deformable geometry/mesh or other suitable presentation technique, animated flow/noise shaders and bounded particle accents. Prefer scalable variants and maintain recognizable main body when particles or distortion are reduced. Avoid full computational fluid dynamics. Do not select 2D/3D, rig, renderer, precise materials or numeric budget without separate technical evaluation. Measure transparent overdraw, shader/distortion cost, active-field overlap, frame pacing and enemy visibility on target hardware. Do not assume desktop results transfer to iPad.

## 7. Review and validation gate

- [x] Owner approved all six individual creative directions, Hybrid C+B, Atmospheric Dominion, integrated combo, Rotational Evade presentation and distinctiveness.
- [x] Owner approved AH01 and AD01 creative directions (2026-12-04, M6.1b); AD01 supersedes Rotational Evade.
- [ ] Produce/review missing dedicated references where needed: A03 isolated C and body-only variants, A04 dissipation, A05 pose alternatives and eligible steam-field example, A06 isolated storm/alternatives. Correct generated visual discrepancies.
- [ ] Review actual animated body-only and integrated effects at wide gameplay camera, same relative scale, grayscale, no particles, muted audio and overlapping combat. Confirm distinct shapes, threat readability, release/expiry alignment and reactive field continuity.
- [ ] Reconcile all gameplay dependencies above and test responsiveness on target iPad; obtain design lock and separate implementation authorization.

All images are generated concept references or crops thereof, not production assets, animation timing authorities, collision specifications or proof of technical feasibility. No code, production asset creation or balancing is authorized by this document.
