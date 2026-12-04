# Fire moveset

**Revision:** 1.1 · 2026-12-04 (M6.1b: FH01, FD01)  
**Status:** Owner-approved creative direction; gameplay reconciliation and production validation pending.  
**Related:** [Animation](../animation/fire.md) · [VFX](../vfx/fire.md) · [Review](../references/fire/REVIEW.md)

## Discipline identity

Northern Shaolin-inspired original fantasy choreography: passionate, assertive, relentless, controlled. Generate → expand → overwhelm. Force comes from rapid weight transfer, hip/torso coordination, extended fists and palms, selected kicks, visible tension and decisive release. Recover into chamber or stable mobile guard, never a compulsory idle. Fire is actively shaped; avoid shooter-like ammunition, repeated thin crescents, generic spellcasting and purely decorative circles. Artistic direction: Sunforge Tempest + Living Inferno. Full-bodied gold-orange fire with irregular turbulent structure and bright cores; smoke and embers subordinate to the main flame body.

## Catalog and authority

| ID | Approved creative move | Slot | Baseline prototype | Change from v0.2 |
|---|---|---|---|---|
| F01 | Flame Fist | Strike 1 | `fire_strike_1` | Replace palm with straight punch |
| F02 | Flame Sweep | Strike 2 | `fire_strike_2` | Refine to compact directional roundhouse |
| F03 | Twin Inferno | Strike 3 | `fire_strike_3` | Replace Infernal Torrent; Rising Inferno rejected |
| F04 | Flame Rampart | Control | `fire_patch` | Replace Scorched Path |
| F05 | Vent | Manipulate | `fire_vent` | Preserve intent; refine presentation |
| F06 | Solar Inferno | Ultimate | `ult_fire` | Evolve Infernal Tide |
| FH01 | Dragon's Breath | Heavy (hold Strike) | `fire_strike_heavy` | New (M6.1b); replaces the prototype arc heavy's presentation |
| FD01 | Flame Jet | Dodge | `dodge` (shared) | New (M6.1b); supersedes Flame Step |

Prototype IDs and behavior are from the supplied v0.2 document, not a current code audit. Do not rename Rust IDs on the basis of this document. The final integrated combo is owner-approved; earlier palm/wheel and arm-sweep candidates are historical only. F03–F06 retain their approved intent. See [Review](../references/fire/REVIEW.md).

<a id="f01"></a>
## F01 — Flame Fist

**Approved:** Lead straight fist as primary combo animation; driving rear fist as compatible standalone variation. One activation, one strike intent. Retain expanding flame with rolling combustion (AB). Supersedes Blazing Palm.
**Choreography:** Compact staggered guard, lead fist extends sharply with weight transfer onto lead support. Opposite hand stays ready; rear leg remains available for F02. Rear-fist variant requires compatible support reloading if followed by F02. No obligatory extra punch.
**Manifestation:** A single substantial flame body grows from the fist at extension, widens and rolls forward independently as arm retracts; breaks into tongues and fades. Not a detached fireball, sustained beam or shotgun. No new persistent field.
**Distinctiveness:** Focused forward reach; immediate snap and single plume, not twin convergence or lateral sweep.
**Gameplay:** Preserve frontal reach as comparison baseline. Reconcile sector, commit and visual tail. No forced displacement or new hits.

