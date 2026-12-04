# ElementWeaver — Earth moveset

**Revision:** 0.4 · 2026-12-04 (M6.1b: EH01, ED01)  
**Status:** Owner-selected creative direction; in review for design lock. No production implementation authorized.  
**Parent:** [Moveset design](README.md)  
**Animation:** [earth.md](../animation/earth.md)  
**VFX:** [earth.md](../vfx/earth.md)

## Discipline identity

Hung Gar-inspired original fictional movement language; see parent research foundation. Patient, rooted, commanding, monumental. Anchor → raise → reshape. Fluidity through stable transitions and intention, not speed or repeated spins. Small forces need small gestures; large masses require larger whole-body commitment. Main rock body, not dust, communicates force. Art direction: Sovereign Geomancy (coherent sculptural bedrock + mythic natural strata + restrained impact fragmentation).

## Owner-selected directions

<a id="e01"></a>

### E01 — Stone Fist

**Slot:** Strike 1 · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `earth_strike_1`  
**Change:** Replace advancing eruption with small solid projectile  
**References:** [Animation](../animation/earth.md#e01) · [VFX](../vfx/earth.md#e01)

- **Intent:** Extract a small coherent natural rock and drive it forward. This is the economical basic Earth strike.
- **Choreography:** Compact planted stance; slight knee compression, leading-hand upward hook, opposite-hand palm thrust driven by modest forward hip transfer. Retract into guard. No mandatory stomp.
- **Elemental body:** Ground fractures locally, small rock lifts briefly and accelerates along aim; impact fragments, restrained dust, extraction scar.
- **Gameplay compatibility / open design:** Source baseline describes advancing moving hit circle. Reconcile projectile geometry, range, contact, lifetime, whiff endpoint and cancellation before any implementation. No new physical obstruction.
- **Transition and continuity:** Forward-loaded finish feeds E02 lateral compression; standalone/repeated cast may mirror hands if readability preserved.

<a id="e02"></a>

### E02 — Mountain Sweep

**Slot:** Strike 2 · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `earth_strike_2`  
**Change:** Replace remote expanding circle with lateral swept slab  
**References:** [Animation](../animation/earth.md#e02) · [VFX](../vfx/earth.md#e02)

- **Intent:** Extract and displace one substantial section of bedrock across the forward combat lane.
- **Choreography:** Retract previous palm, widen stance, sink into origin-side hip. Hook one forearm up, then engage the other arm and hips in a whole-body lateral sweep. Transfer weight to opposite leg and stop firmly. No second stomp.
- **Elemental body:** Ground fractures at origin side; one thick slab partially rises, detaches from substrate and slides close to ground across the lane, then settles/fragments. Long axis approximately along aim; translation across aim. Not a projectile or crescent.
- **Gameplay compatibility / open design:** Source baseline remote expanding circle differs from proposed lateral swept geometry. Evaluate collision footprint, hit frequency, displacement, endpoint, persistence and obstructions. No new persistent blocking slab assumed.
- **Transition and continuity:** Finish on receiving leg, chamber arms and free opposite foot for E03 stomp; own grounding if standalone.

<a id="e03"></a>

### E03 — Tectonic Overturn

**Slot:** Strike 3 · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `earth_strike_3`  
**Change:** Redesign 360-degree band into directional bedrock upheaval  
**References:** [Animation](../animation/earth.md#e03) · [VFX](../vfx/earth.md#e03)

- **Intent:** Drive force along the ground, successively buckling and tilting substantial bedrock sections. Former candidate name Earth’s Wrath.
- **Choreography:** Chamber fists, briefly lift free/leading foot, stomp with hips dropping, rotate rear hip into strong straight punch. Retract fist and regain grounded guard.
- **Elemental body:** Fracture at foot plant; punch initiates first uplift. Broad asymmetric plates tilt upward in succession along aim, growing in scale toward peak, then partially settle. No identical spikes.
- **Gameplay compatibility / open design:** Source baseline 360-degree expanding band; new directional propagation, hit shapes, timing, width, number of sections and hit rules require approval. Do not infer solid collision from visual rock.
- **Transition and continuity:** Weight transfer from E02 supplies stomp preparation. Character can recover while committed sequence resolves per core.

<a id="e04"></a>

### E04 — Stone Bastion

**Slot:** Control · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `earth_shock`  
**Change:** Replace radial displacement with temporary physical Great Stone Wall, subject to feasibility  
**References:** [Animation](../animation/earth.md#e04) · [VFX](../vfx/earth.md#e04)

- **Intent:** Raise a tall, continuous open-ended natural-stone barrier across the approach lane. Owner chose A Great Stone Wall over low ridge B.
- **Choreography:** Wide horse stance, sink knees and lower both palms; symmetrical upward scoop driven by legs, stop abruptly near chest/shoulder height, lower arms to recover. No mandatory stomp.
- **Elemental body:** Tall connected stone masses rise approximately together across aim, remain stationary, then collapse on authoritative expiry/removal. Natural layered geology, substantial base; clear open ends.
- **Gameplay compatibility / open design:** Physical barrier is owner-selected intent, not approved implementation. Baseline radial shock remains until separate gameplay approval. Collision/nav, placement, occupancy, expiry, trapping, occlusion and scale need validation. Destructibility/projectile cover/lifetime/limits not owner-approved.
- **Transition and continuity:** No sustained casting pose; wall remains independently. Resume movement/attack as authorized.

<a id="e05"></a>

### E05 — Fault

**Slot:** Manipulate · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `earth_fault`  
**Change:** Retain existing rupture and fault_line intent  
**References:** [Animation](../animation/earth.md#e05) · [VFX](../vfx/earth.md#e05)

- **Intent:** Split and shear a directional ground strip, leaving an interactive fault.
- **Choreography:** Plant wide stance, compress knees and bring forearms together in front of chest; forcefully separate hands, slight hip/shoulder counter-rotation to express shear, then compact guard.
- **Elemental body:** One continuous directional low fracture, with subtly offset sides and restrained branch cracks; secondary fragments settle; active fault remains distinguishable from decorative scars. No deep chasm or tall eruptions.
- **Gameplay compatibility / open design:** Preserve fault_line behavior and existing reaction rules; verify geometry/lifetime and displacement events in core. No new collision or terrain topology change.
- **Transition and continuity:** Recover after release; interactive fault persists independently and follows authoritative lifetime.

<a id="e06"></a>

### E06 — Cataclysm

**Slot:** Ultimate · **Status:** Creative direction selected; design lock pending  
**Prototype mapping:** `ult_earth`  
**Change:** Keep original sequential eruption behavior; revise choreography only  
**References:** [Animation](../animation/earth.md#e06) · [VFX](../vfx/earth.md#e06)

- **Intent:** Command the original battlefield-scale sequence of monumental earth eruptions, fault lines and crater markers.
- **Choreography:** Anchor both feet, raise both fists overhead, drop hips and hammer both arms downward (ground contact optional; not required), rise and spread arms outward to command propagation; recover.
- **Elemental body:** Initial force enters terrain, then original successive massive bursts unfold according to existing authoritative sequence; rock, fractures, debris and settling aftermath. Do not replace with new collapse phase, radial domain or persistent mountain field.
- **Gameplay compatibility / open design:** Source baseline approximately 3 s of sequential bursts, fault lines and crater markers; verify current core before implementation. No new hits, footprint, duration, targeting, field types or reactions. Outward gesture is visual, not a radial geometry mandate.
- **Transition and continuity:** Recover independently of the remaining eruptions as current gameplay permits; avoid mandatory channeling.

<a id="eh01"></a>

### EH01 — Monument Drive

**Slot:** Heavy (hold Strike) · **Status:** Owner-approved creative concept (M6.1b, [M61-C03](../../design-decisions.md#m61-c03)); design lock pending  
**Prototype mapping:** `earth_strike_heavy`  
**Change:** New; replaces the prototype remote-circle heavy's presentation  
**References:** [Animation](../animation/earth.md#eh01) · [VFX](../vfx/earth.md#eh01) · [Source](../references/heavy-dodge/earth-handover.md)

- **Intent:** Raise one enormous upright stone monument, then drive it horizontally across the ground. It behaves as a travelling physical wall that crushes and displaces enemies along its path, then stops and stays for a time as a functional stone barrier. It is a one-time cast, not a channel. It moves independently once released, with no ballistic or arcing path. Combines the scale of the earlier *Mountainfall* idea with the independent travelling mass of *Boulder Catapult* (owner-conversation concepts, not recorded in this repository).
- **Traversal profile:** Heavy Sudden Surge: a powerful initial acceleration, then substantial momentum.
- **Choreography:** Raise and Drive (Double Palm Drive is the initial candidate).
- **Distinction:** E04 is a stationary barrier; EH01 is a one-shot advancing monumental wall that persists at its endpoint. Not E01's small projectile, E03's upheaval or E06's eruptions.
- **Gameplay compatibility / open design:** Reuses the stationary-wall capabilities of E04 ([M61-D11](../../design-decisions.md#m61-d11)). Motion is new: solid phenomena never move today, and moving one raises navigation, sweep, anti-trap and endpoint questions. This is the largest new capability in M6.1b ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#eh01--monument-drive)). Open: dimensions, speed, distance, damage, collision response, endpoint lifetime, destructibility, projectile blocking.
- **Transition and continuity:** The monument continues independently after the character recovers or changes element.

<a id="ed01"></a>

### ED01 — Seismic Leap

**Slot:** Dodge · **Status:** Owner-approved creative direction (M6.1b); design lock pending  
**Prototype mapping:** `dodge` (shared)  
**Change:** New; supersedes the grounded-sidestep and stone-platform dodge concepts  
**References:** [Animation](../animation/earth.md#ed01) · [VFX](../vfx/earth.md#ed01)

- **Intent:** An angled stone pillar launches the character into a quick directional leap. On landing, one fist strikes the ground for a compact seismic impact with small radial damage and knockback. Primarily evasion; the landing is secondary.
- **Recommended initial behavior (handover):** No damage from the launch pillar; no persistent solid pillar; no persistent damaging landing field; one landing impact per completed dodge.
- **Choreography:** Ground Breaker.
- **Gameplay compatibility / open design:** Candidate with existing primitives: an Earth dodge variant whose movement precedes a short active phase with a circle hitbox on the actor, so the impact lands where the dodge actually stops (unverified). **Crosses obstacles** (OD-14, [M61-D15](../../design-decisions.md#m61-d15)): during the leap it passes over enemies, Stone Bastion and map walls, and its landing is resolved to a clear spot; this needs new core work. Airborne is otherwise visual only. Open: arena edge, crossing window, invulnerability, height (visual), displacement, impact radius, damage, knockback ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#ed01--seismic-leap)).
- **Transition and continuity:** Recovers into locomotion or the next permitted attack without unnecessary delay.

## Decision history and superseded concepts

- E01: initial B stomp/punch with medium rock superseded by owner correction to small raise/palm thrust. No charged/larger variant approved.
- E02: A sliding bedrock selected; choreography A+C. Rolling landslide and overturning slab alternatives not selected.
- E03: A stomp/punch selected; double-palm and stomp-alone alternatives not selected. Tectonic Overturn is current working name; stable E03 retained. Parent catalog still says Earth's Wrath; reconcile label only if integrating this package.
- E04: A Great Stone Wall and temporary physical barrier selected, not B Bedrock Rampart. Broken Ground/displacement remains fallback only if wall feasibility fails; return to owner before substitution.
- E05: AB separation with hip shear, BC displaced fault with secondary fractures. Open deep fissure and chopping gesture not selected.
- Dodge: the M6.1 grounded-sidestep candidate and the stone-platform dodge concept are **historical**, superseded by ED01 Seismic Leap (M6.1b).
- E06: D seismic hammer + outward command selected. Owner explicitly retained original Cataclysm behavior; A+C regional uplift/collapse redesign and Mountain Sovereign not selected.

## Review gate

- [x] Owner selected character direction for all six moves and hybrid artistic direction.
- [ ] Confirm body-only, element-only and combined motion at actual wide 3/4 camera; correct isolated studies E02/E03/E05/E06 and updated E01 size/pose.
- [ ] Verify standalone/repeated/whiff casts, transitions, dodge, cancellation, element switching and overlap.
- [ ] Reconcile authoritative geometry, event timing, collision and reaction state with Rust core; review current repo, not only v0.2 baseline.
- [ ] Validate E04 physical wall feasibility and approve a gameplay change plan; resolve other redesigns separately.
- [ ] Compare readability and performance on M1 iPad Pro.
- [ ] Obtain explicit design lock and separate implementation authorization.

## Change history

- v0.2: Initial candidate set.
- v0.4 (2026-12-04, M6.1b): Add EH01 Monument Drive (heavy) and ED01 Seismic Leap (dodge) as owner-approved creative directions; earlier dodge concepts made historical. E01–E06 unchanged.
- v0.3: Consolidated owner selections from Earth creative review and E01–E06 checkpoints. No code, production assets, gameplay pack, or repository changes. This handover is a local document package, not a repository commit.
