# ElementWeaver — Water animation direction

**Revision:** 0.6 · 2026-12-04 (M6.1b: WH01, WD01)  
**Status:** Owner-selected move intentions; revised basic-attack blocking pending motion review and design lock. No production implementation authorized.  
**Source:** [Water moveset v0.5](../movesets/water.md). **Companion:** [Water VFX](../vfx/water.md).

## Shared movement contract

Soft knees, stable feet, relaxed shoulders, open palms, rounded elbows; hips and waist lead changes of direction. Character motion expresses intention and water responds with perceptible inertia, not input delay. Power comes from controlling mass and momentum; avoid generic casting, isolated wrist flicks, locked elbows or arbitrary spins. Reference blocking faces aim, left foot forward/right foot rear; anatomical left/right, mirror complete phrase consistently if useful. Canonical hand roles and shared poses below are required for the first blocking study, not locked production poses. Keep left foot forward and right foot rear across the phrase; allow natural supported heel/ball pivots as required, not sliding or forced fixed twisting. Aim-relative directions refer to anatomical left/right at the initial facing. Gaze stays toward combat space; torso rotation remains comfortable and does not require changing gameplay aim. No required root motion or gameplay displacement. Review at wide 3/4 gameplay camera.

Phase names below are animator blocking instructions, not clip durations or new event names. Rust owns commitment, hit, movement and field events. Align visual onset and contact to authoritative events; no animation callback creates gameplay. Committed effects may outlive recovery or switching according to core.

<a id="w01"></a>

## W01 — Rising Current

