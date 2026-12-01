# M6 design: element swapping and acquisition

**Status:** **approved by the owner on 2026-12-01** ("yes approve"). **Milestone:** [M6](../../milestones/M6-loadout.md). **Size:** a project.

## 1. Intent
The player carries two elements, switches between them deliberately, and can occasionally take a new one from a special enemy. **Nothing is forced** (owner: "user free to decide"): ignoring an offer keeps the pair, and taking it means choosing which element to give up. It must stay usable on iPad during horde combat.

## 2. Goals, non-goals, anti-goals
**Goals:** one-button swapping; a working held heavy, one per element; ground offers with an explicit replace choice; a hold-to-repeat versus hold-to-heavy comparison; M6 exit tests, iPad playtest and benchmark.

**Non-goals:** three elements ([M6-D01](../../design-decisions.md#m6-d01)); swap cost or cooldown ([M6-D02](../../design-decisions.md#m6-d02)); an inventory; dropping or returning the replaced element; enemy loadouts or enemies using elements; companions; shops; final art; tuning M4/M5 values.

**Anti-goals:** an offer that changes the loadout without a deliberate choice; pausing or slowing combat; a swap that recolours or cancels anything already committed; element IDs or loadout mutation decided in the bridge or GDScript.

## 3. Constraints
- The core owns loadouts, offers, eligibility and command order; deterministic and replayable ([requirements](../../requirements.md)). Offers and the hold mode are part of the state hash.
- Content is pack data. New pack fields are optional, so `SCHEMA_VERSION` stays 4.
- The snapshot layout grows, so `CONTRACT_VERSION` goes to 8.
- Preserve [ADR 0006](../../decisions/0006-actors-teams-attribution.md) attribution and [ADR 0007](../../decisions/0007-input-action-semantics.md) input rules.
- The `dense` and `bench_*` encounters, which the M4 workloads run, stay unchanged, so benchmarks remain comparable (builder's call).

## 4. Approaches
**How an offer reaches the player** (owner picked A):

| Option | Trade-off |
|---|---|
| **A. Orb on the ground, buttons when close** | Combat continues and the player picks the moment; they choose while dodging. |
| B. Card on kill | No walking; interrupts at a moment the player didn't pick. |
| C. Orb that pauses | Few mistakes; breaks combat flow. |

**What the orb is in the engine** (owner picked 1):

| Option | Trade-off |
|---|---|
| **1. Its own small list** | Needs a new snapshot buffer; combat code never sees orbs. |
| 2. An inert actor | Drawing almost free; must be excluded from collision, damage, AI and counts. |
| 3. A field | Reuses timers; shares the field cap and needs protection from reactions. |

## 5. Behaviour

### Swapping
- One on-screen swap button replaces the element chips: current element large, next small. **Q** does the same.
- A new `CycleElement` command moves to the next carried element. The core computes it, so two quick taps are two swaps. `SelectElement` stays as the indexed form (the planned `SwapTo(i)`).
- Allowed at any time for a living actor, including mid-attack, dodge and hitstop. Commands apply before actions start, so a press that starts on the same tick uses the new element.
- An action in progress keeps its element. While it differs from the active one, the player shows a ring in the old element's colour. Buffered presses, and any hold upgrade, start in the new element (they haven't started yet). Combos continue. Placed effects and the meter are untouched.
- Cooldowns stay as today: one per element's action. Swapping can therefore reach a ready Control or Manipulate while the other element's is cooling down. Owner, asked about this directly: "yes, its okay for now". The playtest watches whether alternating dominates.
- **Fix:** the Control and Manipulate buttons read the base action's cooldown, so they look ready for a player with an element. They must read the active element's action.
- The core already binds the element at action start; this mostly needs tests that prove it.

### Special enemies
- An optional archetype field `offers_element` marks a special enemy. Unknown elements fail pack validation.
- Four archetypes, `carrier_fire`, `carrier_water`, `carrier_earth` and `carrier_air`, copy the bulwark's stats and AI (builder's call: reuse before new behaviour).
- `small_swarm`, `swarm_rusher` and `lanes` each get one earth and one air carrier, spaced through the encounter (builder's call). **Limit:** a starting pair that already holds earth or air finds one or both orbs useless.
- Drawn with a ring in the element's colour.

### Orbs
- When a special enemy **dies from damage** (any source), an orb appears where it died. Despawns for other reasons (encounter teardown, debug) drop nothing.
- The core keeps orbs in its own list: serial, element, position, ticks left.
- Pack rules, with defaults: `offer_lifetime_ticks` **1800** (30 s, owner), `offer_radius` **60**, `max_offers` **8**. A drop beyond the cap removes the oldest orb.
- Orbs don't move, collide, take damage or react. Starting an encounter or a new world clears them.

### Taking an offer
- An actor with a loadout is eligible when alive, within `offer_radius`, and not already carrying that element.
- One core function returns the nearest eligible orb (ties: lowest serial). The UI uses it to show the buttons.
- `AcceptOffer{serial, replace_index}` is revalidated when it applies: orb exists, actor still eligible, index in range. A refused command changes nothing.
- On success the element at `replace_index` is replaced in place, the active index is unchanged (so replacing the element in hand puts the new one in hand), and the orb is removed.
- Two claims on one orb: command order decides; the second is refused.
- Restarting restores the starting pair (the sandbox pair selector still sets it).

### Offer buttons
- Bottom centre, stacked just right of the midline so a left thumb reaching for the joystick can't land on them (found in planning), only while an offer is eligible: the offered element's name with **Replace <A>** and **Replace <B>**. Keys **1** and **2**.
- They fire on release inside the same button, and only for a touch that began on it, so a finger already on screen can't accept (builder's call).
- Fingers on them never drive the joystick. Pause and focus loss clear them with other input.
- The orb blinks during its last 5 s.

### Hold comparison
- **Existing defect:** holding Strike gives no heavy for a player with an element. The upgrade reads `hold` from the running element variant, and only the base `strike_1` has it. The existing test passes only without an element. **Fix:** read `hold` from the action's base. The upgrade already picks the element variant of the heavy.
- **A heavy per element (owner choice B).** `strike_heavy` gains four `variants`, pack data only, built from existing hitbox shapes, with no spawned effects (builder's call: recipes and meter routes stay unchanged). `strike_heavy` stays for an actor without an element. Moves and starting numbers are owner-approved with this design, tunable, and unvalidated in play:

| Element | Move | Shape | Damage | Windup (ticks) | Knockback |
| --- | --- | --- | --- | --- | --- |
| Fire | Flame burst | wide cone ahead: arc 160, 100°, extending from 50 | 34 | 8 | 220 |
| Water | Riptide | sweeping whip: arc 150, 60°, sweeping 200° | 26 | 8 | 480 |
| Earth | Quake slam | eruption ahead: circle at 150, radius 75 | 42 | 12 | 420 |
| Air | Burst | all around: arc 110, 360° | 18 | 6 | 600 |

- A dev-menu toggle, **Hold: Heavy / Repeat**, applied by restarting the setup, like the selection-model toggle. Default **Heavy**. It is world configuration and part of the state hash.
- In Repeat mode, for a slot whose base action has `hold` data (Strike): no heavy upgrade. While the slot stays held and no other press is buffered, the core queues the next press, so it starts on the first tick a tap could have. The combo chain continues and wraps as with tapping.
- First strike on touch-down, as today. Repeats use the latest drag aim for that hold, or assisted aim if never dragged. Release, pause or focus loss stops repeating.

### Interfaces and telemetry
- Snapshot v8: an offer buffer (serial, element, x, y, ticks left) and events for offer dropped and offer ended (taken, expired or evicted). New contract doc; pack doc updated.
- The playtest run line adds `hold=`, swaps, offers taken and offers expired.

## 6. Verification
**Automated (written first):**
- replacement: capacity kept, chosen index replaced, active index unchanged, ignored offer changes nothing;
- refusals: out of range, already carried, bad index, expired or unknown serial, dead actor;
- contention between two actors; expiry on the exact tick; cap eviction; no drop from non-damage despawn;
- swap mid-windup, mid-combo, with a buffered press and a held heavy; effects keep element, owner, team and credit after swap, replacement and owner death;
- Repeat mode: cadence equals fastest tapping, stops on release and `ClearInput`, never overwrites another buffered press; holding Strike upgrades to each element's heavy, with and without a swap during the hold; each heavy hits its intended area;
- replay and state hash identity with swaps, offers and both hold modes;
- `scripts/check.sh` passes.

**On the iPad** (new protocol under `docs/playtests/`, recorded per [ADR 0009](../../decisions/0009-gameplay-quality-gates.md)):
- supported and handheld use, under horde pressure;
- mis-swaps, accidental casts or accepts, aiming and dodging, fatigue, pause clearing;
- Heavy versus Repeat;
- the water pool route, separately from pair play without it (also closes the open M5 environment item);
- M4 horde benchmark rerun: one full `horde` mode run (about 13 minutes), because the quick set holds no M4 workload (builder's call). No benchmark workload exercises swaps or orbs.

## 7. Exit evidence this design does not cover
- **Two versus three elements:** dropped by the owner, unrun ([M6-D01](../../design-decisions.md#m6-d01)).
- **Comparing other pickup gestures** (a milestone item): skipped with the owner's approval and unrun ([ADR 0012](../../decisions/0012-m6-pickup-comparison-exception.md)).

## 8. Left to the builder
Names, record layouts, event numbering, placeholder drawing and sound, exact button sizes, carrier spawn timing and the heavies' other timings and hitstop.
