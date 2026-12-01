# M5 — Elemental combat foundation

## Status and design dependency

**Status:** **Closed by the owner on 2026-12-01** ([M5-CL](../design-decisions.md#m5-cl)). M5a, M5b, hardening and the element Ultimates are merged (PRs #10–#13). [ADR 0011](../decisions/0011-phenomena-reactions-manipulate.md) is adopted. The identity experiment is partial and closure carries an owner exception; it is not full gameplay acceptance. [Open items](../work/0018-m5-ultimates.md#closure-2026-12-01) · [Implementation plan](M5-implementation-plan.md)

M4 is complete. Its gameplay gate was closed by an owner-approved exception, and balancing is deferred to M6.5. [R5.1](../research/R05.1-creative-magic-workshop.md) was accepted on 2026-11-30 as a creative design workshop. Its approved decisions ([R51-D01–D07, R51-R01](../design-decisions.md#r51-workshop-review-2026-11-30)) authorize **prototype selection**, not validated mechanics. Run [R11.1 Magical Spectacle](../research/followups/R11.1-magical-spectacle.md) alongside M5 design, coordinating representative spectacle concepts for the selected magic, and deliver its validation plan before M6.5 validation.

## Selected prototype (R5.1, approved for prototyping)
- **Sequence ([R51-D02](../design-decisions.md#r51-d02)):** **M5a Fire/Water** first, validating the complete L1–L3 path on device. **M5b Earth/Air** follows only after that.
- **Property-based Manipulate ([R51-D01](../design-decisions.md#r51-d01)):**
  - Fire **Vent** acts on eligible *hot* phenomena;
  - Water **Draw** acts on eligible *wet* phenomena;
  - Earth **Fault** acts on the *ground*;
  - Air **Carry/Turn** acts on eligible *mobile* phenomena.

  Properties determine eligibility only. Eligibility lists are bounded and explicit in pack data. Outcomes come from shared primitives plus curated overrides. Prototype **source selection** and **destination aiming**, keeping manual intent and predictable targeting.
- **Primary discovery route ([R51-D03](../design-decisions.md#r51-d03)):** L1 Fire patch × Water wake → **Steam**. L2 Water **Draw** moves the Steam. L3 Fire **Vent** on Steam → **pressure burst**: displacement and an opened escape route, not only damage.
- **Signature candidate ([R51-D04](../design-decisions.md#r51-d04)):** **Magma seam**, as damaging area denial (no navigation obstacle). M5b.
- **Earth ([R51-D05](../design-decisions.md#r51-d05)):** weight, seismic force, ground ruptures, powerful displacement. No walls or terrain modification.
- **Water vs Air ([R51-R01](../design-decisions.md#r51-r01)):** Water gathers, carries mass and flows sustainedly. Air redirects, accelerates and keeps momentum.
- **Test enemy ([R51-D06](../design-decisions.md#r51-d06)):** a sturdier data-defined enemy for manipulation, displacement, slowing and crowd-control tests. M4 swarm values stay untouched.
- **Balance across pairs:** Steam must not be universally optimal. Each of the six pairs keeps a useful, distinct opportunity ([R5.1 §2.4](../research/R05.1-creative-magic-workshop.md#24-source-free-use-for-all-six-pairs-two-equipped)).
- **Element Ultimates ([R51-C02](../design-decisions.md#r51-c02), 2026-12-01):** M5 stays **open** for this refinement ([design](../superpowers/specs/2026-12-01-m5-ultimates-design.md), [plan](../superpowers/plans/2026-12-01-m5-ultimates.md)). It replaces the shared Ultimate with four element techniques before M5 can close.
- **Combat fantasy ([R51-C01](../design-decisions.md#r51-c01), owner clarification):** elemental bending, not ammunition. Ordinary Strike needs meaningful reach and element-specific sweeping, extending, travelling or remote geometry. Projectiles appear only where they fit. Applied to all four elements in M5b (streams, sweeps, travelling fronts, finishers with piercing waves), per the owner's answers.
- **Ultimate ([R51-D07](../design-decisions.md#r51-d07)):** regular, accessible spectacle; advanced chains may also yield extraordinary payoffs. Charge rules remain experimental.

## Scope

- **Required.** Fire, Water, Earth and Air have distinct mechanical identities on the same five-slot action vocabulary. Manipulate behaves fundamentally differently for each element. Ordinary casting remains useful and movement-friendly without mana or element depletion. Resolve selection and target previews against the same rules as execution and handle invalidated targets predictably. Keep M3b manual intent and element binding at action commitment. [ADR 0007](../decisions/0007-input-action-semantics.md)
- **Required.** Build spatial fields, projectiles, statuses, bounded attraction and repulsion, projectile redirection and deliberate manipulation using validated pack data and fixed primitives. Selected reaction products persist, remain interactive and can undergo further tactical transformation. Reaction consequences can change routes, space control or motion as well as damage.
- **Required.** Extend opaque data-defined element IDs with properties and tags. Check participant roles and eligibility before matching combined properties. Curated higher-priority signature rules complement general property rules. No match is valid. Use a closed output set such as spawn field, transform, apply status, damage and impulse or force. Propose new primitives separately against demonstrated gameplay needs.
- **Required.** Gather candidates from start-of-tick state, deduplicate contacts and order application by priority, rule ID and stable participant spawn serials. Bound search, generated candidates, admitted executions and pending work separately. Use a bounded deterministic FIFO for deferred work and revalidate eligibility, generation and lifetime before applying it. Use lineage, per-participant cooldown and cascade limits to contain re-triggering. Reject ambiguous equal-priority rules during validation.
- **Required.** Preserve captured team, generation-safe effect ownership, trigger, contributor lineage and damage, kill or meter credit where their roles differ. Committed effects survive swaps and owner despawn. Specify owner and team transfer under redirection and credit for actorless environmental contact. An eligible detonator owns a detonated product and contributors remain traceable. Team reactions use the same rules as solo reactions. Preserve the current credited-damage meter baseline pending comparison. [ADR 0006](../decisions/0006-actors-teams-attribution.md)
- **Required before M6.5.** Select and prototype a narrow environmental opportunity using these primitives, and validate it during M5–M6 integration. A repeatable fixed elemental source is the first candidate. A destructible source is conditional on a distinct gameplay question. Prove useful source-free pair play separately.
- **Provisional.** Fire/Water first is approved as the sequence ([R51-D02](../design-decisions.md#r51-d02)). Steam, the pressure burst and the Magma seam are approved **prototype candidates**. Exact abilities, recipes, tunings, means of accessing peak effects and any derived playable discipline remain open, subject to gameplay validation. Keep discovery rules hidden and cues legible. [Approved decisions](../research/00-approved-decisions.md)

## Interfaces and exit evidence

M5a ships [gameplay pack schema v4](../contracts/gameplay-pack-v4.md) and [snapshot/event v7](../contracts/snapshot-v7.md). Select version increments when an approved interface change is implemented. Plan renderer-independent semantic reaction events carrying the context needed to identify participants, attribution and location, plus placeholder views of fields and products. Keep gameplay timing and geometry core-owned. Telegraph damaging threats with enough time to act and preserve cues when decoration is reduced.

- Test property matching, participant role eligibility, signature precedence, no match, consumption, expiry, lineage and cascade limits, bounded discovery and deferral, stale participant revalidation and rejection of bad references, unknown primitives and ambiguous priorities. Verify order invariance for independent reactions and exact replay for the same authoritative history.
- Test redirection, owner/team transfer and correct attribution, including environmental and allied triggers without double-counting credit. Add a force-like fixture element through data alone that interacts with existing elements without new rules.
- Demonstrate distinct elemental tactics under consistent controls, legibility and deliberate reproduction of a spatial reaction using placeholders. Capture remaining readability or balance issues before expanding content. [Gameplay gate policy](../decisions/0009-gameplay-quality-gates.md)
- Measure overlapping fields and reactions separately from dispersed workloads. On the physical reference iPad, smoke-test the slice, rerun the M4 horde workload and repeat the concentrated-crowd case with the selected real force primitive. Record budgets, event volume, frame tails and any regressions.
