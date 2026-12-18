# Fusion VFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Put the lab's Magma Seam, Steam and Mud Trench effects on the game's `magma_seam`, `steam` and `mud_trench` fields, driven by the live records.

**Architecture:** One driver, `vfx/fusion/fusion_fx.gd`, lives in `water_view`'s 3D overlay (64 px per unit). Each frame it reads the field records and keeps one effect node per fused field. It tells each effect where the fusion touched, the order, any Vent, and when the record ends. Each effect is its spike's script with the staging cut out. Its clip timeline is re-anchored on the field's age, and it is placed on the record's position and angle.

**Tech Stack:** Godot 4.7.2 GDScript and spatial shaders. No core changes.

**Spec:** `docs/superpowers/specs/2026-12-19-fusion-vfx-design.md`

**Source:** the lab branch `origin/claude/brave-einstein-dm88aq`, directories:
- `lab/spikes/fusion-01-magma-seam/`
- `lab/spikes/fusion-02-steam/`
- `lab/spikes/fusion-03-mud-trench/`

Extract them with `git show <branch>:<path>`.

## Global Constraints

- **Game numbers win:** the game's numbers, not the spikes', from `packs/gameplay/elemental/pack.json`:
  - magma_seam: line 280 × 44, 420 ticks.
  - steam: circle 72, 480 ticks; vent radius 140 with residue `wet_ground` (circle 84, 300 ticks).
  - mud_trench: line 280 × 44, 360 ticks.
- **Field record:** stride 14, `[index, gen, def, team, x, y, prev x, prev y, extent, remaining, age, drawn, angle, width]`.
  - `extent` is the half-length for a line and the radius for a circle.
  - `width` is 0 for a circle.
  - A line is centred on (x, y) along `angle`.
- **Transform:** a transform keeps the key, changes `def` and restarts `age` at 0. Earth already drops its fault effect on a def change (`earth_fx.gd`: "a transform keeps the id").
- **Vent:** reaches the effects as `player.manips` entries `{verb: 0 (VERB_VENT), source: key, pos}`. The vented field ends with reason 3 (consumed).
- **Time:** effects advance on game ticks plus the frame fraction; a pause holds them.
- **Budget:** under 2 ms of script time per frame per fusion at its busiest (Mac).
- **Lab shaders:** keep each lab shader header, plus a line naming its source.
- **Shared files:** reuse the game's `vfx/water/water.gdshader` and `noise.gdshaderinc`, and Earth's rock shader, instead of copies.
- **Process:** commit per task with the session trailer. No push or PR without the owner.

## Review Focus

1. **Restart mid-life:** the driver first sees a fused field already at age > 0 (game restart, overlay enabled late). It should start mid-life with no fusion flash and no crash. Test in Task 1.
2. **Two fusions in the same frame:** two fusions start close together, each with its own partner. Each should get its own contact point, never one shared. Test in Task 1.
3. **A wet_ground with no steam effect:** for example, after a `reset`. It must not leave a stray effect or crash. Test in Task 3.
4. **Steam moving fast:** Water Draw at 240 px/s. The cloud should stay on the record each frame, without lagging a tick behind. Test in Task 3.
5. **Ordinary ends:** a Vent on magma or steam ends the field. A seam or trench ending at its lifetime must not play an eruption. Test in Task 1 (driver) and Tasks 2–4.

---

### Task 1: The fusion driver and the effect interface

**Files:**
- Create: `godot/vfx/fusion/fusion_effect.gd` (base class, no visuals)
- Create: `godot/vfx/fusion/fusion_fx.gd`
- Test: `godot/tests/fusion_vfx_test.gd` (headless, synthetic records, like `tests/ranged_vfx_test.gd`)

**Interfaces:**
- Produces, `fusion_effect.gd` (extends Node3D, 1 unit = 64 px):
  - `func begin(at: Vector2, angle: float, line: bool, extent: float, width: float, contact: Vector2, other_first: bool, before: float, age: float) -> void`
    - `at` and `contact` are in px.
    - `before` is the partner field's age at the fusion: how long the fault, patch or wake had been there.
    - `age` is the fused field's age when first seen (0 at a live fusion).
  - `func follow(at: Vector2, age: float) -> void`: every frame while the record lives; age carries the frame fraction.
  - `func vent(age: float) -> void`: once, when a Vent names this field.
  - `func end(age: float) -> void`: once, when the record is gone.
  - `func residue(age: float, remaining: float) -> void`: steam only; the vent's `wet_ground` record each frame.
  - `func finished() -> bool`: its ending has played out; the driver frees it.
  - `func cost() -> int`: µs its last frame took.
