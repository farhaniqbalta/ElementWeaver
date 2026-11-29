# R7 Touchscreen combat, aiming and accessibility

## 1. Executive summary

**INFERENCE.** Preserve the M3b hybrid input. Strike and Dodge respond on touch-down. Control and Manipulate preview on touch-down and use release to distinguish contextual taps from manual drags. Keep Ultimate on release for the first comparison. Maintain independent movement and aim, and let manual input take precedence. Extend targeting to readable field and projectile candidates without adding an object-picking gesture.

**HYPOTHESIS.** Compare the existing held heavy with a repeat-only held Strike that preserves intentional aim and respects the same action timing. Compare explicit two- and three-element buttons with full-size non-overlapping targets before deciding whether extra capacity is comfortable. Prioritize device tests for incorrect actions, missed Dodge, movement interruption, fatigue and aim precision. Controller parity can reuse the same authoritative commands.

## 2. Research questions

- Which tap, hold, drag and release mappings preserve fast response and precision across five slots?
- Can new players distinguish acknowledgement, valid targeting, input buffering and action commitment?
- Does hold-to-repeat reduce effort while preserving Dodge, deliberate aim and swapping?
- Can the distinct R5 Manipulates select field and projectile opportunities without thumb occlusion or wrong casts?
- How do handedness, hand size, posture and accessibility settings change the result?
- Which timing, layout and parity evidence must be recorded on a physical iPad?

## 3. Applicable owner preferences and decisions

**OWNER-APPROVED.** R1-A01/A03/A04 preserve continuous action, deliberate positioning and dodging, and resource-free ordinary casting. R1-A05 calls for a hold-to-repeat prototype with manual intention. R1-A07 requires different elemental behaviours with consistent controls. R2-D06 keeps two equips provisional, R2-D07 hides recipes and R2-D09 gives Manipulate a different function for each discipline. The target is offline, single-player, iPad-first with M1 iPad Pro as reference hardware. [Approved decisions](00-approved-decisions.md) · [Owner vision](00-owner-vision.md)

**DOCUMENTED.** M3b adopted hybrid aim, intent-bounded tap assist, manual override by default, release timing for precision slots and element binding at commitment. Proposed M6 extends the stub into swaps and pickups. R5's vent, recall, raise and turn exemplify four different selection tasks under the same input. [S07-09, S07-10, S07-13]

## 4. Methodology and limitations

Read the pinned M3b action pad, touch dispatch, feedback, Rust aim and input paths, pack, ADRs and owner playtest record. Checked the PR #6 M6 proposal and R1/R2/R5 dependencies. Opened vendor guidance, original HCI work and published first-person experiences to distinguish established findings from design proposals.

**OBSERVED** identifies direct inspection of project artifacts. **DOCUMENTED** describes mechanics and guidance verified in source. **EVIDENCE** denotes empirical results. **COMMUNITY** denotes a first-person report. **INFERENCE** transfers a finding to this design. **HYPOTHESIS** calls for Element Weaver validation. **OWNER-APPROVED** denotes the recorded baseline. The physical-device record belongs to the project. No new device tests were performed for R7.

## 5. Findings

### M3b baseline and first comparison

| Slot | OBSERVED at M3b | Proposed first test |
| --- | --- | --- |
| Strike | Touch-down starts intent-assisted light cast. A drag can update a buffered action or an active windup and feed the held heavy. The four-tick initial windup makes manual changes unlikely for the first fast Strike. | Keep on-down light cast and compare held repeat with held heavy. Compare a deliberate release-to-aim Strike mode only for players who want precise control over their first hit. |
| Control | Touch-down captures and highlights the slot. Drag displays world aim. Release uses a tap's contextual point or a drag's exact direction and range. | Keep release. Preview its footprint in the world, including a clear unassisted destination. |
| Manipulate | Same release pattern as Control. The M3b placeholder uses a point and hostile actors rather than real reaction sources. | Keep the release pattern. Show eligible geometry for Fire vent, Water recall, Earth raise and Air turn, plus clearly different neutral outcomes. |
| Dodge | Touch-down uses move intent or last facing and has zero windup in the current pack. | Keep immediate escape and measure press-to-visible displacement. Test thumb travel to Dodge from held/dragged interactions. |
| Ultimate | Release gesture, a meter ring and a distinct longer-windup action. Current placeholder is radial around the caster. | Keep guarded release and show ready, accepted and unavailable distinctly. Compare touch-down for radial outcomes only if the next-action delay or motor effort matters. |

