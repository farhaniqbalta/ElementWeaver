# Fusion VFX: Steam, Magma and Mud in the game (design)

Date: 2026-12-19. Status: proposed, awaiting owner approval.

## Intent

The game already fuses elements: Earth × Fire makes a magma seam, Fire × Water makes steam, and Earth × Water makes a mud trench. On screen they are still the plain 2D field placeholder. The owner had the lab build an effect for each and wants them in the game, **effects first**. Port each spike's effect as completely as it will go, and show it on the game's existing reactions now. Mechanic changes, such as a round magma pool the core can make, come later.

| Fusion | Lab spike | Status | Lab source |
|---|---|---|---|
| Magma | Fusion 01 Magma Seam | Approved 2026-12-18 (all four variants) | `lab/spikes/fusion-01-magma-seam/` |
| Steam | Fusion 02 Steam | Pending, after owner review 1 (see-through burst) | `lab/spikes/fusion-02-steam/` |
| Mud | Fusion 03 Mud Trench | Pending | `lab/spikes/fusion-03-mud-trench/` |

The rule is the owner's: take the approved spike, or the latest one where none is approved. The spikes are on the lab branch `origin/claude/brave-einstein-dm88aq`, not on the lab's `main`; port from that branch's head.

## Goals

- **Magma:** the moment of fusion; the lava river with crust rafts, bubbles, spatter, embers, smoke and glow for the seam's 7 s life; the cooling and fade; the Fire Vent eruption.
- **Steam:**
  - the moment of fusion and the cloud for its 8 s life;
  - the cloud follows the record when Water Draw moves it;
  - a Fire Vent sets off the see-through pressure burst (owner review 1), then the `wet_ground` residue;
  - the fade.
- **Mud:** the moment of fusion; the trench for its 6 s life, with the water draining into it; the drying and fade.
- **Either order:** both orders happen in play. Earth first is the fault, then the fire or water. Fire or water first is the patch or wake, then the fault, or for steam the other wave. Each effect opens from the point where the two touched.
- **Round variants:** Magma's and Mud's round pools are ported too. The core only makes lines today, so they stay dormant until a round source exists. They are chosen by the field's shape, and nothing extra is needed when one does.
- **Placeholders:** the 2D placeholder is hidden for these fields while the effects are on.
- **Budget:** under 2 ms of script time per frame for each fusion at its busiest, on the Mac. A short rendered check on the iPad comes at the end, per the project's bench rules.

## Non-goals

- **No mechanic changes:** no new reactions, shapes, sizes or lifetimes. Where the spike and the game differ, the game's numbers win, and the effect is drawn to the record.
- **No spike staging:** the caster, the fireball, the tide crest, the enemies and their burning or hops, the cameras and the stage are all dropped. The game already draws the Earth fault, the Fire heat patch and fire wave, the Water wake and tide crest, and its own hit reactions.
- **No full-screen post:** the spikes' warm wash, colour split and vignette are out; the game has no full-screen post pass. The camera shake uses the game's own shake (one impulse a frame, M6.4c).

## Anti-goals

- **Effects ahead of the game:** an effect that shows fusion before the core fuses, or keeps a lava river or cloud after its record is gone, apart from the short fade.
- **Hitch on first use:** each driver is added to the warm-up list, as for every other effect.

## Facts the design rests on (checked in the code)

- **Transform:** a reaction's `transform` keeps the field's id and changes its definition. A `fault_line` becomes a `magma_seam` or `mud_trench`; a wet field becomes `steam`. The record keeps its key, gets the new def, and its age restarts at 0. That is the fusion moment.
- **Contact point:** the other party is consumed on the same tick. It is the nearest record of the right kind (`hot` for magma, `wet` for mud and steam) that ends on that tick.
- **Vent:** a Vent consumes the field (end reason 3), deals its radial effect, and spawns any residue (`wet_ground` for steam). It arrives as a Manipulate event with the field's key and the verb, in `player.manips`, the way `fire_fx` already reads its own vents.
- **Draw:** Water Draw moves the steam field. The record's position moves, and the cloud follows it.
- **Record layout:** stride 14, `[index, gen, def, …, x, y, prev x, prev y, radius, remaining, age, …, angle, …]`. A line's length and width come from the pack's shape (280 × 44 for both seam and trench).

