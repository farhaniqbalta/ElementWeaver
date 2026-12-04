# ElementWeaver — Air moveset

**Revision:** 0.4 · 2026-12-04 (M6.1b: AH01, AD01)  
**Status:** Owner-approved creative direction; gameplay reconciliation and design lock pending. No production implementation authorized.  
**Parent:** [Moveset design](README.md)  
**VFX:** [air.md](../vfx/air.md)  
**Animation:** [air.md](../animation/air.md)

## Discipline identity

**Research inspiration:** Baguazhang. See the [research foundation](README.md#research-foundation).

**Personality:** Free, nimble, playful, effortless. Yield → circulate → accelerate.

**Body language:** Light open stance, circular footwork, pivots and open palms. Maintain movement intent; turn around resistance rather than bracing against it. Avoid repeated full spins that impair responsiveness.

**Elemental motion:** Translucent fluctuating wind bodies, spiral flow, atmospheric distortion and restrained debris. Avoid ice-like blades, repeated crescents, solid energy cores and stiff drill shapes.

**Selected visual direction:** Hybrid C+B, Living Current + Atmospheric Fury. See companion specifications for detailed phases, reference limitations and technical candidates.

## Owner-approved creative directions

<a id="a01"></a>

### A01 — Wind Sweep

**Slot:** Strike 1 · **Status:** Creative direction approved; design lock pending · **Change:** Keep intent  
**Prototype mapping:** `air_strike_1`  
**References:** [Animation](../animation/air.md#a01) · [VFX](../vfx/air.md#a01)

**Creative review:** A+B Turning Palm + Circle Step; retain reviewed gust body.

- **Intent:** Fast sweeping curved gust with directional displacement.
- **Choreography (anticipation → release → follow-through):** Light pivot with an open-palm sweep, hips and torso guide the arc; keep feet ready to continue the turn.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Readable broad wind sweep with organic edges; avoid making it a solid cutting blade.
- **Gameplay compatibility / open design:** Existing swept sector supports baseline; match moving contact and preserve aim intent.
- **Transition and continuity:** A02 gathers the remaining rotational momentum; standalone exit can step away.

<a id="a02"></a>

### A02 — Air Dome

**Slot:** Strike 2 · **Status:** Creative direction approved; design lock pending · **Change:** Replace  
**Prototype mapping:** `air_strike_2`  
**References:** [Animation](../animation/air.md#a02) · [VFX](../vfx/air.md#a02)

**Creative review:** A+B Open Heaven + Turning Bloom; A rapidly expanding radial dome.

- **Intent:** Rapidly expanding dome of circulating air around the caster; radial pressure release.
- **Choreography (anticipation → release → follow-through):** Continue the pivot into compact two-arm gathering around the torso, open both palms outward while rising lightly.
- **Elemental body (manifestation → peak → dissipation/aftermath):** A coherent translucent dome expands with rotating, irregular air currents; no crescent appendage. It dissipates rapidly.
- **Gameplay compatibility / open design:** Existing expanding 70-degree directional sector conflicts with radial dome. Evaluate expanding radial band/displacement. No shield, invulnerability or projectile blocking without separate approval.
- **Transition and continuity:** A03 redirects the rotational pose forward; avoid idle reset.

<a id="a03"></a>

### A03 — Spiral Gale

**Slot:** Strike 3 · **Status:** Creative direction approved; design lock pending · **Change:** Redesign  
**Prototype mapping:** `air_strike_3`  
**References:** [Animation](../animation/air.md#a03) · [VFX](../vfx/air.md#a03)

**Creative review:** A+B Spiralling Palm + rotational footwork; C Oscillating Gale. No animal imagery.

- **Intent:** Horizontal column of rapidly spiralling wind with directional propagation.
- **Choreography (anticipation → release → follow-through):** Wind torso and shoulders, step through the rotation, extend open palm as stored rotation transfers outward.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Approximately constant-width cylindrical wind body from near hand to tip, horizontal axis, turbulent oscillation and irregular edges. No dragon face, rigid drill or cone.
- **Gameplay compatibility / open design:** Existing gale is a travelling circular projectile; compare leading-region contact with full column contact. Entire visible force body must not mislead; choose explicitly before lock.
- **Transition and continuity:** Momentum disperses naturally while the character continues movement.

<a id="a04"></a>

### A04 — Wandering Cyclone

**Slot:** Control · **Status:** Creative direction approved; design lock pending · **Change:** Replace  
**Prototype mapping:** `air_crosswind`  
**References:** [Animation](../animation/air.md#a04) · [VFX](../vfx/air.md#a04)

**Creative review:** A+B Rolling Palms + Dancing Vortex; organic vortex B with C-type base turbulence. Detailed choice inferred from acceptance of recommendation, as disclosed in source handover.

- **Intent:** A smaller moving cyclone that disrupts enemy positioning and creates spatial opportunities.
- **Choreography (anticipation → release → follow-through):** Circle palms with a small turning step, then guide the rotating air outward.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Distinct compact vertical cyclone travels or wanders along a readable route; stays clearly smaller than Tempest.
- **Gameplay compatibility / open design:** Current crosswind is a stationary directional flow line. New motion, duration, force, path, field interaction and caps require prototype review; no promised autonomous targeting.
- **Transition and continuity:** Existing phenomena should respond only through approved rules. Cyclone can resolve after caster recovers.

<a id="a05"></a>

### A05 — Carry

**Slot:** Manipulate · **Status:** Creative direction approved; design lock pending · **Change:** Keep intent  
**Prototype mapping:** `air_carry`  
**References:** [Animation](../animation/air.md#a05) · [VFX](../vfx/air.md#a05)

**Creative review:** A+B Guiding Palm + Turning Current; B+C Enveloping Current + Flowing Path. Brief connection, no persistent tether.

- **Intent:** Guide and transport eligible mobile phenomena with wind.
- **Choreography (anticipation → release → follow-through):** Open-palmed lateral sweep and light pivot toward intended destination; visible focus on selected field.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Wind curls around the selected phenomenon and guides its motion; show real direction and speed.
- **Gameplay compatibility / open design:** Preserve mobile eligibility, standalone fallback and attribution. Do not imply orbiting all nearby fields or permanent control.
- **Transition and continuity:** Release the field into its authoritative motion, independent of the current element.

<a id="a06"></a>

### A06 — Tempest

**Slot:** Ultimate · **Status:** Creative direction approved; design lock pending · **Change:** Keep intent; reopen if needed  
**Prototype mapping:** `ult_air`  
**References:** [Animation](../animation/air.md#a06) · [VFX](../vfx/air.md#a06)

**Creative review:** B+C Celestial Revolution + Storm Conductor; B+C Atmospheric Maelstrom + Living Atmosphere (Atmospheric Dominion). Broad stationary hurricane-like circulation, not a dominant vertical funnel or safe eye.

- **Intent:** A broad persistent atmospheric circulation gathers enemies and redirects enemy projectiles according to authoritative mechanics.
- **Choreography (anticipation → release → follow-through):** Full-body circular gathering with sweeping palms, then open toward target point and return to mobile stance.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Broad low-lying layered atmospheric spiral with inward paths and visible projectile redirection cues; no dominant vertical funnel, no safe eye and no caster channel.
- **Gameplay compatibility / open design:** Baseline stationary target-area source lasts about 10 s, pulls/swirls bodies and redirects enemy projectiles; mobile fields drift inward, not necessarily orbit. Preserve actual semantics.
- **Transition and continuity:** Player resumes combat while cyclone persists; distinguish from moving smaller A04.

<a id="ah01"></a>

### AH01 — Heaven's Breath

**Slot:** Heavy (hold Strike) · **Status:** Owner-approved creative direction (M6.1b, [M61-C03](../../design-decisions.md#m61-c03)); design lock pending  
**Prototype mapping:** `air_strike_heavy`  
**References:** [Animation](../animation/air.md#ah01) · [VFX](../vfx/air.md#ah01) · [Source](../references/heavy-dodge/air-handover.md)

**Owner selections:** choreography Open Heaven + Endless Circulation (AC); VFX Atmospheric Torrent (A); scope: enemies and eligible mobile phenomena (B); movement: reduced speed with steering (B); damage: minor damage with strong displacement (A).

- **Intent:** An enormous sustained directional torrent that continuously pushes enemies and eligible mobile phenomena away from the caster, mainly for positioning rather than damage.
- **Gameplay direction:** Hold to maintain until release or valid interruption; reduced movement with steering; continuous directional force that respects mass and resistance; eligible mobile phenomena are affected through existing systemic rules. **Not included:** enemy projectile redirection, anchored fields, solid Earth walls, arbitrary projectiles. Continuous force is preferred to repeated knockback.
- **Distinction:** A03 is a released rotating column; A05 Carry captures and launches; AH01 is a held, broad, caster-connected airflow. It must stay distinct from both.
- **Gameplay compatibility / open design:** Needs a held channel, steering, and a caster-attached flow body. It also needs flow that also moves eligible mobile fields ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#ah01--heavens-breath)). Open: force, damage cadence, range, coverage, steering limit, movement speed, channel limit, hit eligibility, Heavy/Repeat compatibility.
- **Transition and continuity:** Wind generation stops when the channel ends; can cancel into AD01 where permitted.

<a id="ad01"></a>

### AD01 — Whirling Sphere

**Slot:** Dodge · **Status:** Owner-approved creative direction (M6.1b); design lock pending  
**Prototype mapping:** `dodge` (shared)  
**References:** [Animation](../animation/air.md#ad01) · [VFX](../vfx/air.md#ad01)

**Owner selections:** manifestation: ridden air sphere (A); choreography: seated sphere ride (A); defence: initial invulnerability with unlimited held mobility (A); enemy interaction: pure mobility (A). **Supersedes Rotational Evade.** Renamed from the handover's working title under OD-16 ([M61-D15](../../design-decisions.md#m61-d15)).

**Reference (plain description, OD-16):** a rider seated or crouched on a compact, continuously spinning ball of air, travelling fast just above the ground and steered by leaning. Original choreography; no named technique or character.

- **Intent:** Ride a continuously rotating sphere of air for as long as the dodge input is held: a sustained mobility technique rather than a single displacement.
- **Gameplay direction:** Starts immediately; one initial invulnerability window, never renewed; accelerated, steerable movement while held; vulnerable after the window; ends on release or valid interruption; **no maximum duration**; no damage, enemy displacement or collision impact. Repeated activation or input transitions must not grant permanent invulnerability.
- **Gameplay compatibility / open design:** Needs a held channel, an Air dodge variant and steering by movement intent. Walls stop the rider (OD-14). Chained invulnerability through element swaps is accepted for now, as there is no shared dodge cooldown (OD-11) ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#ad01--whirling-sphere)). Open: speed, acceleration, deceleration, steering response, cooldown, reactivation, obstacle traversal, interruption.
- **Transition and continuity:** Dismount responsively when another permitted action starts; committed phenomena are unaffected.

## Integrated creative review

Owner-approved Sweep → Expand → Concentrate, continuous rotation without forced idle, independent casting and responsive interruption. Air's dodge is [AD01 Whirling Sphere](#ad01) (M6.1b); the earlier Rotational Evade presentation is **historical**. All six manifestations approved for creative distinctiveness. Written specifications supersede generated visual annotations. See [animation](../animation/air.md) and [VFX](../vfx/air.md) for detailed motion and unresolved gameplay dependencies.

## Discipline review gate

- [x] Individual and integrated creative direction approved; A04 detailed inference disclosed.
- [ ] Review body-only silhouettes, element-only motion and integrated choreography at actual gameplay camera distance.
- [ ] Verify combo continuity, independent casting, whiffs, cancellation, recovery and element swapping.
- [ ] Reconcile contact geometry, movement and timing with the Rust core; document new mechanics, field limits and reaction impacts.
- [ ] Confirm no cosmetic effect falsely promises a gameplay function.
- [ ] Review performance, threat readability and responsiveness on the reference iPad.
- [ ] Record owner approval and revision before production animation/VFX handover.

## Change history

- v0.4 (2026-12-04, M6.1b): Add AH01 Heaven's Breath (heavy) and AD01 Whirling Sphere (dodge) as owner-approved creative directions; Rotational Evade made historical. Owner decisions OD-10 to OD-17 applied (AD01 renamed, plain-language references). A01–A06 unchanged.
- v0.3 consolidation draft: Reconciled supplied v0.2 moveset with Air 1.0 animation/VFX and handover; activated links and recorded approval scope. No new gameplay approval.
- v0.2: Initial six-move candidate set transcribed from the choreography discussion, with provisional movement and gameplay notes. No approval, code modification or animation production.
