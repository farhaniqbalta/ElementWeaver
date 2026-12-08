# Earth VFX integration — design

**Status:** approved by the owner and implemented (2026-12-05); see [work/0026](../../work/0026-earth-vfx-integration.md). Branch `vfx-earth`, stacked on `vfx-water-08` (PR #22).

## Intent

Put the Earth lab effects into the real game the same way Water went in: drawn over the 2D game by the existing 3D overlay, driven by the live game state, switchable for comparison. The owner chose **all six** Earth effects: the four approved and the two pending.

| Move | Lab effect (ElementWeaver-Visual-Experiment `28683b2`) | Lab status | Driven by |
|---|---|---|---|
| Basic combo E01→E02→E03 | Earth 10 (Stone Fist 07, Mountain Sweep 08, Tectonic Overturn 09) | Approved | the player's `earth_strike_1/2/3` actions |
| E04 Stone Bastion | Earth 11 | Approved | each `stone_bastion` field |
| E05 Fault | Earth 12 | Approved | each `fault_line` field from the player's `earth_fault` |
| E06 Cataclysm | Earth 06 | Approved | each `cataclysm` field |
| EH01 Monument Drive | Earth 15 | Pending | the player's `earth_strike_heavy`, then the `monument` / `monument_wall` field |
| ED01 Seismic Leap | Earth 16 | Pending | the player's `earth_dodge` |

**Goals:** every Earth move above shows its lab effect where and when the game acts; the effects follow game time (pause and hitstop freeze them); a world change clears them; the `--no-earth-vfx` switch shows the old 2D shapes.

**Non-goals:** no gameplay, pack or core change; no new lab art (Earth 14's stone material stays pending); no device benchmark (owner: performance later, with full VFX); no lift of the 2D player during the leap.

**Anti-goals:** an effect that lands somewhere other than where the game hits; effects that keep animating through pause or hitstop; a second 3D overlay.

## Approach

One sensible route, the one Water took: copy the lab scripts into `godot/vfx/earth/` (with the CC0 boulder parts and their licence), add one Earth driver node to the existing overlay viewport (`water_view`), and feed it from `main.gd` each frame with the snapshot records already read for Water. Alternatives dropped: a separate Earth overlay (a second full-screen render for no gain) and the earlier `m6.5-earth-vfx-trial` code (older, superseded spikes, branch marked not for merge).

## How each effect fits the game

**Scale.** The lab draws Earth 07–12, 15 and 16 at 40 px per unit and Earth 06 at 64 px; the overlay is 64 px per unit, so the 40-px effects are scaled by 0.625 at their root. The lab's aim is local −Z; the root is turned to the game's aim or field angle.

**Clock.** The lab effects advance their own age each frame. In the game their own processing is off and the driver advances each one to its game-derived age every frame, so pause and hitstop hold them. Particle bursts inside them stay fire-and-forget (they finish in real time).

**Basic combo.** Each strike's effect starts when its action starts, at the player, turned to the action's aim. The lab beats are slower than the game's hits (Earth 10 says its cue ticks are not gameplay truth), so each strike's lab time is mapped onto game ticks by a few key beats, piecewise linear, then 1:1:

| Strike | Lab beat → game tick | Geometry from the hitbox |
|---|---|---|
| E01 Stone Fist | start 0 → 0; contact 32 → 13 (end of the 40→220 px travel) | origin 40 px, endpoint 220 px along the aim |
| E02 Mountain Sweep | start 0 → 0; slide start 10 → 9; slide end 56 → 14 | lane at the arc's middle radius (130 px), slide across its 90° sweep |
| E03 Tectonic Overturn | start 0 → 0; punch 12 → 9; last plate 42 → 14 | plates from 50 px, spread to the 230 px reach |

A strike that is cancelled or replaced keeps playing out (its rock is already thrown); a new strike adds its own effect.

**E04 Stone Bastion.** One wall per `stone_bastion` field, centred on it, along its angle. Lab age = field age + 10 (the lab fractures 10 ticks before the rise, which is when the field appears). The lab's 150-tick expiry is the field's 150-tick lifetime; if the field ends early the wall jumps to its collapse.

**E05 Fault.** One Fault per `earth_fault` cast: the `fault_line` at the rupture's centre (20 + 140 px along the aim). The game field lives 45 ticks; the lab terrain stands to 135. The terrain stands while the field lives, then the lab age jumps to its 135-tick expiry and the sink plays out. Fault lines emitted by Cataclysm are not E05 (Cataclysm draws its own).

**E06 Cataclysm.** One Earth 06 per `cataclysm` field, at the field, turned to its angle. The lab's real-time tween is replaced by the field's age: eruption k appears when the field age passes 1 + 18k, at the pack point k (the lab already uses the pack's ten points).

**EH01 Monument Drive.** The lab effect has a driver API. `cast(spawn, aim)` when the heavy starts (60 px ahead of the player); `travel(pos)` each tick while the `monument` field moves; `settled(pos)` when it becomes `monument_wall` (the core respawns it in the same slot, next generation, so the wall takes over the stone); `expired()` when the field ends; `advance(ticks)` every frame. `crush` is not driven (no per-body event is read). Positions convert from 64-px game space to the lab's 40-px units inside the 0.625-scaled root.

**ED01 Seismic Leap.** Same kind of API: `leap_start(pos, dir)` at dodge tick 0, `rider(pos, k)` each leap tick, `land(pos, 70)` at tick 9, `advance(ticks)` every frame.

**2D shapes.** With Earth VFX on, the placeholder shapes of `stone_bastion`, `fault_line`, `cataclysm`, `crater`, `monument` and `monument_wall` are hidden, as Water does for its fields. Earth strike arcs keep their 2D telegraph.

## Testing

Headless tests in the style of `water_vfx_test.gd`: placement and turn for each move, the clock mapping (a beat lands on its game tick), pause and hitstop hold, the field lifecycles (early end, transform, free), Cataclysm eruption ticks, and a world change clearing everything. Mac captures of each move for the owner's visual check. `scripts/check.sh` stays green.

## Left to the builder

Exact node layout inside the driver; how the lab scripts are adapted (minimal edits, noted per file); capture scripts.

## Calls I made (owner may correct)

- Stacked on the unmerged Water branch, sharing its overlay.
- The combo's lab lead-ins are compressed onto the game's windups (fast rock, fast slide) rather than delaying the visuals behind the hits.
- Cataclysm and the leap's particle bursts finish in real time even during pause.
- Monument `crush` beats and the player's visual lift are skipped.
- Lighting stays the Water overlay's; Earth may need its own tuning after review.
