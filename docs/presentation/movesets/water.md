# ElementWeaver — Water moveset

**Revision:** 0.6 · 2026-12-04 (M6.1b: WH01, WD01)  
**Status:** Owner-selected move intentions; revised basic-attack blocking pending motion review and design lock. No production implementation authorized.  
**Parent:** [Moveset design](README.md)  
**Animation:** [water.md](../animation/water.md)  
**VFX:** [water.md](../vfx/water.md)

## Discipline identity

Original Tai Chi-inspired fictional choreography; see parent research foundation. Composed, adaptable, graceful and extraordinarily powerful. Gather → redirect → transform. Ebb and Flow (Option A) is the selected combo, loosely inspired by Peng → Lu → Ji/An. Ocean’s Embrace (Option A+C combo) is deferred, not rejected; do not confuse it with individual A+C gesture selections. Sovereign Waters is a working name for the selected Oceanic Majesty + Celestial Azure hybrid. Water is a cohesive deforming mass, not blue energy.

## Owner-selected directions

<a id="w01"></a>

### W01 — Rising Current

**Slot:** Strike 1 · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `water_strike_1`  
**Change:** Replace Flowing Whip; refine outward sweep  
**References:** [Animation](../animation/water.md#w01) · [VFX](../vfx/water.md#w01)

- **Intent:** Economical opening strike: gather and extend a medium-volume coherent water mass across the forward combat space.
- **Choreography:** Canonical left foot forward, right foot rear. Rear-loaded, both palms low left; right palm scoops across the front and sweeps toward right-front as hips transfer weight forward. Left palm follows underneath, closer to torso. Finish with right arm rounded and open, left arm low, front leg loaded (P1). No symmetrical double-palm push.
- **Elemental body:** One thick, elongated low current stretches from left to right across the front, with a rounded heavy leading shoulder and narrower trailing body. Decelerate at right-front; retain apparent mass for W02 or settle cosmetically.
- **Gameplay compatibility / open design:** Compare supplied forward annular sector with moving contact path. Reconcile sweep coverage, timing and range; no extra hit from cosmetic tail or return. No pre-existing water requirement.
- **Transition and continuity:** W01 right-front finish is W02 entry; if no follow-up, relax into mobile guard and settle cosmetic water.

<a id="w02"></a>

### W02 — Ebbing Current

**Slot:** Strike 2 · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `water_strike_2`  
**Change:** Replace Returning Current with low folding return  
**References:** [Animation](../animation/water.md#w02) · [VFX](../vfx/water.md#w02)

- **Intent:** Redirect W01 momentum into a meaningful second sweep and collect remaining apparent water for W03. The attack is the redirection, not the collection.
- **Choreography:** Inherit P1 exactly. Unload left/front leg onto right/rear leg, roll right palm inward and guide it across the front as waist turns left; left palm opens underneath and receives. The moving right forearm and waist drive the return strike; both elbows then lower, hands converge into a compact left-front cradle with knees already softly compressed (P2). No hand swap, full spin or thrust.
- **Elemental body:** Same apparent current bends through a broad low arc across the front right-to-left, strikes during the return, then folds inward into a compact mass near left-front. Open horseshoe, not a closed orbit.
- **Gameplay compatibility / open design:** Compare existing directional sweep with returning contact path. Do not imply 360-degree damage, enemy pull, protection or additional collection hit. Standalone entry gathers equivalent visual mass.
- **Transition and continuity:** P2 is both the final collection and compressed entry to W03. Do not duplicate collection/compression. If interrupted, settle cosmetic water only.

<a id="w03"></a>

### W03 — Breaking Tide

**Slot:** Strike 3 · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `water_strike_3`  
**Change:** Retain breaker; reconcile broad wavefront  
**References:** [Animation](../animation/water.md#w03) · [VFX](../vfx/water.md#w03)

- **Intent:** Compress gathered water and release an extraordinary forward rolling breaker; culmination of Ebb and Flow.
- **Choreography:** Inherit P2, already compressed when chained. Uncoil waist toward aim, shift weight onto left/front leg, rotate both palms forward and extend together into a decisive double-palm push (P3). No second compression wind-up when chained. For repeat, soften elbows, circle both hands down-left and transfer weight rearward directly into W01 scoop; otherwise recover to mobile guard. No overhead lift or prolonged channel.
- **Elemental body:** Compact mass expands forward, rises into a broad thick rolling crest, plunges and collapses into turbulent wake. Only basic strike with a towering breaking crest.
- **Gameplay compatibility / open design:** Supplied tide_wave moving circle plus wake; evaluate broad travelling wavefront, contact timing, range, width and lifetime. Actual fields persist per core; no extra foam hit.
- **Transition and continuity:** W02 collection supplies all chained preparation. After release wave resolves independently; W03 loop recovery leads directly to W01 low scoop (P0), gathering a new apparent mass rather than recalling the wave. No mandatory idle reset or extra gameplay delay.

<a id="w04"></a>

### W04 — Rising Spring

**Slot:** Control · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `water_surge`  
**Change:** Replace directional wakes / River’s Passage with finite local pool; gameplay approval required  
**References:** [Animation](../animation/water.md#w04) · [VFX](../vfx/water.md#w04)

- **Intent:** Draw concealed groundwater to the surface once and establish a finite exposed water source for reactions and Draw. The origin is a magical visual explanation, not terrain-dependent availability.
- **Choreography:** Soften knees, lower both palms toward target ground; symmetrical upward scoop as legs extend slightly; separate hands horizontally low to guide spreading; lower arms and recover. No stomp or terrain fracture.
- **Elemental body:** Moisture beads/seepage at selected ground point → modest bubbling emergence → radial shallow spreading into one finite irregular pool. Extraction ends; ripples settle. No continuous replenishment.
- **Gameplay compatibility / open design:** Existing baseline creates four wakes along aim. Localized pool changes placement/footprint and source behavior; review targeting, field type, lifetime, reaction eligibility, limits and interaction with Draw. No groundwater simulation, map-specific restriction or mandatory resource.
- **Transition and continuity:** Pool remains independently for its authoritative lifetime; character free to move. Draw can act if eligible. No maintained pose.

<a id="w05"></a>

### W05 — Draw

**Slot:** Manipulate · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `water_draw`  
**Change:** Retain eligible-water relocation; refine visual deformation  
**References:** [Animation](../animation/water.md#w05) · [VFX](../vfx/water.md#w05)

- **Intent:** Select existing eligible water, gather and redirect it toward the actual resolved destination; demonstrate control over water already exposed.
- **Choreography:** Turn toward source, extend one open palm; yield backward and draw inward in rounded path. Rotate waist, opposite hand guides continuous curved path to destination; lower both palms to deposit and recover.
- **Elemental body:** Source ripples, stretches into one coherent flowing body, selectively lifts, travels toward destination and settles. Source visually reduces according to actual relocation; destination grows accordingly. No duplication.
- **Gameplay compatibility / open design:** Preserve current wet-field eligibility, fallback and movement semantics; verify core. No new source selection rules, multi-target collection, damage, new creation or physical conservation. Visual source/destination must follow authoritative state, including fallback.
- **Transition and continuity:** Committed movement resolves independently; deposited eligible water follows core lifetime. No sustained stance.

<a id="w06"></a>

### W06 — Torrential Dominion

**Slot:** Ultimate · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `ult_water`  
**Change:** Retain original persistent storm; refine choreography and atmospheric presentation  
**References:** [Animation](../animation/water.md#w06) · [VFX](../vfx/water.md#w06)

- **Intent:** Command a localized weather-scale downpour, creating overwhelming water abundance and persistent reaction products. Cumulonimbus-inspired, no lightning.
- **Choreography:** Wide relaxed stance; soften knees, bring palms low; rise through legs and trace large upward circles, open arms broadly outward, turn palms down and lower arms with controlled knee compression. Recover to mobile guard; no ritual hold or earth-like hammer.
- **Elemental body:** Moisture gathers into irregular monumental blue-grey storm mass; cloud expands over resolved region and releases extremely dense rainfall. Ground splashes and actual pools/floods develop, cloud disperses on source expiry. No waves or lightning.
- **Gameplay compatibility / open design:** Preserve original baseline ~12 s torrent and rain_pool/flood_water emissions; verify current core. No new damage stage, drowning, knockback, storm movement or reaction rules. Actual source and child-field coverage/lifetime authoritative.
- **Transition and continuity:** Character resumes combat independently; manipulating child fields does not automatically stop storm. Expiry of storm does not erase surviving child fields.

<a id="wh01"></a>

### WH01 — Raging Current

**Slot:** Heavy (hold Strike) · **Status:** Owner-approved creative direction (M6.1b, [M61-C03](../../design-decisions.md#m61-c03)); design lock pending  
**Prototype mapping:** `water_strike_heavy`  
**Change:** New; replaces the prototype sweep heavy's presentation  
**References:** [Animation](../animation/water.md#wh01) · [VFX](../vfx/water.md#wh01) · [Source](../references/heavy-dodge/water-handover.md)

- **Intent:** Gather a circulating horizontal water ring around the caster, then continuously launch rapid liquid water bolts from it toward the aim. The ring is a projectile source, not a shield or radial attack.
- **Approved gameplay direction:** Hold to sustain until release or valid interruption; **no mandatory maximum duration**; no depletion or ammunition; stationary casting with directional aim adjustment; continuous directional bolts; the ring persists throughout; impact aftermath is cosmetic splash only (no wet field, no extra soaked status).
- **Choreography:** Cloud Hands with repeated palm pushes (alternating pushes are the initial blocking candidate).
- **Open design:** Firing rate, bolt geometry, damage, speed, range, hit behavior, aim adjustment, Heavy/Repeat compatibility. Core needs: held channel, steering, repeated emission at the current aim, and a bound on live bolts rather than on time ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#wh01--raging-current)).
- **Transition and continuity:** Stops generating bolts on release or cancel; bolts already launched resolve under authoritative rules. Can cancel into WD01 where permitted.

<a id="wd01"></a>

### WD01 — Water Ski

**Slot:** Dodge · **Status:** Owner-approved creative direction (M6.1b); design lock pending  
**Prototype mapping:** `dodge` (shared)  
**Change:** New; supersedes the yielding-slide dodge candidate  
**References:** [Animation](../animation/water.md#wd01) · [VFX](../vfx/water.md#wd01)

- **Intent:** Ride one cohesive shallow body of flowing water across the ground with smooth acceleration and deceleration, depositing a small **real** wet pool at the destination. No ski, surfboard or separate per-foot tracks; no trail along the path.
- **Choreography:** Current Rider.
- **Gameplay compatibility / open design:** Needs an eased dodge movement profile and a pool spawned where the dodge actually ends. Recommended pool: reuse the temporary wet-field primitives (as `spring_pool`), existing reactions, Draw moves it whole, no volume conservation, normal cap and expiry. Open: distance, duration, invulnerability, acceleration profile, pool footprint, lifetime, Carry eligibility, and how pools from repeated dodges accumulate ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#wd01--water-ski)).
- **Transition and continuity:** Recovers into locomotion or the next permitted attack. The pool persists for its gameplay lifetime.

## Decision history and superseded concepts

- W01: A+C compact scoop/rounded sweep; medium water volume; retain selected body. Flowing Whip and detached projectile superseded; B circular sweep not selected.
- W02: A+C rollback/waist rotation, A low returning sweep and inward fold. No elevated swell or full orbit.
- W03: A+C compact compression/double-palm push, retain massive rolling breaker. B additional rising scoop not selected.
- W04: Initial A+C guide/open movement adapted to groundwater extraction after owner rejected unexplained river creation. Revised A Rising Spring and finite pool selected. River’s Passage, continuous replenishing spring, convergence, waterfall and suspended reservoir not selected.
- W05: A+C gather/guide plus circular redirection; A+B flowing relocation with selective elevation. Rolling surge not selected.
- W06: A+B+C gather upward/open outward/guide downward; A+B Sovereign Downpour plus Deluge. Original storm intent retained, no lightning.
- Dodge: the M6.1 yielding-slide candidate is **historical**, superseded by WD01 Water Ski (M6.1b).
- Combo A Ebb and Flow selected. A+C Ocean’s Embrace (elevated W02 swell) deferred. Hybrid material direction independent of combo choice.

## Basic attack continuity contract

Use one canonical W01–W03 master choreography phrase with shared body poses P0 (low left gather), P1 (right-front extension), P2 (compressed left-front cradle), P3 (double-palm forward release), and a continuous P3→P0 repeat recovery. See the [animation blocking contract](../animation/water.md#basic-combo-blocking-contract). The new anatomical hand assignments and pose details are proposed revisions under owner authorization, not validated animation. The selected Ebb and Flow combo, water bodies, slots and gameplay intentions remain unchanged.

## Review gate

- [x] Owner selected creative directions for all six moves and hybrid art direction.
- [ ] Validate W01→W02→W03 continuous body and apparent water motion at actual gameplay camera; standalone, repeated, whiff, dodge, cancel, aim changes, element switching.
- [ ] Correct isolated studies for W01/W02/W04/W06; validate W03/W05 motion beyond stills.
- [ ] Reconcile geometry, authoritative timing, collision and fields with current Rust core. Baselines here are from supplied v0.2, not a fresh repository audit.
- [ ] Separately review W04 pool gameplay replacement and any W01–W03 contact changes.
- [ ] Validate enemy-overlap readability and performance on M1 iPad Pro.
- [ ] Obtain explicit design lock and separate implementation authorization.

## Change history

- v0.6 (2026-12-04, M6.1b): Add WH01 Raging Current (heavy) and WD01 Water Ski (dodge) as owner-approved creative directions; yielding slide made historical. W01–W06 unchanged.
- v0.5: Refine W01–W03 hand roles, shared poses, W02→W03 preparation and repeat recovery. No changes to W04–W06 or selected elemental behaviors; blocking pending motion validation.
- v0.4: Consolidate W01–W06 individual owner reviews into Earth-style moveset, animation and VFX documents. W04 Rising Spring replaces River’s Passage in creative design. No repository, code, gameplay pack or production assets changed.
- v0.3: Ebb and Flow selected for exploration, Ocean’s Embrace deferred; provisional choreography.
- v0.2: Initial candidate set.
