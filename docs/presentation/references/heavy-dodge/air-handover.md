# Air heavy attack and dodge — owner handover (verbatim source)

Received 2026-12-04 for M6.1b. Text below is as supplied by the owner; reconciliation is in [M6.1b](../../M6.1b-heavy-dodge-reconciliation.md). Named characters, scenes and techniques below are kept only as the source record; the element documents replace them with plain descriptions (OD-16, [M61-D15](../../../design-decisions.md#m61-d15)).

---

ElementWeaver — Air Heavy Attack & Dodge Creative Handover

Objective

Integrate the following owner-approved creative directions into the existing Air moveset, animation and VFX documentation.

These decisions supplement A01–A06. Do not redesign the other six abilities.

Shared artistic foundation

* Martial arts inspiration: Baguazhang and airbending from Avatar: The Last Airbender.
* Movement philosophy: Yield → Circulate → Accelerate.
* Artistic direction: Living Current + Atmospheric Fury.
* Air personality: free, nimble, playful, graceful and effortless.
* Air primarily commands motion and force rather than material.
* Camera: wide 3/4 top-down gameplay perspective.
* Preserve translucent atmospheric bodies, directional airflow, organic turbulence and restrained distortion.

AH01 — Heaven’s Breath (Heavy Attack)

Status: Owner-approved creative direction.

Existing action mapping: air_strike_heavy

Moveset direction

Generate an enormous sustained directional torrent of wind that continuously pushes enemies and eligible mobile elemental phenomena away from the caster.

The primary purpose is battlefield positioning and displacement rather than direct damage.

Owner-approved selections:

* Choreography: Open Heaven + Endless Circulation (AC).
* VFX: Atmospheric Torrent (A).
* Interaction scope: Enemies and eligible mobile phenomena (B).
* Movement: Reduced movement speed with steering (B).
* Damage: Minor damage with strong displacement (A).

Recommended sustained casting behavior:

* Hold to maintain the wind torrent.
* Continue until input release or valid interruption.
* Allow reduced movement speed during casting.
* Allow directional steering.
* Apply continuous directional force.
* Respect enemy mass and applicable displacement resistance.
* Affect eligible mobile elemental phenomena through existing systemic rules.

Do not introduce enemy projectile redirection as part of the approved baseline.

Character choreography — Open Heaven + Endless Circulation

Use Baguazhang-inspired circular movement, open palms and waist-led rotation.

1. Yield: Begin from a relaxed open combat stance. Shift weight lightly and prepare the arms for circular gathering.
2. Gather: Perform broad rounded arm movements, coordinating the hips, waist and shoulders to establish atmospheric circulation.
3. Release: Open both palms forward and outward, directing the accumulated airflow into an enormous expanding torrent.
4. Sustain: Maintain the outgoing wind through continuous rounded palm changes, subtle waist rotation and controlled stepping.
5. Redirect: Adjust the wind direction using coordinated upper-body rotation and open-palm guidance.
6. Recover: Cease generating wind and return naturally to a mobile combat stance.

The choreography combines broad open-palmed release with continuous circulation.

Avoid:

* Rigid sustained beam-firing poses.
* Repeated punching or thrusting gestures.
* Excessive physical exertion.
* Mandatory full-body spins.
* Forced character movement.
* Compulsory return to idle.

The character should appear to guide an enormous atmospheric current effortlessly rather than struggle against it.

VFX direction — Atmospheric Torrent

The dominant manifestation is a massive expanding body of predominantly forward-flowing air.

* Broad atmospheric coverage.
* Clear directional propagation.
* Continuous forward-moving currents.
* Translucent layered atmospheric bodies.
* Readable pressure and airflow direction.
* Subtle internal turbulence consistent with the established Air material direction.
* Restrained ground dust, leaves and entrained particles.
* Visible movement of affected enemies and eligible phenomena.
* Natural atmospheric dispersal after channel termination.

Atmospheric Torrent is the selected primary manifestation. Organic atmospheric motion remains part of the existing Air style, but do not replace the approved directional shape with the alternative Living Wind formation.

Avoid:

* Horizontal tornado silhouettes.
* Constant-width rotating cylinders.
* Rigid drills.
* Laser-like beams.
* Thin wind crescents.
* Opaque white or blue energy cones.
* Excessive particles replacing the primary wind body.
* Independent pressure-wave barrages as the default manifestation.

Gameplay considerations

Investigate reusable sustained-action capabilities shared with Fire and Water heavy attacks.

Potential requirements:

* Held-input sustained actions.
* Continuous directional force application.
* Minor periodic contact damage.
* Movement during sustained casting.
* Active aim adjustment.
* Interaction with eligible mobile elemental phenomena.
* Mass and displacement resistance.
* Input release and interruption handling.
* Bounded workloads and deterministic simulation.

Prefer continuous applied force over repeatedly issuing conventional knockback impulses, subject to gameplay reconciliation.

Example systemic interaction: Heaven’s Breath drives eligible mobile steam fields across enemy groups. This is an illustrative interaction, not authorization to broaden existing field eligibility.

Do not automatically extend the attack to anchored fields, solid Earth walls or arbitrary projectiles.

Exact force strength, damage cadence, range, coverage, steering limits, movement speed, channel limits, hit eligibility and Heavy/Repeat input compatibility remain undecided.

Distinction from existing Air moves

* A01 Wind Sweep: Fast directional sweeping gust.
* A02 Air Dome: Rapid radial atmospheric expansion.
* A03 Spiral Gale: Independently released horizontal rotating wind column.
* A04 Wandering Cyclone: Independently travelling vertical vortex.
* A05 Carry: Targeted redirection of eligible mobile phenomena.
* A06 Tempest: Persistent stationary atmospheric circulation.
* AH01 Heaven’s Breath: Sustained broad directional airflow that continuously displaces enemies and eligible phenomena.

Heaven’s Breath must remain visually and mechanically distinct from Spiral Gale and Carry.

⸻

AD01 — Air Scooter (Dodge)

Status: Owner-approved creative direction.

Existing action mapping: dodge

Moveset direction

Inspired by Aang’s Air Scooter technique in Avatar: The Last Airbender.

The character generates a continuously rotating sphere of air beneath themselves and rides it for as long as the player holds the dodge input.

Unlike Fire, Water and Earth dodges, Air Scooter is a sustained mobility technique rather than a single displacement event.

Owner-approved selections:

* Manifestation: Air Scooter (A).
* Choreography: Classic Scooter (A).
* Defensive behavior: Initial invulnerability with unlimited held mobility (A).
* Enemy interaction: Pure mobility (A).

Gameplay behavior

* Activate immediately when the dodge input is accepted.
* Provide an initial evasive invulnerability window.
* Continue accelerated movement while the input remains held.
* Allow player-controlled directional changes.
* Do not renew invulnerability continuously.
* After the initial defensive window, the character remains vulnerable.
* End sustained mobility when the input is released or a valid gameplay interruption occurs.
* No direct damage.
* No enemy displacement.
* No offensive collision impact.

Do not impose a mandatory maximum riding duration.

Character choreography — Classic Scooter

1. Gather: Perform a compact circular palm movement, establishing rapidly rotating air beneath the character.
2. Mount: Transition quickly into a compact seated or crouched posture atop the air sphere.
3. Ride: Maintain the characteristic Classic Scooter posture while travelling.
4. Steer: Use natural body leaning and small balancing adjustments to communicate directional changes.
5. Dismount: Dissipate the air sphere and return directly to a mobile combat stance.

The Classic Scooter silhouette is the approved direction. Do not replace it with a standing surfing posture or an acrobatic dynamic riding sequence.

Small balancing adjustments are acceptable as natural movement support.

Preparation must not introduce artificial input latency.

VFX direction

* A compact spherical body of rapidly circulating air beneath the character.
* Translucent atmospheric layers.
* Clear rotational airflow.
* Organic internal turbulence.
* Restrained ground interaction and localized distortion.
* Maintain the sphere throughout sustained riding.
* Natural deformation consistent with movement and directional changes.
* Rapid atmospheric dispersal when riding ends.

The sphere must appear to be composed of continuously moving air rather than a solid magical ball.

Avoid:

* Solid glowing spheres.
* Mechanical wheels.
* Water-like platforms.
* Prolonged free flight.
* Persistent tornado trails.
* Damaging airflow.
* Enemy displacement visuals.
* Visual cues implying continuous invulnerability.

No persistent reactive aftermath is proposed.

Gameplay considerations

Investigate generic, reusable capabilities for:

* Held-input mobility actions.
* Element-specific dodge variants.
* Continuous directional steering.
* Initial-only invulnerability.
* Transition from an initial dodge phase into sustained vulnerable movement.
* Input release and interruption handling.
* Responsive transitions into other actions.

Prevent repeated activation or input transitions from unintentionally granting permanent invulnerability.

Visual elevation above ground does not inherently require actual vertical gameplay simulation.

Exact riding speed, acceleration, deceleration, steering response, cooldown, reactivation rules, obstacle traversal and interruption behavior remain open for gameplay reconciliation.

⸻

Movement and transition requirements

Both techniques must integrate naturally with the existing Air combat choreography.

* Preserve Wind Sweep → Air Dome → Spiral Gale.
* Maintain Baguazhang-inspired open palms, circular transitions and waist-led movement.
* Avoid compulsory returns to idle.
* Support standalone casts and compatible transitions from existing abilities.
* Transition from Heaven’s Breath into Air Scooter when authoritative cancellation permits.
* Cease active wind generation when Heaven’s Breath ends.
* Investigate immediate responsive Air Scooter dismounting when another permitted action begins.
* Preserve independently committed elemental phenomena.
* Avoid animation-driven gameplay displacement.
* Keep movement, force, damage, timing, collision and cancellation authoritative in Rust.

Documentation and integration instructions

Review the latest repository state and determine the appropriate documentation structure.

Integrate AH01 and AD01 into the existing:

* Air moveset specification.
* Air animation specification.
* Air VFX specification.
* Master moveset catalog.
* Creative review and decision records.
* Relevant gameplay reconciliation and milestone documents.

Preserve stable presentation identifiers AH01 and AD01. Do not rename existing gameplay action IDs solely for presentation purposes.

Supersede the previously approved Rotational Evade dodge presentation with Air Scooter.

New gameplay core capabilities are permitted for justified heavy and dodge designs.

Prefer reusable, generic, data-driven and renderer-independent capabilities. Reuse shared sustained-action and elemental mobility systems wherever appropriate.

Creative selections are owner-approved. Gameplay reconciliation, architecture design, numerical parameters, motion validation and performance validation remain pending.

Do not begin production implementation. Prepare documentation updates and identify required follow-up work for owner review.