- Produces, `fusion_fx.gd` (extends Node3D):
  - `update(records: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float) -> void`
  - `count() -> int`
  - `dissipating() -> int`
  - `reset() -> void`
  - `var shake := 0.0`: accumulated impulses; main drains it.
  - `const EFFECTS := {"magma_seam": ..., "steam": ..., "mud_trench": ...}`: preloads, filled in by Tasks 2–4. Until then each points at `fusion_effect.gd`.

- [ ] **Step 1: Write the failing test `fusion_vfx_test.gd` `_check_driver()`** with a recording stub effect: a script that extends `fusion_effect.gd` and logs each call. Point the driver's effect table at the stub through a test-only `effects` dictionary var the driver reads (default: `EFFECTS`). Assertions:
  - **Line fusion:** a `fault_line` record (key A, line, extent 140, width 40, angle 0.3) is live for 20 ticks. A `heat_patch` record (key B) at a point 30 px off the line's middle is live too. Then, on one tick, A's def becomes `magma_seam` with age 0 and B is gone.
    - `begin` is called once with `line == true`, `extent == 140` and `width == 44` (taken from the new record).
    - `contact` is B's last position projected onto the line: distance under 0.5 px from the line, and under 1 px along it from B's projection.
    - `other_first == (B's age > A's age)` at the fusion.
    - `before ==` B's last age.
  - **Steam:** B2 (`wake`, circle) becomes `steam`, and a `heat_patch` C vanishes. `begin` is called with `line == false` and `contact ==` C's last position.
  - **Draw:** moving the steam record by 4 px a tick calls `follow` with `prev.lerp(pos, frac)`, within 0.01 px.
  - **Vent:** a `player.manips` entry `{verb: 0, source: steam key}` calls `vent(age)` once. The record then disappearing calls `end`. A record disappearing with no manip calls only `end`, never `vent`.
  - **Residue:** a `wet_ground` record that appears within 4 px of a vented steam's last position calls that effect's `residue(age, remaining)`.
  - **Mid-life start:** a fused record first seen at age 200 calls `begin(..., age = 200)` with `contact == at`.
  - **Two at once:** two fusions on the same tick, 300 px apart, each with its own vanishing partner, get their own partner's contact.
  - **Lifecycle:** `count()` counts live effects plus finishing ones. `finished()` true frees the effect on the next update. `reset()` frees everything.
  - **Done counter:** a `done` counter as in `ranged_vfx_test.gd`; print `FUSION VFX OK`.
- [ ] **Step 2: Run it and watch it fail**
  Run: `perl -e 'alarm 100; exec @ARGV' /Applications/Godot.app/Contents/MacOS/Godot --headless --path godot -s res://tests/fusion_vfx_test.gd`
  Expected: a load failure, since `fusion_fx.gd` doesn't exist yet.
- [ ] **Step 3: Implement `fusion_effect.gd` and `fusion_fx.gd`**
  - **Partner matching:** remember last frame's records by key (def, pos, age, extent, width). A partner is a key seen last frame and gone now, not itself fused, and nearest to the fused field. Each partner is used once.
  - **Order:** `other_first` compares the partner's last age with the same key's last age under its old def. If the old def was never seen, it is false.
  - **Interpolation:** effects get `prev.lerp(pos, frac)` and `age + frac`.
- [ ] **Step 4: Run it; expect `FUSION VFX OK`.**
- [ ] **Step 5: Commit** "M6.4f: fusion driver (records → one effect per fused field)".

### Task 2: Magma (Fusion 01)