**OBSERVED.** The action pad assigns fingers by touch ID. Chip hit tests run before slot hit tests. Unclaimed left-half touches can acquire the floating movement stick. The pad keeps its slot origin at the button center, with a provisional 28-unit drag threshold and 120-unit full extent. Returning below the threshold clears dragging in the pad. On press-fire slots the pad only sends nonzero drag updates. The Rust path rejects zero SlotAim, so retracting the drag is not an explicit restore-to-tap command for a live windup. Releasing a second touch on the same slot can emit a slot release while another finger still presses it. Rust's held state is per slot. These paths define test cases. [S07-10]

**OBSERVED.** M3b tests only a stub two-element selector. Three chips in the same 50-degree arc at radius 110 would sit roughly 47.6 viewport units apart, with 28-unit hit radii each and first-match precedence. This geometric projection predicts overlapping targets in that extension. It does not measure real player errors. The ideal hit size must be measured in logical iPad points after layout scaling. [S07-01, S07-10]

### Targeting and repetition

**INFERENCE.** Contextual taps may refine movement direction or facing inside the established intent cone. Manual drag preserves its world point or direction. Directional aim can only receive manual assistance when the player opts in under the established policy. Test candidate previews that include a Fire field boundary, Water wake and return line, Earth fault line and an Air capture sector with an outgoing direction. Nearby targets that intersect the declared area can respond to the verb. Preview and resolve use the same core eligibility and geometric tie-break. Dragging to empty ground stays there. A tap can prefer an eligible effect within the intent cone for the specific Manipulate, with a stable fallback or a readable no-target result. Teach how to aim and select through visible consequences, with undiscovered recipes hidden. [S07-09, S07-10, S07-13]

**HYPOTHESIS.** In the repeat prototype the initial Strike still fires at touch-down. Repeat issues each next legal Strike only while intentionally held, respecting cadence, movement, Dodge and combo windows. Tap intent updates between newly committed actions. After manual direction is expressed in the repeat variant, use it consistently until deliberately changed or released. A retraction test compares restoring contextual aim or keeping explicit direction with a visible indicator. Neither variant changes the bound element of a committed Strike. Test whether repeat should resume after Dodge only when the same finger is still held or after a new press. Stop repeat on release, cancel, focus loss and controller disconnect. Drop pending repeat when it would overwrite a deliberate Dodge, skill or swap.

**INFERENCE.** Touch can acknowledge presses, targeted previews and meter readiness before simulation action begins. Use an outside halo or world-space visual when the thumb covers the button. Distinguish accepted, queued and unavailable. Timings and effects stay core-owned, and cues can combine shape, rhythm and optional audio. Cap previews so dense reactions and feedback don't expand cost with all effect instances. [S07-01, S07-04, S07-09]

## 6. Comparative game analysis

