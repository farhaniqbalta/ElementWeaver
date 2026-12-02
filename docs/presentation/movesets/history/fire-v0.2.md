# ElementWeaver — Fire moveset (v0.2, historical)

> **Superseded.** Kept for decision history only; not an active instruction. Current Fire direction: [Fire moveset v1.0](../fire.md).

**Revision:** 0.2 · 2026-12-02  
**Status:** Candidate; not design-locked.  
**Parent:** [Moveset design](../README.md)  
**Future VFX:** `../vfx/fire.md` (pending)  
**Future animation:** `../animation/fire.md` (pending)

## Discipline identity

**Research inspiration:** Northern Shaolin. See the [research foundation](../README.md#research-foundation).

**Personality:** Passionate, assertive, relentless; controlled rather than frantic. Generate → extend → expand.

**Body language:** Forward intent, crisp weight transfers, long palm extensions, strong hip rotation and selected kicks. Recover through a chambered arm or planted step, not idle.

**Elemental motion:** Full-bodied turbulent flame, bright internal structure, widening flame tongues and residual heat. Sunforge Tempest remains a visual exploration direction, not a locked shader or art style. Avoid ammunition-like fireballs and repeated thin crescents.

## Candidate moves

<a id="f01"></a>

### F01 — Blazing Palm

**Slot:** Strike 1 · **Status:** Candidate · **Change:** Refine  
**Prototype mapping:** `fire_strike_1`  
**Future references:** `../vfx/fire.md#f01` · `../animation/fire.md#f01` (pending)

- **Intent:** A fast frontal extension of connected flame, not a detached bullet.
- **Choreography (anticipation → release → follow-through):** Chamber rear hand and load the rear leg; step and drive the lead palm forward; open the torso; finish with the opposite hip ready to rotate.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Flame emerges at the palm and expands into a substantial frontal body; taper and break into tongues after release.
- **Gameplay compatibility / open design:** Preserve frontal reach as a starting point; avoid showing damaging flame outside the authoritative sector. Explore width and source connection.
- **Transition and continuity:** F02 can begin from the open hip; on a whiff the arm retracts into guard.

<a id="f02"></a>

### F02 — Blazing Wheel

**Slot:** Strike 2 · **Status:** Candidate · **Change:** Revise  
**Prototype mapping:** `fire_strike_2`  
**Future references:** `../vfx/fire.md#f02` · `../animation/fire.md#f02` (pending)

- **Intent:** A rotational, broad flame sweep driven by the leg.
- **Choreography (anticipation → release → follow-through):** Pivot on the planted foot, chamber the knee, extend a controlled turning kick, land facing the next target. Use torso counterbalance; avoid long aerial spin.
- **Elemental body (manifestation → peak → dissipation/aftermath):** A thick sweeping flame body follows the leg and broadens through the arc, then sheds embers.
- **Gameplay compatibility / open design:** Compare existing swept sector against the kick arc; actual displacement must be approved separately.
- **Transition and continuity:** Landing loads the forward leg for F03; allow recovery to guard on interrupt.

<a id="f03"></a>

### F03 — Infernal Torrent

**Slot:** Strike 3 · **Status:** Candidate · **Change:** Redesign  
**Prototype mapping:** `fire_strike_3`  
**Future references:** `../vfx/fire.md#f03` · `../animation/fire.md#f03` (pending)

- **Intent:** A large advancing torrent of fire, distinct from a thrown orb and smaller than the Ultimate.
- **Choreography (anticipation → release → follow-through):** Plant the landing foot, draw both arms toward the core, rotate and extend both palms in a decisive release; follow through without a long root.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Connected, irregular flame front propagates outward, separates naturally and leaves heat where gameplay permits.
- **Gameplay compatibility / open design:** Existing moving fire_wave circle plus heat_patch may be insufficient; compare broad propagating volume/line with existing field. No implied sustained channel or extra damage.
- **Transition and continuity:** Release completes the explosive sequence; residual fire persists independently.

<a id="f04"></a>

### F04 — Scorched Path

**Slot:** Control · **Status:** Candidate · **Change:** Redesign  
**Prototype mapping:** `fire_patch`  
**Future references:** `../vfx/fire.md#f04` · `../animation/fire.md#f04` (pending)

- **Intent:** Drive fire along a selected lane to establish usable burning territory.
- **Choreography (anticipation → release → follow-through):** Lower weight, sweep a hand downward and forward along the aim; finish with a compact grounded stance.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Flames travel close to ground; ignition follows in sequence, leaving visible heat patches.
- **Gameplay compatibility / open design:** Current control places one patch at aim point. Explore lane/patch chain with existing hot/mobile tags; validate caps, targeting, reaction coverage.
- **Transition and continuity:** Vent or another element can interact with actual remaining patches.

<a id="f05"></a>

### F05 — Vent

**Slot:** Manipulate · **Status:** Candidate · **Change:** Keep intent  
**Prototype mapping:** `fire_vent`  
**Future references:** `../vfx/fire.md#f05` · `../animation/fire.md#f05` (pending)

- **Intent:** Release energy stored in eligible hot phenomena.
- **Choreography (anticipation → release → follow-through):** Gather hands inward with focused tension toward selected field, then open sharply; keep gesture distinct from a forward strike.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Selected flame contracts or brightens briefly, then erupts and dissipates according to its state.
- **Gameplay compatibility / open design:** Retain eligible selection, standalone fallback and reaction attribution from pack; selection cues and actual affected radius must match.
- **Transition and continuity:** Resolve independently from animation recovery; no decorative secondary damage.

<a id="f06"></a>

### F06 — Infernal Tide

**Slot:** Ultimate · **Status:** Candidate · **Change:** Keep intent; reopen if needed  
**Prototype mapping:** `ult_fire`  
**Future references:** `../vfx/fire.md#f06` · `../animation/fire.md#f06` (pending)

- **Intent:** An extraordinary advancing wall of fire that leaves burning aftermath.
- **Choreography (anticipation → release → follow-through):** Deep preparation, broad arm draw and full-body forward release; recover to mobile guard while the front travels.
- **Elemental body (manifestation → peak → dissipation/aftermath):** Monumental transverse fire wall with rolling turbulence and actual ember patches along its path.
- **Gameplay compatibility / open design:** Baseline inferno_front advances across aim for about 2.5 s; ember patches persist. Source and children retain existing reaction/meter semantics unless reviewed.
- **Transition and continuity:** Return to combat after cast; not a held channel. Differentiate scale, width and aftermath from F03.

## Discipline review gate

- [ ] Review materially different candidates for disputed moves; approve individual move IDs and record rejected alternatives.
- [ ] Review body-only silhouettes, element-only motion and integrated choreography at actual gameplay camera distance.
- [ ] Verify combo continuity, independent casting, whiffs, cancellation, recovery and element swapping.
- [ ] Reconcile contact geometry, movement and timing with the Rust core; document new mechanics, field limits and reaction impacts.
- [ ] Confirm no cosmetic effect falsely promises a gameplay function.
- [ ] Review performance, threat readability and responsiveness on the reference iPad.
- [ ] Record owner approval and revision before production animation/VFX handover.

## Change history

- v0.2: Initial six-move candidate set transcribed from the choreography discussion, with provisional movement and gameplay notes. No approval, code modification or animation production.