**Files:**
- Create: `godot/vfx/fusion/magma.gd` (extends `fusion_effect.gd`)
- Create: `godot/vfx/fusion/seam_floor.gdshader`, `lava.gdshader`, `glow.gdshader`, `ember.gdshader` (lab copies; `ember` may be the game's Fire ember if identical)
- Modify: `godot/vfx/fusion/fusion_fx.gd` (`EFFECTS.magma_seam`)
- Test: `godot/tests/fusion_vfx_test.gd` (`_check_magma()`)

**Interfaces:**
- Consumes: the Task 1 interface.
- Produces: `magma.gd` with the spike's drawing functions.

- [ ] **Step 1: Write `_check_magma()`** on the real `magma.gd`, with `begin` at a line (extent 140, angle 0.3), then `follow` from age 0 to 420 and `end(420)`. Assertions:
  - At age 40 the floor material's `open` reaches past both ends of the seam: the heat has run its length.
  - At age 200, live parts exist (rafts, embers, glows), all within the seam's rotated box plus 1.5 units.
  - A pause (same age twice) leaves every part's transform unchanged.
  - `vent(250)` makes the fountain parts appear within 2.03 units (VENT_R) of the vent point. A run with no vent shows none.
  - After `end`, `finished()` becomes true within COOL + FADE ticks (90 + 30). Once finished, no parts are visible.
  - With `line == false` (round, extent 64 = POOL_R 1 m), parts stay within 1.6 units of the centre.
- [ ] **Step 2: Run it and watch it fail.**
- [ ] **Step 3: Port `magma_fx.gd` into `magma.gd`.**
  - **Keep:** the ground (`_draw_floor`), slabs (`_plan_blocks`, `_draw_blocks`), lava, bubbles, embers, smoke, the vent eruption (`_sample_vent`), cooling and the lights. For fire first, keep the patch's swallowing: `_sample_patch` from IGNITE on.
  - **Cut:** the fireball (`_sample_fire`), the enemies, the body, the cameras, `post`, `warp` and `stage`.
  - **Timeline:**
    - The spike's clip tick is `t = IGNITE + age`, with `IGNITE` the spike's own value.
    - `FAULT = IGNITE - before`.
    - `VENT = IGNITE + vent age` (set by `vent`), otherwise INF.
    - `END_SEAM = IGNITE + end age` (set by `end`, which starts the spike's COOL/FADE).
  - **Placement:** the node sits on the record. The spike's seam runs from X0 to X1 along +X, so the node transform is `frame(at, angle)` translated by `-(X0 + LENGTH / 2)` along x. LENGTH and HALF come from `extent` and `width`. `CONTACT` is the contact's position along the seam in spike x. `VENT_X` is the vent's position projected onto the seam.
  - **Shake:** each shake impulse the spike's `shake()` starts (fusion, vent) adds to the driver's `shake` through a signal or a parent call. Use 0.5 for the fusion and 0.8 for the vent, to match the strength of the game's finisher hits.
- [ ] **Step 4: Run it; expect PASS.** Then do a windowed capture: an Earth Fault plus a Fire heat patch in the sandbox, via a scratch script modelled on the ranged capture. Look at it.
- [ ] **Step 5: Commit** "M6.4f: Magma Seam (Fusion 01) on magma_seam".

### Task 3: Steam (Fusion 02)

**Files:**
- Create: `godot/vfx/fusion/steam.gd`, `steam.gdshader`, `steam_floor.gdshader`
- Modify: `fusion_fx.gd` (`EFFECTS.steam`)
- Test: `_check_steam()`

- [ ] **Step 1: Write `_check_steam()`.** Assertions:
  - The cloud's puffs centre within 0.2 units of the record for ages 0–480.
  - While `follow` moves 240 px/s (4 px a tick), the cloud's centre stays within 0.2 units of the given position, the same frame.
  - `vent(200)` shows the see-through burst, its ring growing to 2.19 units (VENT_R).
  - Then `residue(age, remaining)` from 0 to 300 draws the wet ground, which fades as `remaining` reaches 0. After that, `finished()` is true.
  - **Review Focus 3:** a `wet_ground` with no steam effect, in the driver test, creates nothing and does not crash.
  - Ending at age 480 with no vent fades out with no burst parts.
- [ ] **Step 2: Fail.** **Step 3: Port `steam_fx.gd`.**
  - **Keep:** the cloud, hiss, vent burst and floor; for fire first or water first, keep whatever the spike draws after the fusion.
  - **Cut:** the fire wave, tide crest, patch and wake staging before the fusion, the enemies, body and cameras.
  - **Draw:** the cloud follows the record, replacing the spike's SRC → DEST flight.
  - **Burst:** use owner review 1's see-through values, which are in the branch head.
- [ ] **Step 4: Pass; capture** (a Water wake plus a Fire heat patch, then Draw, then Vent). **Step 5: Commit** "M6.4f: Steam (Fusion 02) on steam".

### Task 4: Mud (Fusion 03)

**Files:**
- Create: `godot/vfx/fusion/mud.gd`, `mud.gdshader`, `trench_floor.gdshader`
- Modify: `fusion_fx.gd` (`EFFECTS.mud_trench`)
- Test: `_check_mud()`

- [ ] **Step 1: Write `_check_mud()`**, as for magma, with no vent:
  - the trench spans the record;
  - a pause holds it;
  - it dries and finishes within the spike's own drying ticks after `end(360)`;
  - the round variant stays within its radius.
- [ ] **Step 2: Fail. Step 3: Port `mud_fx.gd`.** Same cuts and timeline as Task 2. The tide crest staging is cut; the water draining into the crack from the contact is kept.
- [ ] **Step 4: Pass; capture** (Earth Fault plus a Water wake). **Step 5: Commit** "M6.4f: Mud Trench (Fusion 03) on mud_trench".

### Task 5: Wiring into the game

**Files:**
- Modify: `godot/vfx/water/water_view.gd`
  - create a `fusion` driver with the first frame;
  - add it to `WARM_UP` (each effect script) and to the live, dissipating and `reset` counts;
  - put the floor layers in GROUND, as water_shots does.
- Modify: `godot/main.gd`
  - the placeholder lists: `magma_seam` joins EARTH and FIRE, `mud_trench` joins EARTH and WATER, `steam` and `wet_ground` join WATER and FIRE;
  - hide while either element's effects are on;
  - after the overlay updates, `feedback.trauma = minf(1.0, feedback.trauma + fusion.shake * feedback.shake_scale)`, then zero `shake`.
- Modify: `godot/tests/warm_up_test.gd` (ignore the overlay's own fusion driver, as with `water_shots`).
- Modify: `scripts/check.sh` (add `fusion_vfx_test`).
- Test: `godot/tests/fusion_main_test.gd`, the real scene with dev commands. Pattern: `ranged_main_test.gd`.

- [ ] **Step 1: Write `fusion_main_test.gd`.** Make each fusion through real play:
  - **Magma:** the player holds Fire and Earth (`set_player_elements`). Fire strike 3 leaves a heat patch; then Earth Fault through it (the slot press with aim).
  - **Mud:** Water strike 3's wake, then Earth Fault.
  - **Steam:** Fire's heat patch, then Water strike 3 onto it.

  For each, assert the driver has one effect whose kind matches, and the field's 2D placeholder alpha is 0.

  The bridge has no field-spawn dev command (`debug_spawn` makes entities only), and none is added: no core changes. Drive the real actions through `_tap` and `_touch`, as `ranged_main_test.gd` does. If a fusion can't be made within 600 frames, record a ruling, and check that fusion's wiring by running the driver on a recorded snapshot from the real scene.
- [ ] **Step 2: Fail. Step 3: Wire it. Step 4:** Run `fusion_main_test`, `warm_up_test`, `fusion_vfx_test` and the element VFX tests touched (`earth_vfx_test`, `fire_vfx_test`, `water_vfx_test`). All OK.
- [ ] **Step 5: Commit** "M6.4f: fusion effects in the game".

### Task 6: Budget, pictures and records

- [ ] **Step 1:** Measure the script time per frame of each fusion at its busiest (the vent, the fusion moment) in the real scene, from each effect's `cost()`. Record the mean, p95 and max. Anything over 2 ms is fixed or reported with the reason.
- [ ] **Step 2:** Contact sheets of all three in the game, saved as `docs/work/0043-*.png`.
- [ ] **Step 3:** Write the work record `docs/work/0043-m6.4f-fusion-vfx.md` and add a WORKLOG line. Commit "M6.4f: work record for the fusion VFX".