[Move specification](../movesets/water.md#w01) · [VFX](../vfx/water.md#w01)

**Movement:** Rear-loaded staggered stance, low left gather, rounded right-arm scoop and lateral outward sweep with left palm supporting below. Transfer weight forward; finish asymmetrically. No double-palm push.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor / P0 | Left foot forward, right rear; rear knee soft, waist slightly left, both hands low left-front, right palm cupped above/alongside left palm. | Compact medium water gathers low left. |
| Scoop | Right palm scoops up from low left across midline; left palm supports underneath near abdomen. Hips initiate turn right. | Same mass lifts modestly and elongates. |
| Sweep | Shift weight forward onto left leg; right arm arcs outward to right-front, elbow soft; left follows below toward right-front but stays closer to torso. | Current accelerates left-to-right across forward combat space; attack beat. |
| Finish / P1 | Right palm open right-front around waist-to-lower-chest height, left palm below and inside right; torso modestly turned right, left knee loaded, right foot supporting. | Water decelerates at right-front, retaining apparent momentum. |

**Transition:** P1 is W02 entry. In chain, do not hold or retract to guard. On stop, soften elbows and settle cosmetic water; recover as permitted by core.

<a id="w02"></a>

## W02 — Ebbing Current

[Move specification](../movesets/water.md#w02) · [VFX](../vfx/water.md#w02)

**Movement:** Yield rearward from P1, turn waist left and guide with the same right hand; left palm receives below. Finish in a compressed low cradle. Return is the attack, collection is follow-through.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Inherit / P1 | Match W01 end including foot contacts, hips, elbows, wrist orientation and ongoing motion. | Same apparent current continues; no respawn. |
| Yield | Right/rear knee bends as left/front leg unloads; right palm rolls inward without snapping wrist; left stays lower and inside. | Leading end bends into a broad low return path. |
| Redirect | Waist rotates right-to-left; right forearm guides a rounded horizontal sweep across the front. Left palm opens underneath toward left-front, receiving rather than striking separately. | Broad low return sweeps right-to-left across attack area; second attack beat. |
| Collect / P2 | As rear leg loads, knees soften and both elbows descend. Right hand converges toward low left-front abdomen, left palm cradles beneath/alongside it; wrists relaxed, palms inward/up. End with forearms rounded and sufficiently close for the next push; no full crossed-arm lock. | Same water folds inward and compacts into the low left-front mass, already prepared for W03. No additional hit. |

**Transition:** P2 is W03 entry. Collection includes the chained compression; no duplicated wind-up or deliberate pose hold. If combo stops, cosmetic water falls and the arms return to mobile guard.

<a id="w03"></a>

## W03 — Breaking Tide

[Move specification](../movesets/water.md#w03) · [VFX](../vfx/water.md#w03)

**Movement:** Uncoil from P2 directly into forward weight transfer and double-palm push. Standalone entry may use a compact compression to establish P2; chained entry does not repeat it. Recover smoothly or circle down into W01.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Inherit / P2 | Rear-loaded, knees softly compressed, palms low left-front and rounded forearms converged. Exact W02 finish; no new gather. | Compact W02 mass already compressed. |
| Release | Rotate waist from left toward aim while hips move forward onto left leg. Hands travel together from low cradle toward front midline, rotating palms outward during the extension; do not pause to reposition. | Water unfolds and accelerates forward, broadens and rises. |
| Push / P3 | Both palms extend forward near chest height, elbows not locked, shoulders relaxed, left/front knee loaded and right foot supporting. Distinct symmetrical release. | Wave rolls and breaks across authoritative attack area; exact timing follows core, not a forced pose hold. |
| Loop recovery / P0 | If repeating, soften elbows and let both hands trace a downward-left curve while shifting weight back onto right leg; rotate waist slightly left. Arrive in W01 low gather with the same hand roles and support. | Released breaker continues independently. New W01 water manifests only as the next cast permits. |
| Standalone recovery | If no repeat, relax arms into mobile guard; permit authorized movement/cancellation. | Wave and real wake follow authoritative state. |

**Transition:** P3→P0 is a continuous recovery path, not a fourth attack, compulsory wait or new gameplay action. No wave recall. For standalone W03 establish P2 economically before release; do not require a preceding W02 or water field.

<a id="w04"></a>

## W04 — Rising Spring

[Move specification](../movesets/water.md#w04) · [VFX](../vfx/water.md#w04)

**Movement:** Soften knees, lower both palms toward target ground; symmetrical upward scoop as legs extend slightly; separate hands horizontally low to guide spreading; lower arms and recover. No stomp or terrain fracture.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Sense | Relaxed wide stance, soften knees; lower open palms toward selected ground. | Subtle moisture emerges at selected point. |
| Extract | Both palms scoop upward together; legs extend modestly. | Water seeps and rises in a short bubbling emergence. |
| Open | Separate palms horizontally at low height. | Water spreads outward into shallow irregular pool. |
| Release | Lower arms and resume mobile guard. | Extraction ends; finite pool settles and persists per core. |

**Transition:** Pool remains independently for its authoritative lifetime; character free to move. Draw can act if eligible. No maintained pose.

<a id="w05"></a>

## W05 — Draw

[Move specification](../movesets/water.md#w05) · [VFX](../vfx/water.md#w05)

**Movement:** Turn toward source, extend one open palm; yield backward and draw inward in rounded path. Rotate waist, opposite hand guides continuous curved path to destination; lower both palms to deposit and recover.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Select | Turn gaze and torso toward actual source; extend leading palm. | Eligible water visibly ripples/deforms. |
| Draw | Yield rearward; draw leading palm inward in rounded path. | Water stretches away from original position. |
| Redirect | Turn waist toward actual destination; opposite palm guides path. | Coherent stream follows resolved motion with selective lift. |
| Deposit | Lower both palms gradually. | Water descends, accumulates at destination as core permits. |
| Recover | Return to mobile guard. | Relocated field remains; source reflects authoritative remaining water. |

**Transition:** Committed movement resolves independently; deposited eligible water follows core lifetime. No sustained stance.

<a id="w06"></a>

## W06 — Torrential Dominion

[Move specification](../movesets/water.md#w06) · [VFX](../vfx/water.md#w06)

**Movement:** Wide relaxed stance; soften knees, bring palms low; rise through legs and trace large upward circles, open arms broadly outward, turn palms down and lower arms with controlled knee compression. Recover to mobile guard; no ritual hold or earth-like hammer.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Anchor | Wide relaxed stance, knees soft, palms low. | Subtle atmospheric moisture, no extra gameplay. |
| Gather | Rise through legs; both arms trace large upward circles. | Storm cloud condenses. |
| Expand | Open arms broadly outward. | Cloud establishes actual affected region; no new radius implied. |
| Release | Turn palms down and lower arms, gently compress knees. | Torrential rain begins with authoritative source. |
| Recover | Relax shoulders and return to mobile guard. | Rain continues independently; real water fields accumulate per core. |
| Aftermath | No forced expiry pose. | Cloud and rain end on source expiry; child fields follow own lifetimes. |

**Transition:** Character resumes combat independently; manipulating child fields does not automatically stop storm. Expiry of storm does not erase surviving child fields.

<a id="wh01"></a>

## WH01 — Raging Current

[Move specification](../movesets/water.md#wh01) · [VFX](../vfx/water.md#wh01) · Owner-approved creative direction (M6.1b)

**Movement:** Cloud Hands with repeated palm pushes. Tai Chi circular movement establishes and sustains the ring; rhythmic forward open-palm pushes redirect portions of it toward the aim. Alternating palm pushes are the initial blocking candidate; exact hand sequencing is open to motion validation. One gesture does not equal one bolt: the body drives the whole circulating system, and authoritative emission sets the bolt cadence. Stationary feet (the core roots the caster); waist and upper body follow aim adjustment.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Gather | Relaxed grounded stance, soft knees, rounded Cloud Hands with waist and arm rotation. | Water gathers around the caster. |
| Establish | Arms continue circling at waist height. | Horizontal ring at about waist height. |
| Barrage | Transition into rhythmic push, push, push with open palms. | Portions separate, compress and launch as bolts on authoritative emission ticks. |
| Sustain | Fluid arm recovery between pushes, coordinated waist rotation, stable foot support; loops for as long as held. | Ring persists; no visual depletion. |
| Release | Input ends: arms lower through a circular recovery. | No new bolts; remaining ring water disperses; launched bolts resolve under core rules. |

**Avoid:** gun-holding poses, rigid arm extension, frantic punching, a disconnected loop. **Transition:** cancels into WD01 where the core permits.

<a id="wd01"></a>

## WD01 — Water Ski

[Move specification](../movesets/water.md#wd01) · [VFX](../vfx/water.md#wd01) · Owner-approved creative direction (M6.1b)

**Movement:** Current Rider. No added input latency: gather overlaps the authoritative start.

| Key pose / phase | Character blocking | Synchronized elemental response |
|---|---|---|
| Gather | Soften knees, lower center, compact rounded palm guides water under the feet. | Shallow water body forms beneath the feet. |
| Establish | Slightly sideways surfing stance, bent knees, relaxed open arms. | One cohesive flowing platform. |
| Glide | Lean into the movement; balance through torso and arms. | Current carries the character along the authoritative path, easing in and out. |
| Decelerate | Yield into the ending movement, guide the water toward the destination. | Current slows with the authoritative profile. |
| Deposit | Transition directly into a mobile Tai Chi combat stance. | Water settles into the real destination pool. |

**Avoid:** airborne propulsion, jumping, rigid standing, mandatory acrobatics. Recovers into locomotion or the next permitted attack.

## Combo and interruption review

<a id="basic-combo-blocking-contract"></a>

### Basic combo blocking contract

Block the full phrase as one continuous character sequence before dividing it into action clips. P0/P1/P2/P3 are shared pose identifiers for review, not engine events. For identical aim, verify both matching pose and compatible direction/speed of hips, torso, arms and wrists at each seam; do not merely match still silhouettes. Do not bake stationary holds at P1/P2. Use natural deceleration and curved reversals without a visible snap or unnecessary anticipation. Align commitment, contact and cancellation to the core. An action clip must not force completion of recovery before an otherwise legal next action.

| Boundary | Required shared state | Continuation |
|---|---|---|
| W01→W02 / P1 | Left foot forward loaded, right foot rear; waist right, right palm open right-front, left lower/inside. | Right palm rolls inward as weight yields rearward; no hand exchange. |
| W02→W03 / P2 | Right/rear loaded, knees already softened/compressed, waist left, both hands compact low left-front. | Uncoil toward aim and push; no second scoop or compression. |
| W03→W01 / P3→P0 | P3 front-loaded symmetrical push; breaker committed independently. | Elbows soften, hands circle down-left, waist turns left and hips shift rearward to P0. No idle reset; new W01 visual mass. |

Mirror the complete phrase only as a unit for a compatible chain; do not independently mirror W02 or W03. If movement, aim change or interruption makes a shared pose impossible, blend from actual pose into an economical valid entry, not a forced planted stance or teleport. No new root motion. Review both normal and mirrored blocking before locking clip rules.

Standalone W02/W03 need equivalent visual entry without prior water or animation state; not a request for new controls. If combo stops, cosmetic water falls and settles while committed effects remain authoritative. Aim changes may require a shortened cosmetic handoff and new aligned entry; never drag committed hit areas. Dodge is [WD01 Water Ski](#wd01); the earlier yielding-slide candidate is historical (M6.1b). Dodge presentation follows the authoritative displacement and invulnerability. Element switches blend from actual pose, no teleporting feet or forced idle; committed effects retain ownership. Whiffs finish according to actual endpoint; reconcile cancellation windows with core.

## Review checklist

- Distinct body-only actions: scoop/sweep, yield/turn, compress/push, symmetrical extraction/open, source-directed draw/guide, broad upward/outward/downward command.
- Stable foot support, visible weight transfer, no sliding feet, no arbitrary root motion or duplicated anticipation. Verify P1/P2 pose and motion continuity, and P3→P0 repeat without a pause or hand swap.
- Capture body-only, element-only and synchronized motion; verify continuous combo and standalone, repeated, whiff, dodge, cancel, swap and enemy overlap.
- Static references are not motion validation. Canonical handedness is now specified for the first blocking study. Rig, exact joint angles, clip durations, blend windows, event names and final mirrored rules remain open. No production implementation authorized.
