# M6 device checkpoint: swapping, element orbs and the hold comparison (protocol)

**Status:** **unrun**; M6 was closed without a record ([M6-CL](../design-decisions.md#m6-cl)). Still usable for the M6.5 gate. This is the M6 iPad check ([plan task 10](../superpowers/plans/2026-12-01-m6-loadout.md)).
- **Participants:** the owner plays.
- **Not formal evaluation.** No experience result is claimed until it runs.
- **Governing docs:** [M6 design](../superpowers/specs/2026-12-01-m6-loadout-design.md), [M6-D01–D05 and M6-X01](../design-decisions.md#m6-d01), [ADR 0009](../decisions/0009-gameplay-quality-gates.md), [ADR 0012](../decisions/0012-m6-pickup-comparison-exception.md).

## Build and setup
- **Build:** release, `--dev` flavour. Install with `scripts/build-ios.sh <udid> --dev`. The HUD and the toolbar show the hold mode.
- **Device:** the reference iPad Pro; turn on Screen Recording if the designer will review.
- **Loadout:** **Fire** (in hand) and **Water**. Swap with the round button next to Strike (current element large, next small).
- **Special enemies:** Small Swarm, Swarm Rusher and Lanes each send one Earth and one Air carrier (coloured ring). Defeating one leaves an orb for 30 s; **Replace** buttons appear while close.
- **Hold:** the **Hold** toolbar button switches Heavy / Repeat and restarts the setup.
- **Telemetry:** each run appends to `Documents/playtest_runs.txt`, including `hold=`, `swap_presses=` (attempts), `swaps=` (swaps that changed the element), `offers_taken=` and `offers_expired=`.

## What to tell the player
Swap with the round button. Strong enemies with a coloured ring leave an element behind; walk close to take it or ignore it. Do not explain combinations.

## Session (about 25 minutes)
1. **Practice (Sandbox, 3 min).** Swap, Strike and hold Strike with each element. Note anything confusing.
2. **Swapping under pressure (Swarm Rusher, then Dense; about 6 min).** Supported use, then handheld. Record mis-swaps, accidental casts, aiming and dodging trouble, and fatigue.
3. **Orbs (Small Swarm or Lanes, about 5 min).** Take one, ignore one. Record accidental replacements (including near the stacked Replace buttons), missed offers, unclear buttons and whether choosing mid-fight is comfortable. Check that the left thumb never triggers a button.
4. **Heavy versus Repeat (the same fixture twice, about 6 min).** Ask which felt better, and whether each element's heavy was worth holding for. In Repeat, a tap held about 130 ms or longer already gives two strikes: record unwanted double strikes separately from the preference.
5. **Alternation.** Watch whether swapping back and forth to reach a ready Control or Manipulate becomes the dominant way to play ([M6-D05](../design-decisions.md#m6-d05)).
6. **Environment (about 4 min).** In **Magic Lab**, note whether the water pool opens a useful route. Then use a fixture without a pool (Swarm Rusher) and note whether the pair is useful on its own. This also covers the open M5 environment item.
7. **Pause and cancel.** In Repeat mode while holding Strike, and while a finger rests on a Replace button, leave the app and return; also swipe Control Center down with a finger resting on Replace or Control. Nothing should fire or change.

## Record (in `docs/playtests/M6-checkpoint-<date>.md`)
- **Swapping:** mis-swaps and accidental casts, supported and handheld.
- **Orbs:** taken, ignored, mistaken, missed.
- **Hold:** preference and reasons.
- **Environment:** with and without the pool.
- **ADR 0009 outcomes, recorded independently:** experiment completed / partial / unrun; experience supported / inconclusive / missed; any owner exception.
- **Owner decision:** close M6, rework, or other.

## Known limits going in
- Placeholder visuals and no new sounds for swaps or orbs.
- All numbers are provisional, including the four heavies.
- A starting pair that already holds Earth or Air finds those orbs useless.
- No device comparison of pickup gestures ([ADR 0012](../decisions/0012-m6-pickup-comparison-exception.md)); two versus three elements was dropped ([M6-D01](../design-decisions.md#m6-d01)).