## Approaches

1. **One fusion driver in the shared overlay, with one effect per fusion (chosen).** It is driven by the live records like the ranged shots (`vfx/ranged/shots.gd`) and sits in `water_view`'s 3D overlay at 64 px a unit. It owns three effect scripts. The overlay counts it in its live count and the warm-up, and it lives while any of its fields do.
2. **Each fusion inside an element driver** (magma and mud in `earth_fx`, steam in `fire_fx` or Water). Dropped: it ties two elements' drivers together, and each fusion belongs to two elements equally.
3. **Baked flipbooks.** Dropped: the spikes are procedural, drawn to the record, and the steam must follow Draw.

## The design

- **`godot/vfx/fusion/fusion_fx.gd`:** the driver.
  - Each frame it reads the records and keeps one effect per field key.
  - A new fusion is the first record seen with a fusion def. It is born at age 0 when it transformed, or found mid-life after a restart.
  - Each effect is given the record (position, angle, age, remaining), the contact point, and any vent.
  - Effects advance on game ticks, so a pause holds them.
  - When a record goes, its effect plays its ending (fade, or the vent's eruption or burst) and then frees.
- **`magma.gd`, `steam.gd`, `mud.gd`:** ported from `magma_fx.gd`, `steam_fx.gd` and `mud_fx.gd`, with the staging cut out.
  - The spikes' `sample(t)` with clip ticks becomes "the field's age and the effect's own clock".
  - The spikes' fixed seam position becomes the record's position and angle.
  - The heat or water spreading from the touch uses the contact point.
- **Shaders:** copied with their lab headers kept and a line naming the source: `seam_floor`, `lava`, `glow`, `ember`, `steam`, `steam_floor`, `mud`, `trench_floor`, and the Water 08 skin via the game's existing `vfx/water` files rather than new copies.
  - Stone slabs use the game's existing Earth rock shader and Cataclysm palette.
- **Ground:** floor drawing goes in the overlay's ground layer, under the pawns, as the Water floor does.
- **Hand-over from the precursors:** when a `fault_line` transforms, Earth's fault effect ends at once. The fusion draws its own slabs, which tip and sink as rafts. The consumed fire or water ends as it already does.
- **`main.gd`:** `magma_seam`, `steam`, `mud_trench` and `wet_ground` join the hidden-placeholder lists while the effects are on. They follow the Earth, Fire and Water effect switches: a fusion shows if either of its elements' effects is on.
- **Shake:** the fusion, the eruption and the pressure burst each send one shake impulse through the game's existing shake.

## Tests

- **Headless, synthetic records (like `ranged_vfx_test`), per fusion:**
  - a transform starts the effect at the record;
  - the river, cloud or trench spans the record's shape;
  - a Draw moves the steam with its record;
  - a Vent plays the eruption or burst, then the steam's residue;
  - a pause holds it;
  - when the record goes, it fades and is gone;
  - nothing is left after `reset`.
- **In the real scene (a main test):** Earth Fault plus a Fire heat patch makes a seam, and the magma effect draws while the placeholder is hidden. The same for mud and steam.
- **Contact sheets in the game,** for the owner. Script time per frame per fusion.

## Left to the builder

- Which parts of each spike's script are effect and which are staging. Cut the staging; keep every part of the effect.
- The exact record offsets for a line's half-length and width, if the record carries them; otherwise the pack's shape.
- Splitting large spike scripts into a few files if that keeps each under about 600 lines.

## Delivery

- **Branch:** `m6.4f-fusion-vfx`, from `m6.4` (this is my call on the name). Push and PR only when asked.
- **Docs:** a work record and a WORKLOG line.
