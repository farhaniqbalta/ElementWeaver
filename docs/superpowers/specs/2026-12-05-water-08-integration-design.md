# Water 08 integration: first lab effect in the game

**Status:** approved by the owner, 2026-12-05; built ([work/0025](../../work/0025-water-vfx-integration.md)). Short design (one effect, presentation only). Benchmark deferred by the owner (later, with all VFX).

## Intent

Bring the owner-approved Water basic attack look, **Water 08 "Basic attack combo, flying"** ([lab guide](../../../../ElementWeaver-Visual-Experiment/docs/spikes/water-08-basic-combo-flight.md), lab repo `ElementWeaver-Visual-Experiment` at `28683b2`), into the real game. Two reasons: to learn whether lab effects can be integrated easily (the first such trial), and to see it in real play on the iPad against the pre-VFX baseline ([bench/m6.1b-moves](../../bench/m6.1b-moves.md)).

## Goals, non-goals, anti-goals

- **Goals:**
  - The player's Water strike 1 → 2 → 3 shows the Water 08 water, driven by the strikes that actually run.
  - The water dissolves cleanly when the chain stops early.
  - An on/off switch for comparison.
  - Device performance measured.
- **Non-goals:**
  - Other Water moves (Rising Spring, Draw and the ultimate are Pending in the lab).
  - Enemy effects and other elements.
  - Art changes to the effect.
  - Production asset pipeline.
- **Anti-goals:**
  - Any change to gameplay: hit shapes, timing, damage, data, determinism or replay.
  - A rewrite of the lab effect, which would no longer test easy integration.
  - A frame-rate regression the owner would notice.

## Approaches

1. **3D effect in a transparent viewport over the 2D game (chosen).** The technique proven by the lab's `hybrid_view.gd`: a SubViewport with an orthographic Camera3D that follows the game's Camera2D, composited over the world.
2. **Redraw the water in 2D:** rejected. It would rewrite the effect, which defeats the integration test.
3. **Move the game to 3D:** rejected. Far larger than one effect.

## Design

- **Source:** Water 08 is `water_fx.gd` from `lab/spikes/water-05-rising-current-flight/` (shared by spikes 05–08), with `water.gdshader`, `floor.gdshader` and `noise.gdshaderinc`. These are copied to `godot/vfx/water/` with only their `res://` paths changed. The source commit is recorded in a header line. The optional mist texture (an Air spike asset) is left out; the effect already treats it as optional.
- **Coordinates:**
  - Lab units are 64 px (`PX`), +X along the aim, +Z to the caster's right, Y up.
  - The game is top-down 2D with y down, so a game point (x, y) maps to 3D (x / 64, 0, y / 64). The aim angle a gives a node rotation of −a about Y, and the caster's right then matches the game's.
  - `mirrored` stays off: the game's W02 sweep is −120°, which the unmirrored choreography already matches.
- **Camera:** an orthographic Camera3D looking straight down, centred and scaled to match the game's Camera2D every frame, so the water lines up with hit shapes. The lab's −34° tilted view cannot match a 2D top-down world, so height reads less here; the effect's contact shadow carries it. This is a known limitation.
- **Driving:**
  - Every frame, the player's snapshot record gives its current action, the tick within it and its aim.
  - For `water_strike_n`, the chain clock is `CHAIN[n−1]` + tick in action, plus the frame's fraction of a tick. While waiting in a cancel window, the clock holds at the next stage's start.
  - The effect starts on Water strike 1, with `last = 3` while the chain can continue.
  - When the player's action is no longer the expected Water strike (the chain stopped, or cancelled into a dodge), `last` becomes the last stage that ran. The clock then runs on until `finish()`, so the water dissolves the lab's way.
  - Position follows the caster; the aim is taken when each strike starts.
- **Layering:** the effect draws above the world and below the HUD. The placeholder drawing of `tide_crest` is hidden while the effect's breaker is visible. The real field still exists and acts.
- **Switch:** an on/off setting (default on), also off in headless tests that don't need it.
- **Renderer:** the lab runs on Compatibility, the game on Mobile. Any shader change needed for Mobile is listed in the work note.

## Testing

- **Mac:**
  - A headless check that the effect scene loads and samples ticks 0–118.
  - The main scene's smoke tests still pass.
  - A short capture of the combo in play for the owner.
- **iPad:**
  - Install and play.
  - Quick-mode benchmark of `horde500_fw` (strikes include the Water combo) with the effect on and off, compared with the [M6 run](../../bench/m6.md).

## Left to the builder

File and node names, the exact frame-fraction interpolation, how the hold in a cancel window looks, and where the switch lives.
