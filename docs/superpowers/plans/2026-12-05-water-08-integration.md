# Water 08 integration: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the player's Water strike 1 → 2 → 3 shows the lab's Water 08 water in the real game, presentation only.

**Architecture:**
- The lab effect is copied unchanged apart from paths.
- A small overlay (`water_view.gd`) owns a transparent SubViewport whose top-down orthographic Camera3D follows the game's Camera2D.
- A pure driver (`water_chain.gd`) turns the player's snapshot record (action, tick in action, aim) into the effect's chain clock and `last` stage.

**Tech Stack:** Godot 4.7.2 GDScript (Mobile renderer), existing `Sim` bridge snapshot; no core change.

**Spec:** [design](../specs/2026-12-05-water-08-integration-design.md)

## Global Constraints

- No change to `crates/`, the pack or any gameplay value. State hashes are unchanged with the effect on or off.
- Lab source: `ElementWeaver-Visual-Experiment` at `28683b2`, `lab/spikes/water-05-rising-current-flight/{water_fx.gd, water.gdshader, floor.gdshader, noise.gdshaderinc}`, copied to `godot/vfx/water/`. Changes are limited to `res://` paths and shader fixes the Mobile renderer requires, each listed in the work note.
- Lab constants: `PX` 64, `CHAIN` [0, 14, 28], `finish()` [30, 46, 118]. `mirrored` stays false.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never merge.

## Review Focus

1. **Misalignment:** the water drawn away from where the 2D game shows the caster and the hit shapes, at other camera positions or zoom. Test: a 3D point at a game position projects to the same screen point as the 2D position.
2. **The chain ends some other way:** stopping after strike 1 or 2, cancelling into a dodge, death, or switching element. The effect must dissolve, never freeze or pop. Test: driver cases.
3. **Repeated combos:** effect nodes stay bounded. Test: 20 combos leave at most one live effect.
4. **Hitstop and frame-rate changes:** the clock follows action ticks, so it pauses with hitstop. Test: driver case with a repeated tick.
5. **Device performance:** `horde500_fw` with the effect on and off.

---

### Task 1: The effect in the game project

**Files:** create `godot/vfx/water/` (four copied files); create `godot/tests/water_vfx_test.gd`; modify `scripts/check.sh` (run the new test).

- [ ] **Write the failing test** `water_vfx_test.gd` (SceneTree script, prints `WATER VFX OK` or fails):
  - loads `res://vfx/water/water_fx.gd`;
  - for `last` in 1, 2, 3, instantiates it and calls `sample(t)` for t in `start()`..`finish()` at 0.5-tick steps with no script error;
  - checks `finish()` values are 30, 46, 118.
- [ ] Run `godot --headless --path godot -s res://tests/water_vfx_test.gd`. Expected: fails (missing file).
- [ ] **Copy** the four files and rewrite `HERE` and the shader include paths. Keep the `MIST` load optional, as it already is. Add a header line: `# Copied from ElementWeaver-Visual-Experiment 28683b2 (Water 08); paths only.`
- [ ] Run the test. Expected: `WATER VFX OK`. **Commit:** "Water 08 effect copied into the game (paths only)".

### Task 2: Overlay, driver and switch

**Files:** create `godot/vfx/water/water_chain.gd` (pure driver), `godot/vfx/water/water_view.gd` (overlay); modify `godot/main.gd` (create the overlay, feed it each frame, hide the `tide_crest` placeholder while the breaker shows, the switch); extend `godot/tests/water_vfx_test.gd`.

**Interfaces:**
- `water_chain.gd`: `func step(action_name: String, t_in_action: int, frac: float, aim: Vector2) -> Dictionary` returns:
  - `{active: bool, clock: float, last: int, aim: Vector2, started: bool}`;
  - `started` is true on the frame a new combo begins.
- `water_view.gd` (Node, owns SubViewport, Camera3D and at most one effect):
  - `func sync_camera(cam: Camera2D, viewport_size: Vector2)`;
  - `func show_chain(state: Dictionary, caster_pos: Vector2)`;
  - `func project(game_pos: Vector2) -> Vector2` (test helper: screen point of a game point through the 3D camera);
  - `var breaker_visible: bool`.
- Switch: `main.gd` `var water_vfx := true`, off with the user arg `--no-water-vfx`.

- [ ] **Write the failing tests** (in `water_vfx_test.gd`):
  - `chain`, full combo: strike 1 at t 0..17, strike 2 from strike-1 t 12, strike 3 from strike-2 t 12. The clock goes 0→12, then 14 + t, then 28 + t, never decreasing by more than 2 ticks. `last` stays 3.
  - `chain`, stop after 1: strike 1 runs t 0..17, then no action. `last` becomes 1, and the clock keeps rising to 30, then `active` is false.
  - `chain`, dodge cancel after 2: `last` 2, ends at 46.
  - `chain`, hitstop: the same t repeated for 5 frames keeps the clock fixed (plus at most `frac`).
  - `chain`, repeat: 20 full combos back to back give `started` 20 times. The view holds at most one effect node after each.
  - `view`, alignment: with Camera2D at (1200, 800), zoom 0.85 and a 1000×750 viewport, `project(p)` equals the 2D screen position of p within 1 px for four points.
- [ ] Run. Expected: fail.
- [ ] **Implement:**
  - The driver as specified in the design; frame fraction from the bridge clock.
  - The view: a SubViewport sized to the window, `transparent_bg`, with an orthographic Camera3D looking down -Y. Its size matches the visible world height / 64, and it is centred on the Camera2D position / 64. Composite it with a `TextureRect` on a CanvasLayer under the HUD layer. A WorldEnvironment with the lab's ambient values.
  - `main.gd` reads the player's int and float records each frame (`ints[o+6]` action, `ints[o+8]` t, `floats[f+8..9]` aim) and calls the driver and view.
- [ ] Run the test, `scripts/check.sh`, and a windowed Mac run of the main scene with a Water combo. Look at a capture and fix alignment if needed. **Commit:** "Water 08 in play: overlay, chain driver and switch".

### Task 3: Device check and records

**Files:** `scripts/bench-ios.sh` (optional extra app args); `godot/main.gd` (`QUICK_WORKLOADS` stays; the bench reads `--no-water-vfx`); `docs/bench/water-08.md`; `docs/work/0025-water-08-integration.md`; `docs/WORKLOG.md`; design status.

- [ ] `bench-ios.sh <udid> <secs> quick [extra args…]` passes extra args to the app. The quick list for this run is temporarily `horde500_fw` only (documented).
- [ ] Build and install. Run quick `horde500_fw` with the effect on, then with `--no-water-vfx`. Record both against M6 `horde500_fw`.
- [ ] Records: work note (what integration took, the shader changes, the limits), WORKLOG line, bench record. Push, open a PR. **Do not merge.**
