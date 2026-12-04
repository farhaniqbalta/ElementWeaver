# ElementWeaver — Air animation direction

**Revision:** 1.1 · 2026-12-04 (M6.1b: AH01, AD01)  
**Status:** Owner-approved creative direction; gameplay reconciliation and design lock pending. Not implementation authorized or validated.  
**Source:** [Air moveset, revision 0.2](../movesets/air.md) · [Master moveset, revision 0.2](../movesets/README.md)  
**Companion:** [Air VFX](../vfx/air.md) · [Reference register](../references/air/README.md)

## 1. Discipline identity

Free, agile, effortless, playful, unpredictable and graceful; overwhelming at mastery. **Yield → Circulate → Accelerate** is a movement vocabulary, not a mandatory three-stage wind-up. Air commands motion and force rather than material. Circular body motion need not produce a circular attack. Adapt Baguazhang-inspired circular stepping, opening/hooking steps, palm changes, changing angles and waist-led rotation into original fantasy choreography. See the master's research foundation; this is not an authentic martial arts curriculum or a reproduction of Avatar poses.

### Common movement language

- Relaxed open palms, light staggered stance, knees available for weight transfer, relaxed shoulders; avoid rigid bracing and clenched-fist release.
- Hips initiate turning, torso and shoulders follow, hands communicate the direction of force; avoid arm-only gestures. Use compact pivots rather than compulsory full spins.
- Feet maintain balance and follow permitted player movement. A turning step can be performed in place when translation is not permitted. No uncommanded root motion, teleporting feet or mandatory forward lunge.
- Each move must be recognizable with VFX disabled. A01 is lateral, A02 bilateral expansion, A03 axial forward, A04 opposed vertical palm circles, A05 guidance, A06 large sequential whole-body sweeps.
- No exaggerated exertion or prolonged beam pose. Once force is committed, recover independently of the remaining effect.

### Shared pose families (conceptual, not mandatory clips)

| Pose family | Intent |
|---|---|
| Open Palm | Mobile neutral, standalone entry, evasion or switch exit |
| Coiled Turn | Compact hip/shoulder rotation with open palm changing across torso |
| Expanded Stance | Both arms open outward/upward, light rise; A02 release |
| Directional Release | One leading palm directed by torso; other arm balances or prepares next movement |

These are compatible entry/exit poses, not an obligatory transition graph. Mirroring and variations are technical candidates to validate; neither a particular rig nor 2D/3D production format is approved.

## 2. Approved individual choreography

<a id="a01"></a>
### A01 — Wind Sweep