[Animation](../animation/fire.md#f01) · [VFX](../vfx/fire.md#f01)

<a id="f02"></a>
## F02 — Flame Sweep

**Approved:** Compact roundhouse (A) with broad expressive flame coverage (B in integrated exploration); retains prior BC rolling/outward flame behavior. Supersedes Blazing Wheel's more extensive rotation.
**Choreography:** F01 arm retracts; planted lead foot pivots as rear knee chambers, hip rotates and free leg extends in a compact horizontal kick. Arms guide and counterbalance; rechamber and plant kicking foot. No full spin or separate arm strike. Landing and hand opening directly prepare F03.
**Manifestation:** Thick rolling flame body follows leg and expands across broad forward/lateral sector. No full ring, narrow energy crescent or extra persistent zone.
**Distinctiveness:** One curved directional sweep rather than cyclone or twin convergence. Elemental coverage can expand beyond leg travel only within authoritative gameplay bounds.
**Gameplay:** Reconcile swept sector, timing and outward expansion. No 360-degree hit, added hit count or forced movement.

[Animation](../animation/fire.md#f02) · [VFX](../vfx/fire.md#f02)

<a id="f03"></a>
## F03 — Twin Inferno

**Approved:** Candidate A, two substantial hand-generated flame bodies sweep inward and forward, converging into one destructive mass. Replaces Infernal Torrent and rejected Rising Inferno.  
**Approved choreography direction:** Receive F02 landing with bent knees and arms already spread for balance. Use short staggered readiness only if necessary; drive both arms diagonally inward and forward, then return to mobile guard. No upward eruption, double windup or obligatory mirroring.  
**Manifestation (approved, unchanged):** Two substantial turbulent flame bodies converge into one destructive mass. The two branches must be recognizable before merger. No new restriction on the merged mass, reach or duration is imposed.  
**Gameplay:** Existing v0.2 moving `fire_wave` circle + `heat_patch` may not represent two lobes or their convergence. Compare one authoritative hit envelope with explicit swept union only if needed; two visual lobes do not authorize two hits. Retain actual residual heat where supported. No new area, duration, hit count or channel is approved.  
**Validation:** Combo entry/exit direction approved; exact blocking and gameplay geometry remain untested.

[Animation](../animation/fire.md#f03) · [VFX](../vfx/fire.md#f03)

<a id="f04"></a>
## F04 — Flame Rampart

**Approved:** Formation C, stationary open curved fire curtain; B+C opening the gates and raising flames.  
**Choreography:** Establish fire toward selected location, separate hands laterally and lift slightly; compact recovery.  
**Manifestation:** Sequential lateral ignition into a persistent curtain with continuously regenerating flame tongues; no enclosing ring.  
**Distinctiveness:** Stationary open curtain, consistent with approved formation; no new width/depth constraint.  
**Gameplay:** v0.2 control places one patch at aim. Wall geometry, placement, field cap, overlap, expiry and reaction coverage need review. No physical barrier, projectile blocking, forced repulsion or unlimited spread implied. Vent interacts only with eligible actual fields.

[Animation](../animation/fire.md#f04) · [VFX](../vfx/fire.md#f04)

<a id="f05"></a>
## F05 — Vent

**Approved:** A+B compact commanding palm with compression/release; A+C flashover plus outward combustion; adaptive per-source presentation.  
**Choreography:** Focus toward source, small inward chamber and tension, sharp open-palm command. No long gathering motion or projectile.  
**Manifestation:** Existing heat source contracts or intensifies, then releases locally; fire patches bloom, burning enemies flare, wall sections intensify, hot steam uses vapor behavior if supported. No spontaneous flame from steam.  
**Distinctiveness:** Distant source response rather than casting-origin flame; compression/read-before-release.  
**Gameplay:** Preserve eligible selection, standalone fallback, affected radius, consumption and attribution from actual rules; do not assume all illustrated sources are implemented. Document actual fallback before production. No new damage/reaction rules.

[Animation](../animation/fire.md#f05) · [VFX](../vfx/fire.md#f05)

<a id="f06"></a>
## F06 — Solar Inferno

**Approved:** A+B advancing front plus extensive burning region; A+C controlled breathing and sovereign rotational release; extended aftermath.  
**Choreography:** Grounded breath/chamber, broad arm sweep and hip rotation, plant and redirect power forward; recover while inferno advances.  
**Manifestation:** Monumental advancing combustion front with active burning wake and later residual heat.  
**Distinctiveness:** Preserve the approved monumental advancing front and extended burning wake. No new F06 shape revision proposed.  
**Gameplay:** v0.2 `inferno_front` ~2.5 s with ember patches is a comparison baseline, not approved timing. Extended wake requires gameplay review of representation, bounds, lifetime, occupancy, field caps, hit/reaction attribution, meter semantics and on-device cost. Preserve independent propagation; no held channel. No unrestricted spread or added damage approved.

[Animation](../animation/fire.md#f06) · [VFX](../vfx/fire.md#f06)

<a id="fh01"></a>
## FH01 — Dragon's Breath

**Status:** Owner-approved creative direction (M6.1b, [M61-C03](../../design-decisions.md#m61-c03)). Not design-locked; gameplay reconciliation, architecture, numbers, motion and performance validation pending. Source: [handover](../references/heavy-dodge/fire-handover.md). Action: `fire_strike_heavy` (entered by holding Strike).
**Intent:** A massive, continuous flame torrent generated from one palm, sustained while held. **Reference (plain description, OD-16):** a climactic one-on-one duel between two fire users at the peak of their power, with enormous, continuous flame bodies thrown from the hands and short fire-propelled dashes. Use it for the scale of the fire and the feel of fire-powered movement only; the choreography is original. Unlike F03, which releases an independent flame mass, the fire stays connected to the palm and stops when the channel ends.
**Approved gameplay direction:** Hold to sustain; slow movement while channelling; limited steering; rapid expansion to full size; continuous pressure; generation stops at channel end; dodge can interrupt (subject to reconciliation); no indefinite growth or resource depletion.
**Choreography:** Sovereign Palm: see [animation](../animation/fire.md#fh01).
**Manifestation:** Expanding Inferno + Rolling Combustion: see [VFX](../vfx/fire.md#fh01).
**Undecided:** Duration, damage interval, movement speed, steering limit, hit geometry, reaction eligibility, Heavy/Repeat input compatibility. Core needs: held channel, steering, repeated contact damage or a caster-attached field ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#fh01--dragons-breath)).

[Animation](../animation/fire.md#fh01) · [VFX](../vfx/fire.md#fh01)

<a id="fd01"></a>
## FD01 — Flame Jet

**Status:** Owner-approved creative direction (M6.1b). Source: [handover](../references/heavy-dodge/fire-handover.md). Action: `dodge`. **Supersedes Flame Step** and all foot-propelled dodge concepts (now historical).
**Intent:** An extremely quick evasion propelled by two concentrated palm jets, the character moving opposite the combustion. Brief, low airborne movement; immediate explosive acceleration; rapid recovery.
**Aftermath:** Cosmetic only. No damage, persistent heat field or reactions.
**Choreography:** Dual Palm Jet: see [animation](../animation/fire.md#fd01). **VFX:** see [VFX](../vfx/fire.md#fd01).
**Gameplay:** The existing constant-speed lunge already reads as explosive; airborne is visual only, and walls still stop it. Any change to acceleration, displacement, invulnerability or steering needs separate reconciliation ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#fd01--flame-jet)).

[Animation](../animation/fire.md#fd01) · [VFX](../vfx/fire.md#fd01)

## Shared rules

Fire's dodge is FD01 Flame Jet (M6.1b). Flame Step (approved presentation only, M6.1) is **historical**. The revised combo and sequence-level distinctiveness are creatively approved; technical validation remains pending. Both FH01 and FD01 preserve Flame Fist → Flame Sweep → Twin Inferno, avoid compulsory idle, and support standalone casts and compatible transitions; FH01 → FD01 must not show combustion after the authoritative cancel. Preserve movement intent, aim, action commitments, cancellation rules and attribution. Effects already committed can resolve independently when animation changes. No magic resource, additional hits, root movement, collision, status or damage changes are authorized. Compare to Water/Earth/Air at the actual gameplay camera; see [review gates](../references/fire/REVIEW.md).
