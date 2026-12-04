# Water heavy attack and dodge — owner handover (verbatim source)

Received 2026-12-04 for M6.1b. Text below is as supplied by the owner; reconciliation is in [M6.1b](../../M6.1b-heavy-dodge-reconciliation.md). Named characters, scenes and techniques below are kept only as the source record; the element documents replace them with plain descriptions (OD-16, [M61-D15](../../../design-decisions.md#m61-d15)).

---

ElementWeaver — Water Heavy Attack & Dodge Creative Handover

Objective

Integrate the following owner-approved creative directions into the existing Water moveset, animation and VFX documentation.

These decisions supplement W01–W06. Do not redesign the other six abilities.

Shared artistic foundation

* Martial arts inspiration: Tai Chi and waterbending from Avatar: The Last Airbender.
* Movement philosophy: Gather → Redirect → Transform.
* Artistic direction: Sovereign Waters, preserving the existing approved hybrid Water material treatment.
* Water personality: fluid, continuous, composed and adaptable.
* Camera: wide 3/4 top-down gameplay perspective.
* Preserve substantial liquid bodies, natural deformation and continuous flow.

WH01 — Raging Current (Heavy Attack)

Status: Owner-approved creative direction.

Existing action mapping: water_strike_heavy

Moveset direction

The character gathers a circulating horizontal ring of water around themselves, then continuously launches rapid liquid water projectiles from that circulating mass.

The inspiration is an advanced waterbending technique combining a surrounding water ring with a machine-gun-like projectile barrage.

Approved gameplay direction:

* Hold to sustain the attack continuously.
* Continue until the player releases the input or a valid gameplay interruption occurs.
* No mandatory maximum channel duration.
* No water depletion or finite ammunition.
* Maintain a stationary casting position.
* Allow directional aim adjustment.
* Continuously generate directional liquid water projectiles.
* Preserve the circulating water formation throughout the attack.
* Projectile aftermath is cosmetic splash only.
* No persistent wet field or additional soaked status from projectile impact is requested.

The ring is a source of projectiles, not a defensive shield or radial damage attack.

Character choreography — Cloud Hands with Repeated Palm Pushes

Use Tai Chi-inspired circular movement to establish and sustain the surrounding water formation.

1. Gather: Begin in a relaxed grounded stance. Soften the knees and perform rounded Cloud Hands movements, using coordinated waist and arm rotation to gather water around the character.
2. Establish: Maintain a substantial horizontal circulating water ring at approximately waist height.
3. Barrage: Transition from circular gathering into repeated forward open-palm pushes. The character rhythmically performs push, push, push movements while redirecting portions of the circulating water toward the target.
4. Sustain: Continue the rhythmic pushing sequence with fluid arm recovery, coordinated waist rotation and stable foot support.
5. Release: Stop generating new projectiles when the input ends. Lower the arms through a natural circular recovery and disperse the remaining water.

Alternating palm pushes are the recommended initial blocking candidate. Exact hand sequencing remains open to motion validation.

Do not require an individual casting gesture for every projectile. The character’s movement controls the entire circulating water system.

Avoid conventional gun-holding poses, rigid arm extensions, frantic punching or disconnected animation loops.

VFX direction — Horizontal Orbit and Liquid Water Bolts

* A substantial horizontal water ring continuously circulates around the caster.
* Maintain recognizable ring geometry throughout the sustained attack.
* Use organic internal liquid movement and subtle surface deformation.
* Portions of the circulating water separate, compress and accelerate toward the target.
* Emit rapid successive liquid water projectiles.
* Projectiles should have substantial, irregular, elongated liquid bodies.
* Preserve visible water volume, flowing tails and restrained droplets.
* Projectiles splash and disperse on impact.
* Stop generating new projectiles when the channel ends.
* Previously launched projectiles should resolve according to authoritative gameplay rules.

Avoid:

* Ice shards.
* Blue energy bullets.
* Rigid magical rings.
* Gun muzzle flashes.
* Projectiles originating directly from the hands instead of the circulating water.
* Persistent projectile impact pools.
* Defensive shield visuals.
* Visual depletion of the water reservoir during sustained casting.

Potential gameplay core requirements

Investigate generic, reusable capabilities for:

* Sustained actions controlled by held input.
* Repeated projectile emission during sustained casting.
* Dynamic projectile direction based on current aim.
* Stationary channeling with aim adjustment.
* Input release and valid interruption handling.
* Bounded projectile lifetime and active projectile counts.
* Correct ownership, attribution and deterministic simulation.

Reuse the sustained-action foundation proposed for Fire’s Dragon’s Breath where appropriate.

Fire uses continuous contact damage from a caster-connected flame body. Water instead requires continuous emission of independently travelling projectiles.

Do not impose an arbitrary channel duration solely to manage performance. Investigate bounded projectile workloads and lifetimes.

Exact firing rate, projectile geometry, damage, speed, range, hit behavior, aim adjustment and Heavy/Repeat input compatibility remain undecided.

⸻

WD01 — Water Ski (Dodge)

Status: Owner-approved creative direction.

Existing action mapping: dodge

Moveset direction

The character creates a cohesive shallow body of flowing water beneath their feet and rides it rapidly to evade danger.

Approved behavior:

* One cohesive flowing water platform.
* Current Rider choreography.
* Smooth acceleration and deceleration.
* Fluid ground-skimming movement.
* Deposit a small reactive wet pool at the destination.

No physical ski equipment, surfboard or separate water tracks beneath each foot.

Character choreography — Current Rider

1. Gather: Soften the knees, lower the center of gravity and guide water beneath the feet with a compact rounded palm movement.
2. Establish: Adopt a slightly sideways surfing stance with bent knees and relaxed open arms.
3. Glide: Ride the moving water current, leaning naturally into the movement direction while maintaining balance through controlled torso and arm movement.
4. Decelerate: Yield into the ending movement and guide the water toward the destination.
5. Deposit: Allow the water to settle into a small pool while transitioning directly into a mobile Tai Chi-inspired combat stance.

Preparation must not introduce artificial input latency.

Avoid airborne propulsion, jumping, rigid standing poses and mandatory acrobatics.

VFX direction

* One cohesive shallow body of flowing water supports the character.
* Water visibly travels beneath and around the feet.
* Use natural liquid deformation, flowing edges, restrained foam and spray.
* Communicate smooth acceleration and deceleration through the current’s movement.
* Deposit a small visible water pool at the authoritative destination.
* The destination pool persists according to its actual gameplay lifecycle.

Avoid:

* Solid blue platforms.
* Ice surfboards.
* Separate magical roller skates.
* Excessive water spray obscuring the character.
* A persistent reactive trail along the entire dodge path.

Only the destination pool is intended to be a persistent gameplay phenomenon.

Gameplay considerations

Investigate an element-specific dodge movement profile that emphasizes smooth acceleration and deceleration while preserving reliable defensive responsiveness.

The destination pool should be a real wet phenomenon, not merely decorative VFX.

Recommended initial reconciliation:

* Reuse existing temporary wet-field primitives.
* Support existing elemental reactions.
* Allow Draw to relocate the whole pool.
* Do not introduce water volume conservation or depletion.
* Preserve ordinary field-cap and expiry rules.

Exact dodge distance, duration, invulnerability, acceleration profile, pool footprint, lifetime, Carry eligibility and repeated-dodge field accumulation remain open for gameplay reconciliation.

Review whether persistent destination pools encourage creative elemental interactions without encouraging excessive dodge repetition.

⸻

Movement and transition requirements

Both techniques must integrate naturally with the existing Water combat choreography.

* Preserve the approved Rising Current → Ebbing Current → Breaking Tide basic sequence.
* Preserve continuous circular movement and natural weight transfer.
* Avoid compulsory returns to idle.
* Support standalone casts and compatible transitions from existing attacks.
* Transition from Raging Current into Water Ski when authoritative interruption permits.
* Stop generating new heavy projectiles on cancellation.
* Recover from Water Ski directly into locomotion or the next permitted attack.
* Keep committed projectiles and deposited fields governed by authoritative gameplay.
* Avoid animation-driven gameplay displacement.
* Keep gameplay timing, geometry, movement, reactions and cancellation authoritative in Rust.

Documentation and integration instructions

Review the latest repository state and determine the appropriate documentation structure.

Integrate WH01 and WD01 into the existing:

* Water moveset specification.
* Water animation specification.
* Water VFX specification.
* Master moveset catalog.
* Creative review and decision records.
* Relevant gameplay reconciliation and milestone documents.

Preserve stable presentation identifiers WH01 and WD01. Do not rename existing gameplay action IDs solely for presentation purposes.

New gameplay core capabilities are permitted for justified heavy and dodge designs. Prefer generic, reusable, data-driven and renderer-independent capabilities.

Creative selections are owner-approved. Gameplay reconciliation, numerical parameters, architecture design, motion validation and performance validation remain pending.

Do not begin production implementation. Prepare documentation updates and identify required follow-up work for owner review.
