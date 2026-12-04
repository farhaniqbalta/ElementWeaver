# ElementWeaver — Earth animation direction

**Revision:** 0.4 · 2026-12-04 (M6.1b: EH01, ED01)  
**Status:** Owner-selected creative direction; in review for design lock. No production implementation authorized.  
**Source:** [Earth moveset v0.3](../movesets/earth.md). **Companion:** [Earth VFX](../vfx/earth.md).

## Shared movement contract

Original Hung Gar-inspired choreography, not named authentic forms. Feet establish force, knees compress, hips drive, shoulders and arms follow. Keep planted foot contact stable; use mirror variants only if aim and readability remain clear. Character effort increases with manipulated mass, not animation sluggishness. The character model, rig, renderer and exact camera parameters are undecided. No required root motion or gameplay displacement.

Phase descriptions below are animator blocking instructions, not clip durations or new engine event names. Core owns cast commitment, movement, hit and field events; align animation markers to existing or separately approved event contracts. No animation callback may create gameplay. Preparation can be interrupted according to actual core rules; committed effects survive recovery or element switching as authorized. Avoid visual hits before actual hit events.

<a id="e01"></a>

## E01 — Stone Fist

[Move specification](../movesets/earth.md#e01) · [VFX](../vfx/earth.md#e01)

**Movement:** Compact planted stance; slight knee compression, leading-hand upward hook, opposite-hand palm thrust driven by modest forward hip transfer. Retract into guard. No mandatory stomp.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Lead hand low, rear palm chambered; slight knee/hip compression, stable feet. | Local fracture begins. |
| Raise | Lead forearm hooks upward while knees extend slightly; keep rear hand chambered. | Small rock breaks free and lifts. |
| Drive | Rear hip rotates forward, rear palm extends, raising hand retracts; weight shifts to lead leg. | Rock accelerates at thrust commit. |
| Recover | Retract palm to guard without returning to full idle. | Projectile proceeds independently; impact/whiff follows core. |

**Transition:** Forward-loaded finish feeds E02 lateral compression; standalone/repeated cast may mirror hands if readability preserved.

<a id="e02"></a>

## E02 — Mountain Sweep

[Move specification](../movesets/earth.md#e02) · [VFX](../vfx/earth.md#e02)

**Movement:** Retract previous palm, widen stance, sink into origin-side hip. Hook one forearm up, then engage the other arm and hips in a whole-body lateral sweep. Transfer weight to opposite leg and stop firmly. No second stomp.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Load | Retract E01 palm if chaining; widen stance and sink onto origin-side leg, opposite leg ready. | Ground fractures on origin side. |
| Hook | Origin-side forearm scoops up, knees extend just enough; other arm joins the sweep. | Slab detaches and partially rises. |
| Sweep | Transfer hips laterally toward receiving leg, rotate torso with hips; both arms sweep across front, opposite arm leading. No spin. | Same slab translates sideways; lift and sweep overlap. |
| Settle | Stop gesture decisively, retract into guard with weight on receiving leg. | Slab decelerates and settles or fragments at resolved endpoint. |

**Transition:** Finish on receiving leg, chamber arms and free opposite foot for E03 stomp; own grounding if standalone.

<a id="e03"></a>

## E03 — Tectonic Overturn

[Move specification](../movesets/earth.md#e03) · [VFX](../vfx/earth.md#e03)

**Movement:** Chamber fists, briefly lift free/leading foot, stomp with hips dropping, rotate rear hip into strong straight punch. Retract fist and regain grounded guard.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Chamber | Bring fists to waist, shift weight onto supporting leg and briefly lift free foot. | No committed eruption yet. |
| Stomp | Plant free foot firmly, drop hips and bend knees. | Local fracture/compression. |
| Punch | Drive rear hip into a straight closed-fist punch; other arm retracts. | First bedrock section tilts; propagation starts. |
| Recover | Retract fist and restore mobile guard; no repeated punching for every uplift. | Remaining sections resolve independently. |

**Transition:** Weight transfer from E02 supplies stomp preparation. Character can recover while committed sequence resolves per core.

<a id="e04"></a>

## E04 — Stone Bastion

[Move specification](../movesets/earth.md#e04) · [VFX](../vfx/earth.md#e04)

**Movement:** Wide horse stance, sink knees and lower both palms; symmetrical upward scoop driven by legs, stop abruptly near chest/shoulder height, lower arms to recover. No mandatory stomp.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Wide balanced horse stance; sink knees, both hands low. | Wall footprint fractures. |
| Scoop | Both palms face upward and scoop together, legs extend. | Connected wall sections begin rising. |
| Lock | Stop palms sharply near chest/shoulder height, retain stable stance. | Wall reaches full authoritative formation. |
| Recover | Lower arms and resume guard; no maintained pose. | Wall persists, expires or is removed according to core. |

**Transition:** No sustained casting pose; wall remains independently. Resume movement/attack as authorized.

<a id="e05"></a>

## E05 — Fault

[Move specification](../movesets/earth.md#e05) · [VFX](../vfx/earth.md#e05)

**Movement:** Plant wide stance, compress knees and bring forearms together in front of chest; forcefully separate hands, slight hip/shoulder counter-rotation to express shear, then compact guard.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Plant wide stance, aim torso along intended rupture. | Rupture origin established. |
| Compress | Sink hips, bring forearms together near chest. | Ground begins fracturing. |
| Divide | Separate both arms forcefully outward. | Main fracture propagates along aim. |
| Shear | Engage hips and shoulders in restrained opposing rotation, no full spin. | Visible low offset and secondary fractures. |
| Recover | Retract arms to guard. | Active fault persists independently. |

**Transition:** Recover after release; interactive fault persists independently and follows authoritative lifetime.

<a id="e06"></a>

## E06 — Cataclysm

[Move specification](../movesets/earth.md#e06) · [VFX](../vfx/earth.md#e06)

**Movement:** Anchor both feet, raise both fists overhead, drop hips and hammer both arms downward (ground contact optional; not required), rise and spread arms outward to command propagation; recover.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Plant both feet in wide stable stance; no mandatory extra stomp. | Prepare; do not add damage. |
| Wind up | Raise both fists above head, slight upward extension with knees still ready. | Anticipatory ground tension only if compatible. |
| Hammer | Drive fists down as knees compress deeply and torso lowers; no required kneel/contact. | Transmit force into terrain; visual onset synchronized to authoritative cast. |
| Command | Immediately rise and spread both arms outward, sweeping broadly. | Express continuation of original eruption sequence; no new gameplay event or radial footprint implied. |
| Recover | Retract hands, restore mobile guard; no ritual/channel hold. | Original eruptions and aftermath resolve independently. |

**Transition:** Recover independently of the remaining eruptions as current gameplay permits; avoid mandatory channeling.

<a id="eh01"></a>

## EH01 — Monument Drive

[Move specification](../movesets/earth.md#eh01) · [VFX](../vfx/earth.md#eh01) · Owner-approved creative concept (M6.1b)

**Movement:** Raise and Drive (Double Palm Drive is the initial candidate). Exact stance transitions, arm sequencing and footwork are open to motion validation. One cast: the character disengages and the monument travels on its own.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Wide rooted stance, knees compressed, both arms chambered. | Ground tension at the raise point; no damage. |
| Raise | Powerful two-arm lift; legs extend, hips and torso coordinate. | Monument rises from fractured ground on the authoritative spawn. |
| Drive | Weight transfers forward into a decisive double-palm thrust. | Monument surges forward on the authoritative launch. |
| Release | Forward gesture completes; hands leave the stone. | Monument continues independently with momentum. |
| Recover | Directly back to grounded combat posture. | Travel, settling and endpoint wall follow the core. |

**Avoid:** sustained pushing animation, unnecessary spins, mandatory forward character displacement, prolonged casting poses.

<a id="ed01"></a>

## ED01 — Seismic Leap

[Move specification](../movesets/earth.md#ed01) · [VFX](../vfx/earth.md#ed01) · Owner-approved creative direction (M6.1b)

**Movement:** Ground Breaker. No added input latency: the anchor overlaps the authoritative start. Height is visual; gameplay stays on the ground plane.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Briefly plant the supporting foot, compress knees. | Ground cracks under the foot. |
| Launch | Sharp upward palm gesture. | Angled pillar emerges beneath the supporting foot and propels; cosmetic, no hit. |
| Leap | Carried upward and toward the dodge direction along the authoritative displacement, over enemies and walls where the core lets it cross (OD-14). | Pillar crumbles shortly after launch. |
| Prepare impact | Compact airborne posture, knees bent, one fist chambered. | None. |
| Land | Low three-point landing; chambered fist strikes the ground on the authoritative landing hit. | Compact radial shockwave matching the authoritative radius. |
| Recover | Retract fist, extend through the legs into grounded combat posture. | Fractures settle; no persistent field. |

**Avoid:** unnecessary flips, prolonged flight, exaggerated recovery. Express the transfer of accumulated momentum into the ground.

## Combo and interruption review

E01 → E02: retract thrust directly into origin-side hip load; do not reset feet arbitrarily. E02 → E03: load receiving leg and release other foot into stomp; chamber fists during sweep recovery. E03 → E01: retract fist and reduce stance depth into compact guard. For standalone E02/E03, establish own base instead of relying on previous animation. Mirror orientation only when it preserves foot support and aimed geometry. Exact lead side and mirrored clip rules remain animator exploration, not locked.

Dodge is [ED01 Seismic Leap](#ed01); the earlier grounded-sidestep candidate is historical (M6.1b). Its presentation follows the authoritative displacement, invulnerability and landing hit. Element switching: blend through compatible weight shifts; no teleporting feet; committed effects retain ownership. On whiff, finish the intended gesture and recover normally, with effect endpoint tied to core. Cancellation windows must be reconciled with core, not invented by animator.

## Review checklist

- Body-only silhouettes distinct at wide camera; E01 modest, E02 lateral, E03 emphatic stomp, E04 symmetrical raise/stop, E05 outward shear, E06 downward hammer then outward rise.
- No idle resets between chained actions, sliding planted feet, uncontrolled spins or movement not driven by core.
- Capture body-only, element-only, combined and enemy-overlap footage; test all standalone/chain/dodge/cancel/swap cases.
- Reference stills in [VFX register](../vfx/earth.md#reference-register) are not motion validation; E01 study has insufficient weight transfer and incorrect scale; E04 still is shape reference only.
- Exact timing, clips, rig, blending, motion mirroring, event names and frame counts remain open. No animation production authorized.
