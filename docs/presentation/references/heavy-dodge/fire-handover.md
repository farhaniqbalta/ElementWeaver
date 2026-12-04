# Fire heavy attack and dodge — owner handover (verbatim source)

Received 2026-12-04 for M6.1b. Text below is as supplied by the owner; reconciliation is in [M6.1b](../../M6.1b-heavy-dodge-reconciliation.md). Named characters, scenes and techniques below are kept only as the source record; the element documents replace them with plain descriptions (OD-16, [M61-D15](../../../design-decisions.md#m61-d15)).

---

ElementWeaver — Fire Heavy Attack & Dodge Creative Handover

Objective

Integrate the following owner-approved creative directions into the existing Fire moveset, animation and VFX documentation.

These decisions supplement the existing F01–F06 moveset. Do not redesign the other six abilities.

Shared artistic foundation

* Martial arts inspiration: Northern Shaolin and firebending from Avatar: The Last Airbender.
* Primary animation reference: Zuko versus Azula during Sozin’s Comet, particularly the enormous fire manifestations and fire-powered propulsion during the final Agni Kai.
* Artistic direction: Sunforge Tempest + Living Inferno.
* Fire personality: controlled aggression, explosive movement and overwhelming elemental power.
* Camera: wide 3/4 top-down gameplay perspective.

FH01 — Dragon’s Breath (Heavy Attack)

Status: Owner-approved creative direction.

Existing action mapping: fire_strike_heavy

Moveset direction

A massive, continuous flamethrower-like attack inspired by Zuko’s comet-enhanced firebending.

Unlike F03 Twin Inferno, which releases an independently propagating flame mass, Dragon’s Breath continuously generates fire from the character’s palm.

Approved gameplay direction:

* Hold to sustain the attack.
* Allow slow character movement during channeling.
* Allow limited directional steering.
* Rapidly expand into its full sustained size.
* Maintain continuous offensive pressure.
* Stop generating fire when the channel ends.
* Support interruption through dodge, subject to gameplay reconciliation.
* No indefinite flame growth or elemental resource depletion.

Character choreography — Sovereign Palm

* Begin from a compact staggered combat stance.
* Briefly chamber one hand while coordinating hip and torso rotation.
* Explosively extend a single open palm to initiate combustion.
* Maintain the extended palm throughout the sustained attack.
* Keep the opposite hand chambered or available for counterbalance.
* Allow controlled stepping and subtle upper-body adjustments while directing the fire.
* Retract the casting hand and recover directly into a mobile combat stance.

The character should look like a martial artist commanding an overwhelming natural force, not operating a flamethrower weapon.

VFX direction — Expanding Inferno + Rolling Combustion

* Enormous, coherent, continuously generated flame body.
* One palm-origin flame source.
* Rapid progressive expansion from the palm into a broad torrent.
* Bright inner core surrounded by substantial golden-orange flames.
* Continuous internal rolling combustion and turbulence.
* Irregular, evolving flame tongues and leading edges.
* Embers, restrained smoke, heat distortion and ground illumination as supporting components.
* Maintain a visible connection between the palm and the flame throughout channeling.
* On release, stop new combustion and naturally dissipate the existing visual body.

Avoid:

* Detached fireballs.
* Repeated projectiles.
* Static cones.
* Laser-like beams.
* Thin energy effects.
* Indefinite expansion.
* Excessive particles replacing the primary flame body.

Potential gameplay core requirements

Investigate reusable capabilities for:

* Sustained and interruptible actions.
* Periodic contact damage.
* Dynamic attack geometry during expansion.
* Limited aim adjustment during channeling.
* Movement during sustained casting.
* Input release and cancellation handling.

New gameplay core capabilities are permitted for justified designs. Prefer generic, data-driven capabilities rather than Fire-specific implementation.

Exact duration, damage intervals, movement speed, steering limits, hit geometry, reaction eligibility and Heavy/Repeat input compatibility remain undecided.

⸻

FD01 — Flame Jet (Dodge)

Status: Owner-approved creative direction.

Existing action mapping: dodge

Moveset direction

An extremely quick evasive movement powered by two concentrated fire jets generated from the character’s palms.

The fire jets propel the character opposite the direction of combustion.

Approved behavior:

* Dual-palm propulsion.
* Brief, low airborne movement.
* Immediate explosive acceleration as the intended movement sensation.
* Rapid recovery into combat stance.
* Cosmetic-only elemental aftermath.
* No damage, persistent heat field or elemental reactions.

This supersedes the earlier Flame Step and foot-propelled dodge concepts.

Character choreography — Dual Palm Jet

1. Preparation: Economical weight transfer; orient both palms opposite the intended dodge direction.
2. Ignition: Simultaneously generate two short, concentrated fire jets.
3. Propulsion: Lean into the movement direction, with both feet briefly lifting from the ground.
4. Termination: Rapidly cease both fire jets as the displacement completes.
5. Landing: Absorb momentum through the legs and transition directly into a combat-ready posture.

Preparation must not introduce unnecessary input latency.

Adapt the body orientation and arm placement for forward, backward and lateral dodges.

VFX direction

* Two distinct palm-origin fire jets.
* Short, concentrated, high-pressure combustion.
* Flames directed opposite the authoritative displacement.
* Brief bright inner cores and turbulent orange outer flame bodies.
* Restrained embers and heat distortion.
* Rapid dissipation after propulsion.

Avoid:

* Foot-generated propulsion.
* Rocket boots.
* Prolonged hovering or flight.
* Persistent flame trails.
* Damaging combustion.
* Reactive elemental residue.

Gameplay considerations

Visual airborne movement does not inherently require vertical gameplay simulation.

Investigate whether the existing dodge movement model can convincingly support the intended propulsion sensation.

Changes to acceleration, displacement, invulnerability, steering or other defensive properties require separate gameplay reconciliation.

⸻

Movement and transition requirements

Both techniques must integrate naturally with the existing Fire combat choreography.

* Preserve the approved Flame Fist → Flame Sweep → Twin Inferno basic sequence.
* Avoid compulsory returns to idle.
* Support standalone casts and compatible transitions from existing attacks.
* Transition from Dragon’s Breath into Flame Jet without visually continuing active combustion after authoritative cancellation.
* Recover from Flame Jet directly into locomotion or the next permitted attack.
* Preserve coherent weight transfer, foot placement and upper-body movement.
* Avoid animation-driven gameplay displacement.
* Keep gameplay timing, geometry and cancellation authoritative in the Rust core.

Documentation and integration instructions

Review the latest repository state and determine the appropriate documentation structure.

Integrate FH01 and FD01 into the existing:

* Fire moveset specification.
* Fire animation specification.
* Fire VFX specification.
* Master moveset catalog.
* Creative review and decision records.
* Relevant gameplay reconciliation and milestone documents.

Preserve stable presentation identifiers FH01 and FD01. Do not rename existing gameplay action IDs solely for presentation purposes.

Remove or mark superseded Fire dodge directions as historical.

The above creative selections are owner-approved. Gameplay reconciliation, architecture design, numerical parameters, motion validation and performance validation remain pending.

Do not begin production implementation. Prepare the documentation updates and identify the required follow-up work for owner review.
