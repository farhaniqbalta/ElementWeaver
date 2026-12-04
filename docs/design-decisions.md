# Game design decision register

This register records current decision authority. The [game design](game-design.md) describes the experience, the [requirements](requirements.md) and adopted ADRs define constraints, and the [roadmap](roadmap.md) sets dependencies. The [research register](research/synthesis/decision-register.md) preserves alternatives, evidence, and approval status at the reviewed revision. Final external designer review is complete for the overall direction, revised M4 scope, and strengthened M6.5 requirements. M4 is complete. Its gameplay gate was closed by an owner-approved exception ([DR-D03](#dr-d03)): experiment partial, experience inconclusive, balancing deferred to M6.5.

Apply authority in this order: owner approvals, established architectural invariants, designer-approved direction, provisional recommendations, historical proposals. If a design conflicts with an invariant, record both and seek an approved ADR for any architectural change. An uncertain approval remains unresolved.

**Owner-approved** records a decision from the owner, including requirements to run certain comparisons. **Designer-approved** records an agreed direction or checkpoint. **Provisional** identifies a candidate baseline. **Experimental** identifies a comparison whose results inform selection. **Deferred** identifies future work. **Unresolved** identifies a decision to make after the relevant evidence. **Rejected** identifies an alternative excluded from the current design.

## Owner-approved R1 and R2

The [approved research baseline](research/00-approved-decisions.md) is the source of these decisions.

| ID | Approved direction |
| --- | --- |
| <a id="r1-a01"></a>R1-A01 | Maintain continuous combat flow with emergent magical payoffs. |
| <a id="r1-a02"></a>R1-A02 | Start capable and become extraordinary. |
| <a id="r1-a03"></a>R1-A03 | Positioning, dodging and magical creativity express skill. |
| <a id="r1-a04"></a>R1-A04 | Ordinary casting has no mana or element depletion. Apply selective action restrictions. |
| <a id="r1-a05"></a>R1-A05 | Prototype hold-to-repeat while preserving manual intention. The default Strike behaviour remains open. |
| <a id="r1-a06"></a>R1-A06 | Make ordinary casts satisfying and peaks extraordinary. |
| <a id="r1-a07"></a>R1-A07 | Distinguish elemental behaviour with consistent controls. |
| <a id="r1-a08"></a>R1-A08 | Complete reward-free replayability testing at M6.5. |
| <a id="r2-d01"></a>R2-D01 | Combine systemic rules and curated signature interactions. The designer has discretion over content, with emphasis on surprise that players can understand and reproduce. |
| <a id="r2-d02"></a>R2-D02 | Combine magic through spatial interaction between existing effects. |
| <a id="r2-d03"></a>R2-D03 | Keep selected reaction products persistent and interactive. |
| <a id="r2-d04"></a>R2-D04 | Use systemic chains and deliberate manipulation for advanced combinations. |
| <a id="r2-d05"></a>R2-D05 | Treat derived phenomena primarily as reaction products. Require independent justification for playable disciplines. |
| <a id="r2-d06"></a>R2-D06 | Use two equipped elements as the provisional standard. Compare expanded capacity. |
| <a id="r2-d07"></a>R2-D07 | Hide rules and recipes. |
| <a id="r2-d08"></a>R2-D08 | Provide an optional journal for significant discoveries. |
| <a id="r2-d09"></a>R2-D09 | Give Manipulate fundamentally different behaviour for each element. |
| <a id="r2-d10"></a>R2-D10 | Prototype a narrow environmental interaction subset before M6.5. |

## Later approvals and design checkpoints

| ID | Status and limit of approval |
| --- | --- |
| <a id="r03-d01"></a>R03-D01 · <a id="r03-d03"></a>R03-D03 | **Owner-approved (M4).** One forgiving baseline and one optional harder comparison. Warning, overlap, approach timing, escape and recovery are tuning variables. Broader assist design stays open. |
| <a id="r04-d01"></a>R04-D01 · <a id="r04-d02"></a>R04-D02 | **Owner-approved (M4).** One open graybox, fragile swarm, scarce telegraphed rusher and two reusable approaches. Review a third role only if evidence shows a gap. Separate designed encounters from 300/500 engineering workloads. |
| <a id="r04-d04"></a>R04-D04 | **Approved M4 scope.** Shared multi-goal navigation, deterministic targeting, bounded spawns and attack admission. Broader pacing and later navigation work depend on evidence. |
| <a id="r041-d01"></a><a id="r04.1-d01"></a>R04.1-D01 | **Owner-approved.** Include the dense vulnerable horde and M4 gameplay acceptance criteria. Determine crowd size, aggression and tuning on the reference device. |
| <a id="r041-d02"></a><a id="r04.1-d02"></a>R04.1-D02 | **Experimental.** Prioritize density and vulnerability, ordinary impact and perceived force, concurrency and pressure, readability and voluntary replay. Test other comparisons when material. Record deferred or skipped comparisons. See the [M4 handoff](milestones/M4-horde-slice.md) and [R4.1 protocols](research/R04.1-mass-destruction.md#formative-experiments). |
| <a id="r041-d03"></a><a id="r04.1-d03"></a>R04.1-D03 | **Deferred.** M4 may stage decorative defeat after immediate authoritative death. Genuine cascades, new crowd forces and advanced body physics need later gameplay justification. |
| <a id="dr-d01"></a>DR-D01 | **Owner-approved.** M6.5 requires spatial discovery, deliberate reuse, and a further transformation with a distinct tactical consequence, plus two-element solo viability and environmental proof. R5.1 supplies candidate content. |
| <a id="dr-d02"></a>DR-D02 | **Designer-approved direction.** Use scale, force, propagation, contrast, transformation and aftermath as creative principles. Which dimensions serve each effect and how to present them are experimental. |
| <a id="dr-d03"></a>DR-D03 | **Owner-approved.** Track experiment completion, experience evidence and explicit owner exceptions independently. An exception cannot waive R1-A08 or mark an incomplete test complete. See [ADR 0009](decisions/0009-gameplay-quality-gates.md). |
| <a id="dr-d04"></a>DR-D04 | **Approved checkpoints.** [R5.1](research/followups/R05.1-creative-magic-workshop.md) follows M4 validation and precedes M5 implementation; it ran on 2026-11-30 and was accepted as a creative design workshop ([R5.1 review](#r51-workshop-review-2026-11-30)). [R11.1](research/followups/R11.1-magical-spectacle.md) runs alongside M5 design before M6.5 validation. [R8.1](research/followups/R08.1-survival-power-escalation.md) follows M6.5 and precedes final survival design. |

### R5.1 workshop review (2026-11-30)
Sources:
- The owner's questionnaire answers (1A–7A) on the [R5.1 results](research/R05.1-creative-magic-workshop.md#7-owner-questionnaire).
- The external designer's review of PR #9.

These decisions **authorize prototype selection for M5**. They do not claim the mechanics are validated through gameplay. Exact spells, tuning and reaction content stay subject to gameplay validation.

| ID | Status and limit of approval |
| --- | --- |
| <a id="r51-d01"></a>R51-D01 | **Owner- and designer-approved prototype direction.** Property-based Manipulate. Fire vents eligible *hot* phenomena, Water draws eligible *wet* phenomena, Earth ruptures the ground, and Air carries or turns eligible *mobile* phenomena. Properties determine **eligibility only**. Different eligible phenomena may produce different consequences through shared primitives and curated signature overrides. Eligibility is bounded and explicit: a property match does not require a unique handcrafted reaction. |
| <a id="r51-d02"></a>R51-D02 | **Approved sequence.** Build Fire and Water first. Validate the complete L1–L3 discovery path before expanding to Earth and Air. |
| <a id="r51-d03"></a>R51-D03 | **Approved primary L1–L3 candidate:** Steam → Water Draw → Fire Vent **pressure burst**. Preserve alternative tactical uses and meaningful displacement, not only more damage. |
| <a id="r51-d04"></a>R51-D04 | **Approved first signature candidate:** **Magma seam**, initially as damaging area denial, not physical obstruction. Do not introduce dynamic navigation obstacles solely for it. |
| <a id="r51-d05"></a>R51-D05 | **Approved Earth direction:** weight, seismic force, ground ruptures and powerful displacement, not generic knockback. Physical walls and terrain modification stay deferred ([R05-D05](#r05-d05)). |
| <a id="r51-d06"></a>R51-D06 | **Approved test fixture:** a sturdier data-defined test enemy for validating manipulation, displacement, slowing and crowd control. M4 swarm balancing is preserved until the planned M6.5 balancing review. |
| <a id="r51-d07"></a>R51-D07 | **Preference, experimental rules.** Regular, accessible Ultimate spectacle. Advanced creative chains should also be able to produce extraordinary payoffs. Charge rules remain experimental ([R05-D04](#r05-d04)). |
| <a id="r51-r01"></a>R51-R01 | **Designer requirements for M5:** <ul><li>Distinguish Water's gathering, mass and sustained flow from Air's redirection, acceleration and momentum.</li><li>Prototype Manipulate **source selection** and **destination aiming**, preserving manual intent and predictable targeting.</li><li>Steam must not become the universally optimal solution: keep useful, distinct opportunities across all six initial pairs.</li><li>Coordinate representative spectacle concepts with [R11.1](research/followups/R11.1-magical-spectacle.md).</li><li>Preserve hidden recipes, no ordinary mana depletion, the two-element provisional capacity, deterministic simulation and all existing performance gates.</li></ul> |

### Elemental bending clarification (owner, 2026-11-30)
A subsequent owner clarification of R5.1 and the M5 combat foundation. It refines how ordinary attacks are shaped; it does not reopen R51-D01–D07, and it is **not yet validated through gameplay**.

| ID | Status and limit of approval |
| --- | --- |
| <a id="r51-c01"></a>R51-C01 | **Owner-approved creative direction.** Combat is **Avatar-inspired elemental bending**: the player directly commands, shapes, redirects and manipulates elements through space. It is **not** a shooter with elemental ammunition, and not melee with differently coloured effects. <ul><li>Prioritize fluid martial-arts-inspired casting, continuous elemental motion, meaningful ranged reach, sweeping and travelling geometry, natural transitions, spatial manipulation, distinct elemental behaviour, visible force, and opportunities to manipulate phenomena after casting.</li><li>**Ordinary Strike** must be enjoyable on its own, with meaningful offensive reach that doesn't depend on Control, Manipulate or Ultimate. Combo stages may use different movements and shapes, and elements need not share one attack pattern.</li><li>**Projectiles** remain valid where they express an element's identity. They are one primitive, not the universal combat model. A shotgun spread of small fire bolts is not Fire's default Strike.</li><li>**Per element:** Fire is aggressive, expansive and fluid (streams, sweeping arcs, travelling fronts, expanding waves, directed eruptions). Water is flexible, flowing, controlled displacement (whips, streams, travelling waves, broad sweeps, gathering and redirecting). Earth is heavy and powerful (eruptions at a distance, travelling ruptures, heavy impacts, directional displacement). Air is fast and spacious (gusts, sweeping currents, pressure waves, travelling arcs, redirection). Air redirects and accelerates motion; Water gathers and directs flowing mass ([R51-R01](#r51-r01)).</li><li>**Preserved:** manual aiming, responsiveness, action commitment semantics, touch accessibility, property-based Manipulate, the Steam → Draw → Vent chain, persistent products, Magma seam, two-element capacity, hidden discoveries, separate field storage, mass-dependent displacement, determinism and performance gates. Terrain modification and walls stay deferred ([R05-D05](#r05-d05)).</li><li>**Excluded:** fluid simulation, per-particle gameplay, unrestricted physics, general spell scripting and architecture rewrites.</li></ul> |

**Status of the work under R51-C01:**
- **Approved:** the philosophy above.
- **Candidates:** the per-element examples. None is a mandatory ability definition.
- **Implemented (M5b, unvalidated):** a progressive hitbox primitive, a piercing travelling field, and Strike refinements for all four elements with finishers ([work/0016](work/0016-m5b-earth-air.md#elemental-bending-refinement-r51-c01)).
- **Approved by the owner, then built:** Fire/Water Strike refinements, finishers, finisher residue (provisional) and the piercing travelling field (see the answers below).
- **Candidate, not built:** a hold-to-channel stream.
- **Experimental:** whether progressive geometry reads and feels like bending on touch, tested at the [M5 identity check](playtests/M5-exit-identity-protocol.md).
- **Deferred:** terrain, walls, rising stone obstacles and production VFX (R11.1).

**Owner answers on the R51-C01 refinement (2026-11-30)**, quoted:

| # | Question | Answer | Recorded as |
| --- | --- | --- | --- |
| 1 | Progressive hitbox primitive | "accept" | **Owner-accepted primitive** (ADR 0011 item 19). ADR 0011 as a whole was adopted later the same day (owner-delegated). |
| 2 | Fire/Water Strike refinements | "apply" | **Approved for implementation:** stream / sweeping arc stages. Still unvalidated in play. |
| 3 | Finishers leave a heat patch or wake | "it's cool detail, I would accept for now, we can adjust or balance again later, also it can be an idea for an upgrade" | **Provisional.** Balance later. **Progression candidate:** residue as a behaviour-changing upgrade (M8/R8.1; not built). |
| 4 | Piercing travelling field (a wave that outlives the attack; Air can carry it) | "accept" | **Owner-accepted primitive** (ADR 0011 item 20). |
| 5 | Element-specific third combo stage for Earth/Air | "yes" | **Approved for implementation** (all four elements get a finisher). |
| 6 | Hold-to-channel stream belongs with the open hold comparison | "okay" | **Candidate** in the experimental hold-to-repeat vs hold-to-heavy comparison. **Not built.** |

### Element Ultimates (owner and designer, 2026-12-01)
A refinement of M5, from the "M5 Ultimate Redesign" brief and the owner's answers to the [design](superpowers/specs/2026-12-01-m5-ultimates-design.md). **Implemented on `m5-ultimates` ([record](work/0018-m5-ultimates.md)); not validated through gameplay.**

| ID | Status and limit of approval |
| --- | --- |
| <a id="r51-c02"></a>R51-C02 | **Approved direction:** element-specific, battlefield-scale Ultimates as the reward for combat. <ul><li>Distinct immediate and persistent behaviour: **Fire** advancing destruction, **Water** the longest-lasting torrential rainstorm (no lightning), **Earth** sequential seismic devastation, **Air** persistent motion control.</li><li>Independently satisfying; participates in the existing reactions (no Ultimate-only matrix); the player keeps fighting while effects persist.</li><li>**Meter (owner choice A):** the Ultimate's own damage and what it creates give no meter; reactions made from them and Manipulate's own hits do.</li><li>**One active Ultimate per element** per caster; different elements may overlap.</li><li>**Approach 1 (owner-approved):** a few reusable field primitives; content stays pack data.</li><li>**Owner-approved calls:** (1) a merely moved Ultimate patch still gives no meter; (2) a Tempest-turned enemy bolt does charge; (3) the base Ultimate (no element) keeps refunding, so M4 baselines stay comparable; (4) a cast is committed during wind-up, dodge can cancel after; (5) a few field slots are reserved for Ultimates.</li></ul> **Provisional:** names, durations, damage, coverage, commitment, replenishment rates, force strengths, residue quantities, instance limits, meter safeguards, presentation. |

**PR #13 follow-up (owner, 2026-12-01):** the meter refill through reaction damage is **deferred to future game balancing** (unchanged); the reserved field capacity and best-effort secondary emissions are **accepted**.

### M6 and M5 owner answers (2026-12-01)
Recorded from the M6 brainstorming conversation. M6 design is paused while the M5 Ultimate refinement runs.

| ID | Status and limit of approval |
| --- | --- |
| <a id="m6-d01"></a>M6-D01 | **Owner decision:** "I think 2 is enough". Two equipped elements. **Exception to M6 exit evidence:** the required two-versus-three comparison ([R05-D03](#r05-d03), [R07-D02](#r07-d02)) is **dropped by the owner and unrun**; it is not completed. |
| <a id="m6-d02"></a>M6-D02 | **Owner-approved design:** one on-screen **swap button** (current element large, next small) plus the **Q** key, replacing the chips. A tap flips instantly with no cooldown or cost. An attack in progress keeps its element (old-colour ring until it ends); combos continue; a not-yet-started press comes out in the new element; swapping never cancels or recolours placed effects. A cooldown may be added if testing shows alternation dominates. |
| <a id="m5-x01"></a>M5-X01 | **Owner statement:** "m5 identity check is fine". Recorded under [ADR 0009](decisions/0009-gameplay-quality-gates.md): required experiment **unrun** (no protocol record); experience: no recorded observations; **owner exception** so M6 design could proceed. It is **not** M5 gameplay acceptance. Retest trigger: the Ultimate refinement's device review. |
| <a id="m5-cl"></a>M5-CL | **Owner decision (2026-12-01):** "yes m5 should be  closed". M5 is **closed**. Recorded under [ADR 0009](decisions/0009-gameplay-quality-gates.md): experiment **partial** (M5a checkpoint and Ultimate review; the full [identity protocol](playtests/M5-exit-identity-protocol.md) is unrecorded); experience: informally positive ("combat is way better now", "play is good", Ultimates "fine"), with **no recorded observations** on distinct identities or reproducible interactions; exception: closure and continuation to M6. Designer review of the Ultimates is **not recorded**. Proposed, not owner-stated: retest the identity questions at the M6.5 gate. Open items: [work/0018](work/0018-m5-ultimates.md#closure-2026-12-01). |
| <a id="m6-d03"></a>M6-D03 | **Owner-approved design (2026-12-01)**, [M6 design](superpowers/specs/2026-12-01-m6-loadout-design.md). A special enemy drops an element orb; walking close shows **Replace** buttons; nothing is forced ("user free to decide"). The orb lasts **30 s** (owner) and is kept by the core in its own list (owner option 1). Unvalidated in play. |
| <a id="m6-d04"></a>M6-D04 | **Owner decision:** a held heavy per element (option B), fixing the heavy that element players never got. The four moves and starting numbers are approved with the design; unvalidated in play. |
| <a id="m6-d05"></a>M6-D05 | **Owner decision:** per-element cooldowns stay, so swapping can reach a ready ability ("yes, its okay for now"). Separate from the possible swap cooldown in [M6-D02](#m6-d02). |
| <a id="m6-x01"></a>M6-X01 | **Owner exception:** the pickup-gesture comparison is skipped and unrun ([ADR 0012](decisions/0012-m6-pickup-comparison-exception.md)). |
| <a id="m6-cl"></a>M6-CL | **Owner decision (2026-12-01):** "okay good, close it", given after the iPad benchmark report and the request to playtest. M6 is **closed**. Recorded under [ADR 0009](decisions/0009-gameplay-quality-gates.md): [checkpoint protocol](playtests/M6-checkpoint-protocol.md) **unrun** (no record; whether the build was played is not stated); experience: **no recorded observations**, including Heavy versus Repeat, so the default stays Heavy; exception: closure. Engineering: automated checks and the [device benchmark](bench/m6.md) passed. It is **not** gameplay acceptance. Proposed, not owner-stated: retest at the M6.5 gate. Open items: [work/0019](work/0019-m6-loadout.md#closure-2026-12-01). |
| <a id="m61-c01"></a>M61-C01 | **Creative direction selected (per the supplied handovers, not re-confirmed here):** Fire v1.0 (Flame Fist → Flame Sweep → Twin Inferno, Flame Rampart, adaptive Vent, Solar Inferno, Flame Step, Sunforge Tempest + Living Inferno), Water v0.5 (Ebb and Flow, hybrid style), Earth v0.3, Air v1.0 (hybrid Living Current + Atmospheric Fury; Sweep→Expand→Concentrate; Rotational Evade). Authoritative text: [presentation specs](presentation/movesets/README.md). **Creative selection only: not gameplay approval, design lock, implementation authorisation or validation.** |
| <a id="m61-c02"></a>M61-C02 | **Fire handover integrated (v1.0, 2026-12-03)** as creative direction; the earlier palm/wheel/Rising Inferno forms are superseded history. Fire gameplay conflicts are pending ([review](presentation/M6.1-creative-review.md#fire-input-gap)). |
| <a id="m61-p01"></a>M61-P01 | **Pending owner decisions:** OD-07–OD-09 ([list](presentation/M6.1-creative-review.md#owner-decisions)): heavy and dodge coverage, reference gaps, trial branch. OD-01–OD-06 are decided ([M61-D01](#m61-d01)–[M61-D07](#m61-d07)). Every geometry or behaviour change from the creative documents is **proposed**, not approved, until reconciled in M6.1a. |
| <a id="m61-d01"></a>M61-D01 | **Owner decision (2026-12-03):** "there will be gameplay-reconciliation" (OD-01). Direction only; each change is approved separately, and implementation is not authorised. |
| <a id="m61-d02"></a>M61-D02 | **Owner decision (2026-12-03), Fire (OD-02), first form; F03–F05 parts superseded by [M61-D05](#m61-d05).** F03 preserve two-lobe convergence; F04 persistent curtain-shaped geometry; F05 manipulation of eligible burning enemies. |
| <a id="m61-d03"></a>M61-D03 | **Owner decision (2026-12-03), Water (OD-03):** resolve W04/W05 through documentation and presentation changes, not new depletion mechanics. Draw semantics unchanged. |
| <a id="m61-d04"></a>M61-D04 | **Owner decision (2026-12-03), Earth (OD-04):** if the physical Great Stone Wall is not possible, build it without the blockade. Current engine cannot place colliders, so the non-blocking wall is the working direction (no collision, navigation change or cover). |
| <a id="m61-d05"></a>M61-D05 | **Owner constraint (2026-12-03): no new Rust gameplay core capabilities at this stage.** OD-02 is resolved with existing primitives only. **F03:** two converging visual flame bodies over **one** authoritative travelling attack envelope and existing hit-tracking; no compound hitboxes, swept unions or independent damaging lobes. **F04:** existing oriented `line` field; visual curvature allowed inside the authoritative footprint; persistence, `hot` tag, reactions and existing Vent eligibility kept; no physical obstacle, compound geometry or Air Carry. **F05:** keep field-based Vent eligibility and consumption; **burning-enemy manipulation deferred**. **F01, F02, F06:** existing core capabilities preserved. Pack data changes remain subject to M6.1a approval. |
| <a id="m61-d06"></a>M61-D06 | **Owner decision (2026-12-03), Earth E04:** use the existing `line` field for the non-blocking Great Stone Wall (extends [M61-D04](#m61-d04) under [M61-D05](#m61-d05)). No collider, obstacle, navigation change or cover; curvature visual only. |
| <a id="m61-d07"></a>M61-D07 | **Owner decision (2026-12-03), Air (OD-05, OD-06):** **A04** is a straight travelling vortex only (no wandering path); **A05** keeps the existing multi-capture (up to four eligible mobile fields) and its art and VFX show it. Both follow [M61-D05](#m61-d05); pack values still go through M6.1a approval. |
| <a id="m61-d08"></a>M61-D08 | **Owner direction (2026-12-04), E04:** the non-blocking stone wall pushes enemies to the caster's right along its line using existing wind-style field flow. No new core capability for now; strength, dimensions, placement and duration remain for reconciliation and approval. |
| <a id="m61-d09"></a>M61-D09 | **Owner direction (2026-12-04), F03:** keep the existing separate close-range melee hit alongside the travelling wave; the wave retains the single authoritative envelope in [M61-D05](#m61-d05). |
| <a id="m61-d10"></a>M61-D10 | **Owner direction (2026-12-04), W04:** the finite pool moves whole when Draw selects it and is not eligible for Air Carry. Use existing core behavior; footprint and lifetime remain to be reviewed. |
| <a id="m61-d11"></a>M61-D11 | **Owner decision (2026-12-04), E04:** the Stone Bastion becomes a **blocking** wall: it stops enemies, the player and projectiles ("C"). A core change is allowed for this move only (exception to [M61-D05](#m61-d05)). The rightward push is dropped ("not rightward push"; supersedes [M61-D08](#m61-d08)). Design: [E04 blocking wall](superpowers/specs/2026-12-04-e04-blocking-wall-design.md). |
| <a id="m61-d12"></a>M61-D12 | **Owner approval (2026-12-04), strike chains:** "all approve" the [strike proposals](presentation/M6.1a-gameplay-reconciliation.md#strike-chains-0103): W01 sweep (A), W03 broad crest (A), A03 full column (A), E01 rock is only the look of the moving hit, and the W02 sign flip, E02 sliding slab, E03 directional upheaval and A02 radial dome. **Attack timing is provisional:** the owner will review it with creative direction after creating the VFX, so timings may change later. |
| <a id="m61-d13"></a>M61-D13 | **Owner approval (2026-12-04), [coverage audit](presentation/M6.1-coverage-audit.md):** "approve". **A04:** a straight travelling `cyclone` (circle r70, flow 240, launched from the actor at offset 80 along the aim at speed 180, lifetime 150; direction aim, no point). **F06:** `ember_patch` lifetime 360. **W04:** a dedicated `spring_pool` with the old wake Draw (speed 260, push 240); the Ultimate's `flood_water` is unchanged. **OD-07:** heavies and dodges get their own separate creative review later. |
| <a id="m61-d14"></a>M61-D14 | **Owner clarification (2026-12-04), PR #17:** Stone Bastion must be a visible defensive interaction. Ranged enemies keep firing toward the player when the wall obstructs them, and their projectiles hit the wall. A first version used the pack flag (`spitter` with `attack_needs_clear_path: false`). Because that flag ignores every obstacle, spitters also fired through static map walls, and the owner chose a core rule instead ("yes"). **Rule:** an AI attack that launches a projectile checks its clear path against map colliders only; solid phenomena (Stone Bastion) do not hold it back, because they stop the shot itself. Melee attackers still check every obstacle, and static map walls still hold spitters back as before. No pack change. Tests: `a_spitter_keeps_firing_into_a_stone_bastion_on_its_own` and `a_spitter_does_not_fire_across_a_map_wall`. Impact VFX and audio are left to the presentation milestone. |
| <a id="m61-x01"></a>M61-X01 | **Not changed:** M6 closure and exceptions, the M6.5 reward-free gate, R11.1 evidence and ADR 0009. [M6-D04](#m6-d04) per-element heavies stand over the catalog recommendation to remove heavy. Rust remains authoritative for gameplay; presentation follows it. |

The adopted [companion addendum](requirements-addendum-001-companion.md) governs temporary autonomous companions, data-defined signature elements and the default cap of one. The owner prefers automatic recovery. Expiration during recovery remains unresolved.

## Working decisions and open design

Status applies to the proposal described in each row. Approved requirements and existing contracts still apply during comparisons.

| ID | Current status and next decision |
| --- | --- |
| <a id="r03-d02"></a>R03-D02 | **Provisional.** Use geometry, ordering and reuse to create stronger outcomes. Review with M5/M6.5 evidence. |
| <a id="r03-d04"></a>R03-D04 | **Rejected as default.** Hidden performance-triggered difficulty changes. |
| <a id="r03-d05"></a>R03-D05 · <a id="r08-d03"></a>R08-D03 | **Approved obligation, experimental protocol details.** Complete the R1-A08 study with equal combat capability and voluntary stop, repeat and variation. Agree the protocol and local criteria before formal evaluation. |
| <a id="r04-d03"></a>R04-D03 | **Experimental if needed.** Compare narrow windup interruption or existing displacement when hit response misses a demonstrated need. General poise and universal stagger are outside mandatory M4 scope. |
| <a id="r04-d05"></a>R04-D05 | **Deferred.** Production ranged and priority roles, nests and boss phases beyond the M4 roster. |
| <a id="r05-d01"></a>R05-D01 · <a id="r05-d02"></a>R05-D02 | **Provisional content, prototype selected.** R5.1 selected the M5 prototype direction ([R51-D01](#r51-d01) to [R51-D06](#r51-d06)): property-based Manipulate, Fire/Water first, the Steam route and the Magma seam candidate. The five slots, distinct Manipulate and viable solo combinations remain constraints. Exact spells, recipes and tuning await gameplay validation. |
| <a id="r05-d03"></a>R05-D03 · <a id="r06-d02"></a>R06-D02 | **Experimental.** Compare two versus three equipped elements and investigate occasional offers from special enemies. Preserve intentional switching, active/pending feedback, effect continuity and explicit replacement at capacity. Final acquisition cadence and method remain open. |
| <a id="r05-d04"></a>R05-D04 | **Experimental.** Compare Ultimate charge policies, including credited damage and capped meaningful contribution. Final policy awaits gameplay evidence. The owner and designer prefer regular, accessible spectacle ([R51-D07](#r51-d07)). |
| <a id="r05-d05"></a>R05-D05 | **Deferred.** Additional disciplines and dynamic geometry require independent gameplay justification. |
| <a id="r06-d01"></a>R06-D01 · <a id="r06-d03"></a>R06-D03 | **Provisional.** Prefer behaviour-changing run-only growth, compare direct offers and a compact shop. Permanent statistics, lateral unlocks, economy and reward structure require future decisions. Mandatory grinding is excluded. |
| <a id="r07-d01"></a>R07-D01 · <a id="r07-d03"></a>R07-D03 | **Established control baseline, provisional extensions.** Preserve M3b press/release semantics and manual intent. Review spatial targeting previews and failure cues when fields and projectiles exist. |
| <a id="r07-d02"></a>R07-D02 · <a id="r07-d04"></a>R07-D04 | **Required comparisons.** Assess hold-to-repeat against hold-to-heavy and two versus three equipped elements on the physical device. Defaults await results. |
| <a id="r07-d05"></a>R07-D05 | **Provisional scope.** Measure visible response and sustained touch ergonomics. Resolve controller parity and final accessible mappings before release. |
| <a id="r08-d01"></a>R08-D01 | **Approved mode priority, provisional features.** Free combat sandbox is first-class. Presets, supported element selection, setup, pressure, clear and quick reset are candidates. |
| <a id="r08-d02"></a>R08-D02 | **Deferred design.** Use R8.1 to compare survival session structure, progression, bounded pressure, recovery and stopping. Numerical curves remain open. |
| <a id="r09-d01"></a>R09-D01 · <a id="r09-d02"></a>R09-D02 | **Approved early prototype, provisional content.** Use open authored space and test one source before M6.5. Ambient Water is a candidate. Add a distinct second interaction only if it answers a material question. |
| <a id="r09-d03"></a>R09-D03 | **Unresolved.** Require gameplay evidence and a decision before light affects authoritative targeting or AI. Atmospheric lighting remains available. |
| <a id="r09-d04"></a>R09-D04 · <a id="r09-d05"></a>R09-D05 | **Provisional atmosphere, deferred breadth.** Explore dark post-collapse regions and contrast. Full terrain destruction and broad procedural generation are outside initial scope. |
| <a id="r10-d01"></a>R10-D01 · <a id="r10-d02"></a>R10-D02 · <a id="r10-d04"></a>R10-D04 | **Provisional initial role, approved agency boundary.** One optional Water primer is a candidate. Keep solo play viable, cues distinct and player setups protected. Grace/reservation and a finisher are later candidates. |
| <a id="r10-d03"></a>R10-D03 | **Owner decision before M8 lifecycle implementation.** Preserve automatic recovery preference. Compare running expiry with a bounded pause during downed recovery, including near-expiry and same-tick cases. Resolve ties and whether expiration can preempt recovery explicitly. |
| <a id="r10-d05"></a>R10-D05 | **Deferred.** Additional roles, squads and upgrade systems need evidence. |
| <a id="r11-d01"></a>R11-D01 · <a id="r11-d02"></a>R11-D02 | **Approved readability and bounded work, experimental treatments.** Protect threat and targeting cues. Measure grouping, budgets, comfort and time on the reference device. |
| <a id="r11-d03"></a>R11-D03 | **Provisional implementation.** Provide accessibility and presentation preferences. Confirm exact motion, flash, audio, and supported haptics choices before release. |
| <a id="r11-d04"></a>R11-D04 | **Owner decision before production art investment.** Choose production rendering and asset workflows from matched samples, measured iPad performance, readiness and authoring practicality. |

## Alternatives excluded from the current baseline

Reject compulsory grind, default elemental resistance tables, hidden difficulty rubber-banding, automatic disclosure of undiscovered recipes, unconditional autonomous detonation of player-prepared effects, duplicate production renderers and gameplay dependent on presentation quality. General-purpose scripting, arbitrary effect graphs and GPU-authoritative gameplay fall outside the established architecture. Refer to the [reconciliation report](reviews/game-design-reconciliation.md) for the disposition of PR #6 proposals.
