# M5a device checkpoint: Fire/Water discovery route (protocol)

**Status:** ready; **not run yet.** This is the M5a gate before M5b ([plan step 8](../milestones/M5-implementation-plan.md#5-step-plan)).
- **Participants (owner answer 5A):** the owner plays; the designer reviews the recording and notes.
- **Not formal evaluation.** No discovery or experience result is claimed until it runs.
- **Governing docs:** [R51-D02/D03](../design-decisions.md#r51-workshop-review-2026-11-30), [ADR 0009](../decisions/0009-gameplay-quality-gates.md).

## Build and setup
- **Build:** release, `--dev` flavour (Dummy/Pulse available). Install with `scripts/build-ios.sh <udid> --dev`.
- **Device:** the reference iPad Pro; **turn on Screen Recording** in Control Center for the designer review.
- **Loadout:** the player starts with **Fire** (active) and **Water**. Switch with the F / W chips next to Strike.
- **Fixture:** start with **Sandbox** (no enemies) for practice, then **Magic Lab** (bulwarks plus swarm).
- **Selection model:** the **Select** button toggles S1 (ray then point, default) and S2 (point then point); it restarts the setup. The HUD shows the active element, the selection model, live fields and reactions.
- **Comfort:** the **Shake** button sets camera shake to 100% / 50% / 25% / off (saved across launches). Offer it before the session if motion is a concern.
- **Telemetry:** each run appends to `Documents/playtest_runs.txt`, including `select=` and `reactions=`.

## What the controls do (tell the player only this)
| Slot | Fire | Water |
| --- | --- | --- |
| Strike | Walking flame fan | Narrow jet that shoves |
| Control | Heat patch at the aimed spot | A lane of wakes ahead of you |
| Manipulate | Acts on something hot near your aim | Acts on something wet near your aim and moves it to the aimed spot |

Do not explain Steam, the pressure burst or any combination. Recipes stay hidden (R2-D07). A dashed ring shows what Manipulate would act on.

## Session (about 20 minutes)
1. **Practice (Sandbox, 3 min).** Strike, Control and Manipulate with each element. Note anything confusing about the controls.
2. **Free exploration (Magic Lab, S1, about 6 min, unguided).** Observe whether the player:
   - **L1:** puts fire and water together and notices Steam;
   - **L2:** moves a field deliberately with Water's Manipulate;
   - **L3:** vents Steam into the pressure burst and uses the space it opens.
3. **Reproduction.** Ask: "Can you make what you saw again somewhere else?" (a hint is logged as assisted).
4. **Alternative uses.** Watch for, or ask afterwards about:
   - drawing a plain wake through a heat patch;
   - venting a patch without Steam;
   - the jet's shove into a patch;
   - wakes slowing enemies.
5. **S2 comparison (about 4 min).** Toggle **Select: S2** and repeat. Ask which felt more predictable for choosing *what* Manipulate grabs and *where* Draw sends it.
6. **Debrief.** Ask four questions:
   - Which element felt like what?
   - Did Steam feel like the only good answer?
   - Was anything unreadable (fields over enemies, threats inside Steam)?
   - Would you keep experimenting?

## Record (in `docs/playtests/M5a-checkpoint-<date>.md`)
- **Per level:** found unaided / found with hint / not found, with the time and conditions.
- **Reproduction and transfer:** yes or no, and how.
- **Identity:** the player's own words for Fire vs Water.
- **Selection:** S1 vs S2 preference and mis-selections. Track a wrong pick separately from a failed experiment.
- **Steam dominance, readability and control issues:** isolated or recurring.
- **ADR 0009 outcomes, recorded independently:**
  - experiment completed / partial / unrun;
  - experience supported / inconclusive / missed;
  - any owner exception.
- **Owner decision:** proceed to M5b, rework M5a, or other.

## Known limits going in
- Placeholder visuals only; R11.1 spectacle concepts are not authorized yet.
- All values are provisional. M4 enemy balancing is deferred to M6.5.
- When a Steam lane forms, S1 may pick the nearest Steam on the aim ray rather than a farther one. Observe whether this matters.
