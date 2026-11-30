# M5 exit: elemental identity check (protocol)

**Status:** ready; **not run yet.** This is the M5 gameplay exit evidence: "demonstrate distinct elemental tactics under consistent controls, legibility and deliberate reproduction of a spatial reaction using placeholders" ([M5 spec](../milestones/M5-elements-reactions.md)). Participants: the owner, with designer review of a recording (5A). Visual quality is **not** judged on placeholders.

## Setup
- Release `--dev` build.
- Fixture: **Sandbox** (which includes the pool), then **Magic Lab** (bulwarks, swarm, spitters).
- **Pair** button: cycles the six pairs. **Select:** S1/S2. **Shake:** comfort setting.
- Telemetry includes `pair=`, `select=` and `reactions=`.

## Per element: tell the player only the slot meanings
| | Strike | Control | Manipulate (acts on…) |
| --- | --- | --- | --- |
| Fire | walking flame fan | heat patch | something **hot** near the aim, bursts it |
| Water | narrow shoving jet | wake lane | something **wet** near the aim, moves it to the aim spot |
| Earth | a rupture rolling out along your aim, then an eruption at a distance | ground shock around you | the **ground** along the aim: a rupture |
| Air | a sweeping gust, then a travelling pressure wave | crosswind lane | **moving things** in front of you: throws them along the aim, turning enemy bolts |

## Session (about 25 minutes)
1. **Each pair, about 3 minutes** (Fire/Water, Fire/Earth, Fire/Air, Water/Earth, Water/Air, Earth/Air). Observe unprompted:
   - Fire/Water: Steam → Draw → Vent.
   - Fire/Earth: rupture through fire → magma seam.
   - Fire/Air: carried fire front.
   - Water/Earth: mud trench.
   - Water/Air: carried wave shove.
   - Earth/Air: rupture scatter then crosswind herd.
   - Any pair near spitters: turning bolts with Air.
2. **Pool (Sandbox):** fire at the pool's edge; Water Draw out of the pool.
3. **Bending check ([R51-C01](../design-decisions.md#r51-c01)):** about 2 minutes per element, Strike only (no Control or Manipulate). Ask:
   - Does it feel like commanding the element, or firing ammunition?
   - Is the reach meaningful?
   - Do the two combo stages flow?
   - Can you move while casting?
   - Can you predict where it lands?
   - Is Strike alone satisfying?

   Fire/Water strikes are the unchanged M5a versions (refinements are proposed, not built). Compare them with the Earth/Air ones, and judge motion and geometry, not the placeholder look.
4. **Debrief:**
   - How does each element feel different? Which pair was most fun, and which felt weak?
   - Did Steam feel like the only answer?
   - Was anything unreadable?
   - S1 vs S2?

## Record (`docs/playtests/M5-exit-<date>.md`)
- Per pair: the opportunity found unaided / with a hint / not found; reproduced or not.
- Identity in the player's words; weak or dominant pairs; Steam dominance.
- Readability issues; S1/S2 preference.
- ADR 0009 outcomes (experiment / experience / exception), then the owner's decision on M5 closure.
