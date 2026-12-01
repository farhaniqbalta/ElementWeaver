# 0012 — M6 pickup gesture: owner choice without a device comparison

**Status:** adopted 2026-12-01 (owner: "yes skip it and put it in ADR"). An exception under [ADR 0009](0009-gameplay-quality-gates.md) and [DR-D03](../design-decisions.md#dr-d03).

## Context
The [M6 milestone](../milestones/M6-loadout.md) asks to compare deliberate offers with other eligible pickup gestures before deciding the pickup and replacement UI. During the M6 design conversation the owner chose from written options: an orb on the ground that shows **Replace** buttons when the player is close, over a card on kill or an orb that pauses combat.

## Decision
Build the orb with buttons. Skip the device comparison of pickup gestures.

- **Original gate result:** required experiment **unrun**. Experience: no observations.
- **Scope of the exception:** this comparison only. The M6 iPad playtest, automated acquisition tests, benchmark rerun and engineering gates still apply.
- **Risks:** choosing while dodging may cause missed or mistaken replacements, and an untried gesture could have worked better.

## Follow-up (proposed, not owner-stated)
The M6 playtest records mistaken and missed offers. **Retest trigger:** those observations, or an offer-related problem in the M6.5 study.
