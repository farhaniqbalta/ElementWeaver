# Earth heavy attack and dodge — owner handover (verbatim source)

Received 2026-12-04 for M6.1b. Text below is as supplied by the owner; reconciliation is in [M6.1b](../../M6.1b-heavy-dodge-reconciliation.md). Named characters, scenes and techniques below are kept only as the source record; the element documents replace them with plain descriptions (OD-16, [M61-D15](../../../design-decisions.md#m61-d15)).

---

ElementWeaver — Earth Heavy Attack & Dodge Creative Handover

Objective

Integrate the following owner-approved creative directions into the existing Earth moveset, animation and VFX documentation.

These decisions supplement E01–E06. Do not redesign the other six abilities.

Shared artistic foundation

* Martial arts inspiration: Hung Gar and earthbending from Avatar: The Last Airbender.
* Movement philosophy: Anchor → Raise → Reshape.
* Artistic direction: Sovereign Geomancy.
* Earth personality: rooted, commanding, deliberate and monumental.
* Large elemental masses require coordinated whole-body commitment.
* Camera: wide 3/4 top-down gameplay perspective.
* Communicate power through substantial natural stone bodies, geological strata and physical momentum rather than excessive dust or particles.

EH01 — Monument Drive (Heavy Attack)

Status: Owner-approved creative concept.

Existing action mapping: earth_strike_heavy

Moveset direction

Raise an enormous upright stone monument from the ground, then forcefully drive it horizontally across the battlefield.

The monument behaves as a travelling physical wall, crushing and displacing enemies along its path. After reaching its destination, it stops and remains temporarily as a functional stone barrier.

This combines the monumental scale of Mountainfall with the independently travelling mass of Boulder Catapult, but explicitly rejects ballistic or arcing movement.

Approved design:

* One-time cast, not sustained channeling.
* One enormous upright stone formation.
* Horizontal traversal close to the ground.
* Physical wall behavior.
* Temporary wall persistence at the endpoint.
* Independent movement after the caster releases it.

Recommended traversal profile: Heavy Sudden Surge, where the monument begins with a powerful forward acceleration before continuing with substantial physical momentum.

Character choreography — Raise and Drive

Use Hung Gar-inspired grounded movement.

1. Anchor: Establish a wide rooted stance, compress the knees and chamber both arms.
2. Raise: Perform a powerful two-arm lifting gesture, coordinating leg extension, hips and torso to raise the enormous stone monument.
3. Drive: Transfer weight forward and deliver a decisive double-palm thrust, commanding the monument to advance horizontally.
4. Release: Complete the forward gesture and disengage from the moving stone formation.
5. Recover: Return directly to grounded combat posture while the monument continues independently.

Double Palm Drive is the recommended initial choreography. Exact stance transitions, arm sequencing and footwork remain subject to motion validation.

Avoid sustained pushing animations, unnecessary spinning, mandatory forward character displacement and prolonged casting poses.

VFX direction

The primary elemental body is a massive upright geological formation.

* Broad wall-like silhouette.
* Substantial thickness and coherent physical mass.
* Natural irregular stone surfaces.
* Visible layered bedrock and geological strata.
* Ground fractures during extraction.
* Restrained debris around the rising formation.
* Heavy horizontal movement with ground-contact dust and displaced fragments.
* Maintain the upright formation throughout traversal.
* Communicate crushing momentum through interaction with enemies and the ground.
* On arrival, settle into a stationary physical wall.
* On authoritative expiry or removal, collapse or fragment naturally.

Recommended formation: Layered Bedrock Wall combined with the readable silhouette of a Flat Monolith.

Avoid:

* Ballistic trajectories.
* Catapult-like movement.
* Falling meteors.
* Rolling boulders.
* Detached small rock projectiles.
* Thin rectangular magical barriers.
* Excessive dust obscuring the primary stone body.
* Repeated eruptions resembling E03 or E06.
* Continuous channeling.

Gameplay considerations

The owner confirms that the monument should persist temporarily as a physical wall after completing its traversal and indicates that the engine is ready to support wall behavior.

Inspect the current repository and reuse existing physical-wall capabilities wherever possible.

Investigate:

* Transition from travelling stone mass to stationary wall.
* Collision and enemy displacement during traversal.
* Crushing damage and hit eligibility.
* Interaction with other physical barriers.
* Occupied endpoint handling.
* Prevention of invalid actor trapping.
* Wall lifetime, removal and field-cap behavior.
* Ownership, attribution and deterministic simulation.

Do not assume that stationary wall support automatically provides every required moving-wall capability.

Any necessary new gameplay core capabilities should be generic, reusable and data-driven.

Exact dimensions, travel speed, travel distance, damage, collision response, endpoint lifetime, destructibility and projectile-blocking behavior remain open for gameplay reconciliation.

Distinction from existing Earth moves

* E01 Stone Fist: Small direct rock projectile.
* E02 Mountain Sweep: Lateral bedrock displacement.
* E03 Tectonic Overturn: Successive directional upheaval.
* E04 Stone Bastion: Stationary physical barrier.
* E05 Fault: Directional ground rupture.
* E06 Cataclysm: Large-scale sequential destruction.
* EH01 Monument Drive: One-shot advancing monumental wall with temporary endpoint persistence.

⸻

ED01 — Seismic Leap (Dodge)

Status: Owner-approved creative direction.

Existing action mapping: dodge

Moveset direction

The character rapidly raises an angled stone pillar beneath themselves, using the pillar’s force to launch into a quick directional leap.

Upon landing, the character strikes the ground with one fist, producing a compact seismic impact that damages and knocks back nearby enemies.

Approved design:

* Quick angled earth-pillar propulsion.
* Boosted directional airborne leap.
* Ground Breaker landing choreography.
* Launch pillar crumbles shortly after propulsion.
* Small radial landing damage.
* Radial landing knockback.

The dodge should remain primarily an evasive movement, with a secondary offensive landing effect.

Character choreography — Ground Breaker

1. Anchor: Briefly plant a supporting foot and compress the knees.
2. Launch: Use a sharp upward palm gesture to raise an angled stone pillar beneath the supporting foot.
3. Leap: Allow the pillar to propel the character upward and toward the intended dodge direction.
4. Prepare impact: Maintain a compact airborne posture, bend the knees and chamber one fist.
5. Land: Drop into a low three-point landing stance and strike the ground with the chambered fist.
6. Recover: Retract the fist and extend through the legs, transitioning directly into a grounded combat-ready posture.

The landing should express deliberate transfer of accumulated momentum into the ground.

Preparation must not introduce artificial input latency.

Avoid unnecessary flips, prolonged flight and exaggerated recovery animations.

VFX direction

Launch:

* Compact, substantial angled stone pillar.
* Rapid emergence from fractured ground.
* Clear physical propulsion.
* Small displaced rock fragments.
* Pillar crumbles shortly after launch.

Airborne phase:

* Clear directional leap silhouette.
* Visible separation from the ground.
* No magical flight trails.
* Emphasize momentum and physical weight.

Landing:

* Compact radial seismic shockwave.
* Ground fractures originating from the landing location.
* Small displaced stones and restrained dust.
* Strong, brief impact.
* Visual coverage consistent with authoritative damage and knockback geometry.

Avoid making the landing resemble a large-scale Earth Ultimate.

Gameplay considerations

Investigate reusable capabilities for:

* Element-specific dodge movement profiles.
* Authoritative landing or dodge-completion events.
* Area damage triggered on landing.
* Radial knockback.
* Correct impact location and timing.
* Handling interrupted or obstructed movement.

Recommended initial behavior:

* No damage from the launch pillar.
* No persistent solid launch pillar.
* No persistent damaging landing field.
* One landing impact per completed dodge.

Visual airborne movement does not inherently require actual vertical gameplay simulation.

Actual obstacle traversal, airborne collision, invulnerability, jump height, displacement, impact radius, damage and knockback strength require gameplay reconciliation.

⸻

Movement and transition requirements

Both techniques must integrate naturally with existing Earth combat choreography.

* Preserve the approved Stone Fist → Mountain Sweep → Tectonic Overturn basic sequence.
* Maintain Hung Gar-inspired grounded movement and intentional weight transfer.
* Avoid compulsory returns to idle.
* Support standalone casts and compatible transitions from existing attacks.
* Allow Monument Drive to continue independently after the character recovers or changes elements.
* Recover from Seismic Leap into locomotion or the next permitted attack without unnecessary delay.
* Preserve authoritative movement, collision, damage, timing and cancellation rules.
* Avoid animation-driven gameplay displacement.
* Keep gameplay simulation renderer-independent and authoritative in Rust.

Documentation and integration instructions

Review the latest repository state and determine the appropriate documentation structure.

Integrate EH01 and ED01 into the existing:

* Earth moveset specification.
* Earth animation specification.
* Earth VFX specification.
* Master moveset catalog.
* Creative review and decision records.
* Relevant gameplay reconciliation and milestone documents.

Preserve stable presentation identifiers EH01 and ED01. Do not rename existing gameplay action IDs solely for presentation purposes.

Supersede the earlier grounded sidestep and stone-platform dodge concepts.

New gameplay core capabilities are permitted for justified heavy and dodge designs. Reuse existing capabilities before introducing new systems.

Creative direction is owner-approved. Numerical parameters, architecture reconciliation, motion validation and performance validation remain pending.

Do not begin production implementation. Prepare documentation updates and identify required follow-up work for owner review.