[Moveset A01](../movesets/air.md#a01) · [VFX A01](../vfx/air.md#a01) · Prototype `air_strike_1`  
**Approved:** A+B, Turning Palm + Circle Step. Preserve reviewed gust body.  
**Intent:** Fast directional displacement through sweeping rotation.

| Phase | Body and gesture | VFX relationship |
|---|---|---|
| Ready | Open staggered stance; leading palm relaxed | No active attack |
| Yield | Draw leading palm inward; shift weight toward supporting leg | Local air begins gathering |
| Circulate | Compact waist-led pivot; opposite palm travels across torso; light circular step when permitted | Broad current follows palm/torso arc |
| Release | Sweep open palm laterally outward, with hips and shoulders carrying the motion | Gust compresses and propagates on authoritative release |
| Follow-through | Continue the turn softly; other hand remains available near torso | Released gust travels and disperses independently |
| Exit | Mobile open stance or continue gathering into A02 | No additional contact from recovery gesture |

Standalone: compact pivot from neutral; repeated A01 may alternate or reverse sweeps if timing and facing permit. Use B's expressive stepping without requiring a full spin. Distinguish from A03 by a lateral hand path rather than a forward axial extension.

Reference: [character alternatives](../references/air/a01-poses.png), [integrated study](../references/air/a01-integrated.png). The pose comparison is conceptual; printed times and hit diagrams in the integrated board are not authoritative.

<a id="a02"></a>
### A02 — Air Dome

[Moveset A02](../movesets/air.md#a02) · [VFX A02](../vfx/air.md#a02) · Prototype `air_strike_2`  
**Approved:** A+B, Open Heaven + Turning Bloom; elemental behavior A, rapidly expanding dome.  
**Intent:** Release radial pressure rather than perform another directional strike.

| Phase | Body and gesture | VFX relationship |
|---|---|---|
| Entry | Continue A01's rotational follow-through or use compact standalone gathering | Air begins close to caster |
| Gather | Both palms curve toward waist/torso, weight settles lightly | Compact circulating volume |
| Circulate | Turn hips and shoulders with compact pivot; hands follow torso | Irregular internal circulation builds |
| Expand | Rise slightly; open both palms outward and upward | Coherent hemisphere rapidly expands on committed radial release |
| Follow-through | Relax shoulders; lower one arm across torso if chaining A03 | Dome breaks up and disperses |
| Exit | Reorient into A03, evade, or return to movement | No maintained shield pose |

Reject forward double-palm thrust (directional appearance) and extended compression/channeling as default. Standalone A02 must not depend on A01. The approved creative radial behavior requires separate gameplay reconciliation; do not imply invulnerability or shielding.

Reference: [character alternatives](../references/air/a02-poses.png), [integrated study](../references/air/a02-integrated.png). Read as an expanding pressure release, not a persistent barrier.

<a id="a03"></a>
### A03 — Spiral Gale

[Moveset A03](../movesets/air.md#a03) · [VFX A03](../vfx/air.md#a03) · Prototype `air_strike_3`  
**Approved:** A+B, Spiralling Palm + Turning Dragon Step (name describes the step only; no animal imagery); VFX C, Oscillating Gale.  
**Intent:** Concentrate rotational momentum into a horizontal wind column.

| Phase | Body and gesture | VFX relationship |
|---|---|---|
| Entry | From A02 open stance, lower one arm and bring the other across torso; standalone begins with short coil | Local airflow starts rotating |
| Coil | Wind shoulders and waist, transfer weight through compact turning step | Establish horizontal rotation axis |
| Redirect | Unwind toward intended aim; leading palm circles forward | Wind transitions toward directional propagation |
| Release | Extend one open palm forward, other arm balancing | Full-bodied horizontal gale propagates on release |
| Follow-through | Finish the turn without holding a firing pose | Wind advances independently, axis oscillates |
| Exit | Relax leading arm; return to mobile stance or next permitted technique | Residual air disperses |

Avoid a prolonged two-palm channel (rejected Twin Palm Vortex as default), repeated complete spins and a forced lunge. The axial single-palm extension differs from A01's lateral sweep. Final pose/geometry must not promise full-column contact until that choice is approved.

Reference: [integrated study](../references/air/a03-integrated.png). No dedicated A03 body-only alternatives were successfully generated; the integrated board contains a useful pose strip. Ignore its tapered wind origin and incorrect timing annotations.

<a id="a04"></a>
### A04 — Wandering Cyclone

[Moveset A04](../movesets/air.md#a04) · [VFX A04](../vfx/air.md#a04) · Prototype `air_crosswind`  
**Approved/inferred from acceptance of recommendation:** A+B, Rolling Palms + Dancing Vortex; organic vortex B with stronger C-type turbulence near base.  
**Intent:** Give a local vertical vortex independent motion.

| Phase | Body and gesture | VFX relationship |
|---|---|---|
| Yield | Light weight shift; one palm lowers, other curves inward | Local circulation begins |
| Gather | Opposed palms circle around imaginary vertical axis; compact circular step | Rotating body develops |
| Form | Upper palm rises, lower palm maintains rotation; waist guides movement | Compact vertical cyclone forms |
| Release | Gentle outward guiding gesture, not a powerful thrust | Vortex detaches into authoritative travelling state |
| Exit | Relax and resume combat | Vortex persists independently and eventually disperses |

Do not make this a heavy lifting gesture like Earth, or a grand two-arm ultimate. No persistent caster tether. Exact path and movement rules remain open.

Reference: [character alternatives](../references/air/a04-poses.png), [isolated A04 portion of combined board](../references/air/a04-integrated.png).

<a id="a05"></a>
### A05 — Carry

[Moveset A05](../movesets/air.md#a05) · [VFX A05](../vfx/air.md#a05) · Prototype `air_carry`  
**Approved:** A+B, Guiding Palm + Turning Current; VFX B+C, wrapping and visible trajectory redirection. A brief initial airflow connection is supporting feedback, not a persistent tether.  
**Intent:** Guide eligible existing mobile phenomena without creating a separate attack.

| Phase | Body and gesture | VFX relationship |
|---|---|---|
| Focus | Orient toward eligible phenomenon with open palm | Brief localized selection feedback |
| Connect | Extend guiding palm, draw a small inward curve | Short-lived airflow reaches and wraps selected phenomenon |
| Yield | Follow existing movement with relaxed shoulders | Current aligns with actual motion |
| Redirect | Light waist pivot and lateral palm sweep toward desired destination | Wrapped phenomenon changes velocity/direction according to committed result |
| Release | Open palm toward destination, relax arm | Connection disperses; target remains recognizable |
| Exit | Resume combat or switch element | Target retains authoritative movement and attribution |

No explosive thrust or maintained channel. Do not animate a grab of an ineligible target; preserve existing standalone fallback, whose visual and pose details remain unresolved pending confirmation of its actual behavior. Dedicated A05 alternative pose sheet was not produced; [integrated reference](../references/air/a05-integrated.png) illustrates guidance only, not target eligibility. Fireball depiction is illustrative. A mobile steam field is a preferred future example, conditional on eligibility.

<a id="a06"></a>
### A06 — Tempest

[Moveset A06](../movesets/air.md#a06) · [VFX A06](../vfx/air.md#a06) · Prototype `ult_air`  
**Approved:** B+C, Celestial Revolution + Storm Conductor; VFX B+C, layered living atmosphere with violent currents. Atmospheric Dominion, not a large vertical funnel.  
**Intent:** Establish persistent target-area atmospheric circulation while remaining free to fight.

| Phase | Body and gesture | VFX relationship |
|---|---|---|
| Yield | Lower posture lightly, gather palms, relax shoulders | Air begins moving toward target region |
| Circulate | Broader circular step; alternating high/low open-palm sweeps | Large currents establish rotation |
| Accelerate | Unwind torso through successive commanding palm changes | Main storm bands accelerate |
| Command | Final expansive gesture toward target area, distinct from A02's simultaneous bilateral opening | Commit stationary storm source according to core |
| Release | Return to relaxed mobile combat posture | Storm continues forming/persisting independently |
| Exit | Move, cast, dodge or switch as permitted | Mature storm persists and eventually disperses without additional gestures |

The relaxed finish is a supporting recommendation, not an adoption of D as a separate casting sequence. Avoid a long stationary channel, compulsory full revolution, or the caster remaining at the eye. More elaborate than a basic strike but no fixed wind-up time is approved. [Integrated reference](../references/air/a06-integrated.png) blends gestures rather than comparing all four alternatives; ignore timings and any implication of maintained caster control.

<a id="ah01"></a>

### AH01 — Heaven's Breath (Open Heaven + Endless Circulation, AC)

Owner-approved creative direction, M6.1b ([moveset](../movesets/air.md#ah01)). Baguazhang circular movement, open palms, waist-led rotation.

1. **Yield:** relaxed open stance, light weight shift, arms prepare for circular gathering.
2. **Gather:** broad rounded arm movements; hips, waist and shoulders establish circulation.
3. **Release:** both palms open forward and outward as the torrent expands on authoritative commit.
4. **Sustain:** continuous rounded palm changes, subtle waist rotation and controlled stepping at the authoritative reduced speed; loops while held.
5. **Redirect:** upper-body rotation and open-palm guidance follow the authoritative steering.
6. **Recover:** wind generation stops on channel end; return to mobile stance.

Effortless guidance of an enormous current, not struggle. **Avoid:** rigid beam-firing poses, repeated punching or thrusting, excessive exertion, mandatory full spins, forced character movement, compulsory idle.

<a id="ad01"></a>

### AD01 — Whirling Sphere (seated sphere ride)

Owner-approved creative direction, M6.1b ([moveset](../movesets/air.md#ad01)). No added input latency: gather overlaps the authoritative start.

1. **Gather:** compact circular palm movement; rotating air forms beneath the character.
2. **Mount:** quickly into a compact seated or crouched posture atop the sphere.
3. **Ride:** hold the compact seated or crouched riding posture while travelling; loops while the dodge is held.
4. **Steer:** natural leaning and small balancing adjustments follow the authoritative direction changes.
5. **Dismount:** sphere dissipates; return directly to a mobile combat stance, or into another permitted action.

Keep the compact seated riding silhouette: not a standing surfing posture, not an acrobatic riding sequence. Reference: a rider seated or crouched on a compact, continuously spinning ball of air, travelling fast just above the ground and steered by leaning. Original choreography; no named technique or character. The pose must not suggest invulnerability after the initial window.

## 3. Integrated combo — approved

**A01 → A02 → A03: Sweep → Expand → Concentrate.** This is presentation continuity, not a mandatory cast order or a physical transfer of a persistent game resource.

1. Yield into A01 through a compact weight shift and palm draw.
2. Sweep laterally with waist rotation; commit A01 at authoritative release.
3. Follow the turn with opposite arm, no idle reset; released gust disperses independently.
4. Gather both palms inward through compact pivot (A02 preparation).
5. Rise and open both palms outward/upward (A02 release).
6. Lower one arm and curve the other across torso to redirect toward new aim.
7. Coil shoulders and transfer weight into A03's compact turning step.
8. Unwind into axial open-palm release; gale propagates independently.
9. Recover into mobile posture, subsequent action or evasion.

Key transition A01→A02: reuse lateral follow-through as gathering entry. A02→A03: fold open pose into compact directional coil; do not rewind to idle. If input stops, exit safely to neutral. If next action is a standalone cast, enter from compatible current pose instead of requiring prior technique. The [combo review board](../references/air/air-combo-review.png) is a concept overview, not a validated continuous animation.

## 4. Responsive casting and interruption — approved

**Animation continuity without animation dependency.**

| Situation | Presentation requirement |
|---|---|
| Repeated strike | Compatible mirrored or reverse palm transitions; no extra mandatory animation |
| Standalone cast | Compact self-contained preparation from mobile pose |
| New aim direction | Small shoulder/palm changes, larger hip pivots or reverse steps as needed; no compulsory full turn |
| Movement input | Adapt footwork only to authoritative movement permissions |
| Interrupted before commit | Follow core outcome; no committed attack from cosmetic release |
| Interrupted after commit | Follow core outcome; already committed effects remain independent where rules allow |
| Whiff | Complete/recover through compatible pose; no fake contact feedback |
| Dodge | Transition into [AD01 Whirling Sphere](#ad01) only when authorized by gameplay |
| Element switch | Compatible weight shift into new discipline; preserve committed effects and attribution |

Do not impose animation-controlled aim sampling, input buffering, lockout, displacement, hit timing or cancellation. Specific transition/cancel windows, aim rules, movement and event ordering are unresolved gameplay contracts. Angle bands shown in earlier diagrams were illustrative only.

### Historical — Rotational Evade (superseded by AD01, M6.1b)

Light curving sidestep with shoulders turning away from danger and relaxed open palms following movement; brief restrained wind trail. Approved as presentation only in M6.1; no longer the Air dodge.

## 5. Event relationships and technical handoff

The following are conceptual presentation synchronization points, not new API or animation event names: action accepted/anticipation, authoritative release or commit, confirmed contact (if any), independent field creation, recovery or interruption, field update and expiry. The gameplay/engine lead must map them to actual available core state/events. Visual anticipation can begin on permitted start; damaging-looking manifestation must agree with commit/contact. Do not drive gameplay from clip notifies. Preserve already committed fields independently of animation or element switch.

Godot 4 presentation should remain replaceable; Rust gameplay remains independent of assets and renderer. Candidate approaches: reusable pose families, compatible entry/exit poses, blend/turn variants and event-synchronized VFX attachment. Clip lengths, rig, animation system, asset pipeline and movement warping are not selected. If blending conflicts with authoritative action timing, reconcile rather than silently changing gameplay.

## 6. Validation and lock gate

- [x] Owner approved A01–A06 creative directions and integrated combo, interruption philosophy, Rotational Evade and distinctiveness (2026-12-02).
- [x] Owner approved AH01 and AD01 creative directions (2026-12-04, M6.1b); AD01 supersedes Rotational Evade.
- [ ] Review body-only moving clips, including A03 and A05 missing dedicated alternatives, and A06 separate choreography variants if needed.
- [ ] Test integrated and standalone casts, repeats, whiffs, direction reversals, interrupted casts, recovery, dodge and pairwise element swaps; inspect foot sliding and uncommanded root motion.
- [ ] Reconcile contact, movement, timing and field behavior with actual Rust core; see [VFX gameplay dependencies](../vfx/air.md#gameplay-dependencies).
- [ ] Validate readability and responsiveness at wide 3/4 camera with overlapping effects and enemies, including reference M1 iPad Pro.
- [ ] Obtain design lock and separate implementation authorization before production.

No code, production assets or gameplay balancing has been changed by this document.