| Reference | Verified premise | Element Weaver inference and transfer limit |
| --- | --- | --- |
| Hades for iOS, **DOCUMENTED / COMMUNITY** [S07-06, S07-11, S07-12] | Its launch announcement documents customizable touch and Bluetooth controllers. Two first-person reviews report materially different touch experiences, including a preferred controller on iPad and missed/incorrect presses on iPhone. | Collect grip- and device-specific input results. One launch observation cannot settle the iPad default. |
| Bastion for iPad, **DOCUMENTED** [S03-11](R03-relaxing-power-fantasy.md#s03-11) | Its original iPad mode used automatic close attacks, a roll gesture and direct weapon toggle. Classic controls used a virtual stick and separate attack and roll buttons. | This is a tablet precedent for comparing input burden and two-option switching. It offers no evidence for automating spatial magic or three-way swaps. |
| Dead Cells mobile, **DOCUMENTED** [S07-07, S07-14] | The publisher documents adjustable virtual buttons and an optional Auto-hit assist mode. Developer accessibility notes describe automatically targeting nearby enemies with a primary melee weapon. | Optional basic-action automation is feasible in an action game. Its melee focus and side-view movement leave Element Weaver's spatial spells untested. |
| Custom top-down shooter, **EVIDENCE** [S07-02] | The study compared four touch/tilt schemes. In this group, touch input was generally preferred and coupling aim and movement in the tilt-only mode caused difficulties. | Keep movement and manual aiming independently expressible and measure dual-action coordination. The small experienced sample and different game prevent a claim about the ideal iPad layout. |
| Smartphone second-screen gamepads, **EVIDENCE** [S07-03] | A study comparing directional buttons, D-pad, floating stick and tilt found the floating control could reduce device glances, with drift possible on joystick and D-pad. | Compare floating capture and drift/re-grab errors on a tablet. Remote-screen play is a different occlusion condition. |

## 7. Successful patterns

- **DOCUMENTED.** Apple's guidance advises comfortable placement, safe areas, at least 44 by 44 points for frequent targets, visible press states and floating movement. Use it for physical target size and layout validation. [S07-01]
- **EVIDENCE.** Ng et al. found sensitivity to low direct-touch drag latency in their prototype study. **INFERENCE.** Record touch response and action outcome separately, and give fast acknowledgement during deliberate windup. The lab values don't set an iPad game threshold. [S07-04, S07-09]
- **DOCUMENTED.** Microsoft's accessibility guideline suggests alternatives to repeated, prolonged and simultaneous inputs, plus remapping. **INFERENCE.** Preserve single-press equivalents wherever possible. Use the physical test to determine whether repeat, toggle or larger targets reduce the barriers people experience. [S07-05]

## 8. Failure modes and complaints

- **COMMUNITY.** An iPhone Hades reviewer reported casting while intending to Dodge and missed floating-stick acquisition. A second reviewer enjoyed phone touch, preferred controller on iPad and found one button too small. A Dead Cells store reviewer wanted a different joystick acquisition and placement. These are individual accounts and test prompts. [S07-07, S07-11, S07-12]
- **HYPOTHESIS.** Button-center origin can register an unintended drag upon small movement from an off-center landing. Threshold retraction can look canceled but release as a tap. Laterally moving a thumb between two buttons may demand a sequential gesture even when the game supports multitouch.
- **HYPOTHESIS.** A larger UI can steal field of view. Invisible active borders, dense chip placement and stacked targeting indicators make a player look away from threats. Use non-overlapping interactive geometry and keep the arena's warnings ahead of decorative control accents.
- **HYPOTHESIS.** A repeat auto-queued during heavy recovery or a swap can steal the next intended input. A tap that chases activity outside intent can turn a quick escape into a mistaken attack angle. Test overlaps at the one-buffer boundary.

## 9. Meaningful alternatives

| Decision | Compare |
| --- | --- |
| Strike cadence | Tap chain/hold-to-heavy baseline versus tap-or-hold-to-repeat. A deliberate heavy could remain a manually tapped combo payoff or a separate existing slot's physical commitment. Evaluate a repeat toggle as an accessibility option if hold remains fatiguing. |
| Automatic basic action | Keep manual repeat as the primary hypothesis. An optional opt-in target-nearby mode can be a later accessibility comparison with visible state, easy stop and no automatic slot selection or swaps. |
| Manual first Strike | Fast press-fire with movement/facing intent versus optional release-fire with directional preview. Match hit effects and document actual input-to-commit latency. |
| Drag origin and cancellation | Slot center versus touchdown origin. Compare stable dead-zone hysteresis and a visible explicitly marked cancel behavior. Test both narrow and long thumb reach. |
| Stick geometry | Floating movement default versus a fixed adjustable region if players struggle to re-grab the stick. Keep the joystick's finger captured during travel across the screen. |
| Element switching | Two direct chips versus an equally reachable three-choice UI. A single cycle gesture can be a fallback, but two and three cycle through different numbers of states. Compare explicit selection first. |
| Radial Ultimate | Guarded release versus immediate ready press, using the exact same radial action and windup. Positional Ultimates retain a preview during comparison. |

## 10. Trade-offs

**INFERENCE.** Release gives reliable precision and introduces recognition time. Press gives immediate action and has little space for early re-aim. Reserve each for tasks that gain from that timing. Larger targets and more separation reduce mis-presses but occupy combat view. Thumb location, grip and a left-handed mirror affect comfortable reach even when the viewport dimensions are unchanged. A familiar button cluster is faster to learn than a gesture bank, and a controlled optional mode can serve players who benefit from a larger target, lower repetition or greater precision.

**INFERENCE.** Repeat holds the right thumb during basic casting and can move effort from tapping to sustained pressure. Let Dodge promptly interrupt eligible replay cadence and make short tap chains viable. If players mostly switch to holding at the cost of visible creativity or escape, the lower press count alone is insufficient. A third element should earn its extra selection cost in a capacity comparison before the action-pad layout grows.

## 11. Recommended direction

1. **First.** Preserve the five slots, independent floating movement and hybrid commitment. Give Strike and Dodge the nearest positions and a readable press state under the thumb. Keep buttons spatially stable while fading decorative opacity. Use active element text or symbol plus contrast and position.
2. **Next.** Prototype repeat-only held Strike in a settings variant alongside current hold-to-heavy. Compare a matched-cadence task and a full-play task with both heavy outcomes represented. Keep held mode and availability visible. Reserve additional heavy gestures or automation for an observed gap.
3. **At M5.** Use relative drag for a view of the actual field, path or projected line outside the thumb, plus direct semantic cueing on a valid and invalid result. Resolve taps inside intent. Precision is useful even with no highlighted enemy.
4. **At M6.** Test two direct selectors by Strike before a three-target layout, with adequate spacing for both. A chip press immediately confirms input reception, while a distinct indicator identifies the active committed choice. Let players retain their loadout or choose an explicit replacement when full without modal inventory. Display an upcoming swap during recovery until core commits it. If the element changes before a held precision action commits, update its preview or require the player to release and re-aim in the compared variant. Committed effects keep their identity.
5. **Before the vertical-slice test.** Provide mirrored layout and one sizing or position preset when the default misses a participant's reach. Prioritize button size and separation above cosmetic options. Mirror UI placement and touch ownership together. Keep the learned spatial aim semantics constant. Add scalable opacity and stronger non-colour cues where footage shows obscuration. For accessibility, compare tap equivalents for demanding holds, then an opt-in repeat toggle if needed.

**INFERENCE.** Controller users should have all five actions, two-way element control, predictable aim and comparable meter/reaction information. A sample layout uses left stick for movement, right stick for manual aim, shoulder/trigger buttons for actions needing simultaneous independent aim, and direct or previous/next swap on reachable buttons. Preserve reliable Dodge while aiming. Use the correct labels for the connected controller and offer per-action remapping with digital alternatives for fine placement where feasible. Test reconnect and touch fallback. Keep audio and visual cues complete on the iPad. Use haptics only when supported by the connected hardware. [S07-01, S07-05]

## 12. Representative scenarios

1. **Sidestep and redirect.** Hold movement away from a projectile, drag Manipulate toward it, confirm the outgoing Air sector and release while moving. Dodge into the cleared lane. Compare aim while moving diagonally, from an off-center landing and with two similar projectiles inside the capture region.
2. **Repeat, Dodge and swap.** Hold Fire Strike while crossing a horde lane. A telegraph appears and you move your action thumb to Dodge. Swap to Water in recovery and cast Control across the pursuit route. Track duplicate activations, dropped intended inputs and element at first active frame under both hold variants.
3. **Decide under pressure.** With a full loadout, a special enemy drops Air. Leave the drop once and confirm the desired replacement on the next run. Repeat with two and three equips. Observe chip targeting, whether the delayed choice was noticed and whether already committed Water continues.

## 13. Architecture implications

**OBSERVED.** Godot routes motion and slot fingers separately. Its pad emits slot and aim inputs, and its main scene binds those to bridge commands. Rust provides the tap aim resolver, gameplay windup, cooldown, commitment, buffer and held state. ADR 0008 puts hitstop and knockback in Rust and presentation effects in Godot. The existing feedback reticle queries the Strike preview, while drag displays compute point geometry from action data. [S07-09, S07-10]

**INFERENCE.** Keep device gestures, layout, action glyphs and acknowledgement in presentation. Translate them into existing actor-agnostic commands wherever practical. If held repeat must have explicit gameplay semantics, make scheduling follow core action readiness and ensure replay input includes the deterministic resulting commands or state. Changing the displayed preview cannot reorder simulation input. Extend authoritative preview only for the selected action's declared effect types. Share eligibility with commitment and revalidate effect existence, range and target. Preserve ClearInput and no pending input after device interruption. Define one effective owner per slot or an equivalent aggregate release rule if the same-slot device test confirms interference. Test overlapping touch, keyboard and controller sources when adding parity. Keep replay/hash and device performance checks beside the playtest.

## 14. Milestone implications

| Milestone | Earliest scoped follow-up |
| --- | --- |
| M4 | Reuse the incoming horde to compare touch receipt and actual Dodge before changing timings. Capture edge cases and learn layout misses. Retain M3b closure provenance. |
| M5 | Add the minimum effect preview used by R5, including reticle, one rejection cue and deterministic targeting. Compare tap versus manual drag in representative pressure. |
| M6 | Verify chip spacing and two-versus-three swapping, including buffering, a full-loadout pickup and persistence through swap. Capture how users move from Strike to Dodge while holding or switching. |
| M6.5 | Compare comfort, independent discovery, deliberate play and voluntary return in the reward-free iPad slice. Record input performance alongside 300 active enemies at 60 FPS. Characterize 500 in a separate stress run. |
| M11 | Expand control customization, parity, digital navigation and settings only where the earlier work established the mapping, barriers and priorities. |

## 15. Experiments and validation

Use the physical 11-inch M1 iPad Pro, release candidate builds and comparable horde seeds. Record OS, render and refresh settings, grip and posture, handedness, hand reach, device orientation, experience, variant and session order. Recruit casual and experienced action players, left- and right-handed players and willing participants with relevant motor/accessibility needs. Counterbalance variants, provide equivalent practice, and give breaks. Include handheld and supported use. Start with a small formative pilot to calibrate thresholds and decide which variants warrant longer repeated play.

| Priority | Apparatus and conditions | Record and judge |
| --- | --- | --- |
| 1. Input integrity and timing | Perform physical move+Strike, move+Dodge, move+drag, two fingers on one slot, drag retraction, overlapping slot/chip attempts, focus loss, strip edges, and controller disconnect once mapped. Film contact and screen with a high-speed external camera. Use local timestamped input and core event logging. | Distinguish physical contact→visible acknowledgement, OS event→core command acceptance, commit→active and physical contact/release→visible effect. Count lost fingers, stuck state, delayed recovery and extra casts. Review every unresolved escape/commit mismatch. |
| 2. Precision | Use identical field/projectile positions in learn, no-target, dense overlap and attack-pressure trials. Compare center vs touchdown origin where off-center errors appear. | Compare expected and observed position/target, retry count, time to release and movement interruptions. A manual drag following the same expressed position has predictable results. |
| 3. Repetition | Counterbalance tap/hold-heavy and tap/hold-repeat in matched light cadence and normal builds. Include required movement, voluntary casting pauses, reactive Dodge and swap. Add a longer comfort block after short task checks. | Record taps/minute, held duration, miscasts, delayed Dodge, time in motion, manual targeting, desire to keep playing and self-rated comfort before and after. Repeat earns a default only if it reduces effort without a material loss of intention. |
| 4. Loadout | Compare two and three equally sized selectors under identical seeds and source availability. Include wrong-switch recovery and desired/unwanted drops. | Observe wrong, omitted and repeated swaps, time to next intended cast, look-away rate by footage, missed threats, active-element confidence and distinct recreated chains. Measure actual hit geometry and blocked arena share. |
| 5. Layout and parity | Compare mirror and size presets. Where available, try two controller families and remapped or digital controls with the same combat task. | Verify reach, safe-area margin, visual occlusion, correct prompts, movement/aim parity and a clean pause/resume or disconnect. |

**OBSERVED.** M3b recorded 196 press-to-active samples, p50 56.9 ms, mean 57.8 ms and maximum 192.1 ms. This is a software interval that includes action windup. The recorder keeps one pending press timestamp and takes the next observed player active phase. Correlate acceptance and action identity in new measurements. The owner reported no touch issue, synthetic testing registered six concurrent touches, and the accepted gate was tentative and unitemized. A 120 Hz bouncer baseline at 300 entities reported frame p99 8.75 ms in the second run and did not exercise spell combat. R7 calls for new instrumented measurements and reach/comfort observations under actual play. [S07-09, S07-10]

## 16. Dependencies

- **R4** supplies pressure, narrow dodge timing and wide target distributions. **R5** supplies distinct action profiles, field and projectile targeting, charge and capacity comparisons.
- **R6** supplies voluntary pickup and choice timing. **R8** supplies optional practice and long-session conditions.
- **R9** supplies fixed environmental opportunities with readable locations. **R10** designs preview, acknowledgement, offscreen cue and visibility hierarchy.
- **R11** schedules the iPad comparison and records criteria with deterministic replay and workload evidence.

## 17. Recommended decisions

| Decision | Classification | Recommendation and rationale | Alternatives and evidence | Confidence, dependencies, impact and approval |
| --- | --- | --- | --- | --- |
| **R07-D01** | PROVISIONAL | Preserve immediate Strike/Dodge, precise release skills, independent move/aim and intent-bounded assistance. Prevent assistance from changing an exact point. | Release Strike as a separate deliberate comparison. R1-A03/A07, S07-01/S07-02, S07-09/S07-10, S07-13. | High for incumbent foundation, medium for final thresholds. R5, M4/M5. Routine baseline retained, proposed changes await review. |
| **R07-D02** | PROTOTYPE AND COMPARE | Compare M3b held heavy with configurable held repeat that follows cadence and yields to deliberate actions. | Optional toggle or narrow opt-in auto Strike when reach/fatigue evidence warrants. R1-A05, S07-05, S07-07, S07-09. | Medium for testing, low for final default. M4/M5 and R5. Outcome needs owner review. |
| **R07-D03** | PROVISIONAL | Extend the existing targeting vocabulary to field/projectile previews with manual point fidelity, bounded semantic eligibility and clear failure feedback. | Contextual-only targeting, or direct world touch selection for slower optional practice. R2-D07/D09, S07-04, S07-09/S07-10, S07-13. | Medium. M5/R5/R9/R10. Review exact candidate logic and cancellation. |
| **R07-D04** | PROTOTYPE AND COMPARE | Compare two and three reachable direct selectors under pressure and retain explicit pickup choice. Validate mirrored layout, target size and safe margins before interpreting capacity. | Cycle, or broader capacity only in sandbox. R2-D06, S07-01/S07-03, S07-10, S07-13. | High for fixing overlaps before trials, low for final capacity. M6/R6/R8. Requires review. |
| **R07-D05** | PROVISIONAL | Measure end-to-end touch response and action timing separately on the reference iPad. Provide equivalent controller actions and accessible options where prototype evidence shows a barrier. | Port controller layouts wholesale or rely on synthetic touch counts alone. S07-01/S07-02/S07-04–S07-06, S07-09. | High for device plan, medium for optional layouts. M4–M6.5 and M11. Confirm layout and controller scope with owner. |

## 18. Risks and uncertainties

M3b's owner result cannot establish reach across varied hands, fatigued performance, real casts at scale, or aim accuracy on overlapping moving effects. Threshold origin and same-slot touches have plausible failure modes that need replication. Immediate acknowledgement can stay responsive while commitment feels slow, so both intervals matter. Three slots, accessibility presets and optional automation add input states to validate. The preferred held mode, practical field geometry and comfort thresholds remain open.

## 19. Owner questions

1. If repeat proves more comfortable, should the pilot preserve heavy as a manual combo payoff or as an optional held mode?
2. Should release-from-drag cancel inside a clearly marked neutral area, or should a return to neutral commit a contextual tap?
3. Which controller profiles and accessibility options need to be tested during the vertical slice versus M11?

## 20. References

External references were opened and project revisions inspected on 2026-11-29.

| ID | Title, author and date | Category and session | Verified claims and limits |
| --- | --- | --- | --- |
| S07-01 | [Game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls.md), Apple, undated | DOCUMENTED, R7 | Official guidance on touch size, safe areas, floating movement, feedback and controller fallback/glyphs. Its examples do not determine iPad layout values. |
| S07-02 | [Tilt-Touch Synergy](https://www.yorku.ca/mack/ec2017.html), Robert J. Teather, Andrew Roth and I. Scott MacKenzie, 2017 | EVIDENCE, R7 | Top-down shooter experiment with 16 experienced players and four mappings. No Element Weaver outcome or large handedness sample. |
| S07-03 | [Investigating On-Screen Gamepad Designs for Smartphone-Controlled Video Games](https://publications.ait.ac.at/de/publications/investigating-on-screen-gamepad-designs-for-smartphone-controlled/), Matthias Baldauf, Peter Fröhlich, Florence Adegeye and Stefan Suette, 2015 | EVIDENCE, R7 | Compared four control styles, reporting drift and potential glance reduction. Smartphone with a separate display. |
| S07-04 | [Designing for Low-Latency Direct-Touch Input](https://www.tactuallabs.com/papers/designingLowLatencyDirectTouchInputUIST12.pdf), Albert Ng, Julian Lepinski, Daniel Wigdor, Steven Sanders and Paul Dietz, 2012 | EVIDENCE, R7 | Prototype drag study and immediate-feedback design. Different hardware, action and measurement from game timing. |
| S07-05 | [Xbox Accessibility Guideline 107: Input](https://learn.microsoft.com/en-my/xbox/accessibility/xbox-accessibility-guidelines/107), Microsoft, undated guidance | DOCUMENTED, R7 | Remapping, options for repeated/held inputs, digital navigation and simpler alternatives. Guidance applied by analogy. |
| S07-06 | [Hades: Now on iOS via Netflix Games](https://www.supergiantgames.com/blog/hades-netflix-games-ios-now-available/), Supergiant Games, 2024-03-19 | DOCUMENTED, R7 | Historical launch note verifies custom controls and Bluetooth support. No current availability or usability claim. |
| S07-07 | [Dead Cells mobile listing](https://play.google.com/store/apps/details?gl=US&hl=en&id=com.playdigious.deadcells.mobile), Playdigious, undated listing, with Troco72 review 2026-04-12 | DOCUMENTED / COMMUNITY, R7 | Button size/position, auto-hit and optional swipe documented. Android player's joystick complaint is anecdotal. |
| S07-09 | [M3b input ADR](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/decisions/0007-input-action-semantics.md), [feedback ADR](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/decisions/0008-combat-feedback-ownership.md), [owner playtest](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/playtests/M3b-2026-11-29.md) and [benchmark](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/bench/m3b-actions.md), Element Weaver, 2026-11-29 | OBSERVED / DOCUMENTED, R7 | Verified local pinned PR #5 records. One owner session and bouncer workload, no new hands-on testing. |
| S07-10 | [Action pad](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/godot/action_pad.gd), [main scene input](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/godot/main.gd), [feedback](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/godot/feedback.gd) and [core world](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/crates/game-core/src/world.rs), Element Weaver, 2026-11-29 | OBSERVED, R7 | Local code inspection confirms coordinates, frequency, event capture, aim and held slot state. Ergonomic effects remain hypotheses. |
| S07-11 | [Hades mobile review](https://www.pocketgamer.com/hades/review/), Shaun Walton, 2024-03-27 | COMMUNITY, R7 | First-person iPhone report of mispress and floating joystick failure. Individual account. |
| S07-12 | [Hades iOS Netflix Games review](https://toucharcade.com/?p=320735), Mikhail Madnani, 2024-03-20 | COMMUNITY, R7 | Reports useful touch customization, small button, limits on placement and controller preference on iPad. Individual account. |
| S07-13 | [M6 Loadout, stealing and swapping](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/milestones/M6-loadout.md) and [R5 Element identities](R05-element-design.md), Element Weaver research, 2026-11-29 | DOCUMENTED / HYPOTHESIS, R7 | Proposed swaps and R5 candidate behaviours inspected. Design under review. |
| S07-14 | [Dead Cells Accessibility update](https://track.dead-cells.com/patchnotes/29) and [How do I activate auto-hit mode on Dead Cells?](https://playdigious.helpshift.com/hc/en/7-dead-cells/faq/103-how-do-i-activate-auto-hit-mode-on-dead-cells/?p=all), Dead Cells developers, 2022 patch series, and Playdigious, undated mobile help | DOCUMENTED, R7 | Original developers define Auto-hit and mobile publisher documents activation. Automation suitability remains an experiment. |
