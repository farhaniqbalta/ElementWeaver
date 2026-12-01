# Earth VFX Integration Trial Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Play the Earth 05 strike and Earth 06 Cataclysm spikes in the real game, off by default, and report how easy it was.

**Architecture:** A `Node2D` (`earth_layer.gd`) owns a transparent 3D `SubViewport` and shows its texture as a child sprite behind `main`'s own drawing. It reads the same events and snapshot buffers as `feedback.gd`, creating strike beats from `action_started` and eruptions from `crater` field spawns. No Rust change.

**Tech Stack:** Godot 4.7.2 (Mobile renderer), GDScript, existing GDExtension bridge.

**Spec:** [design](../specs/2026-12-02-earth-vfx-trial-design.md)

## Global Constraints

- No change under `crates/` or `packs/`. No change to the experiment repo `../ElementWeaver-Visual-Experiment`.
- Off by default, not saved; available only when `sim.has_debug_commands()`. Off creates no 3D nodes.
- 64 game pixels = 1 unit. Game `(x, y)` → 3D `(x/64, 0, y/64)`. Spike local −Z is forward. Camera pitch 54° below horizontal, no yaw.
- Copied assets live only in `godot/vfx/earth/`, with `LICENSE.txt` (CC0) and `PROVENANCE.md` (source path + SHA-256 per copied file).
- Every copied material is unshaded: add no light and no environment.
- Every edit to a copied file is listed in `PROVENANCE.md` as `path`, `rewritten` or `unchanged`; the report is built from that list.
- Tests run in the dev build: `scripts/build-bridge.sh macos --dev`, then `/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --fixed-fps 60 -s res://tests/earth_vfx_test.gd`; expected last line `EARTH VFX OK`.
- Tests follow `godot/tests/pad_test.gd`: `ok` / `finished` counters, so a script error cannot pass silently.
- Commit messages end with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`. No push or merge without the owner.

## Review Focus

- Other window sizes and aspect ratios (iPad vs Mac): ground still lines up (Task 1).
- Camera shake offset and clamping at the map edge: ground still lines up (Task 1).
- Caster dies or the strike is interrupted mid-beat: no stuck or orphaned effect (Task 2).
- Overlapping Cataclysm casts and eruptions skipped at the arena edge: right count, no errors (Task 3).
- Switching off, or restarting, while effects are live: everything is freed (Task 4).

---

### Task 1: Assets and the 3D layer (proof, with a stop point)

**Files:**
- Create: `godot/vfx/earth/` (`earth_layer.gd`, `common.gdshaderinc`, `earth_rock.gdshader`, `puff.gdshader`, `earth_spike.gdshader`, `earth_cracks.gdshader`, `flash.gdshader`, `fx.gd`, `stone_spikes.tscn`, `boulder_parts.tscn`, `LICENSE.txt`, `PROVENANCE.md`, generated `.uid` files)
- Create: `godot/tests/earth_vfx_test.gd`, `godot/tests/earth_capture.gd`

**Interfaces — Produces** (`earth_layer.gd`, `extends Node2D`):
- `const PX := 64.0`, `const PITCH_DEG := 54.0`
- `func setup(p_sim) -> void`
- `func update_frame(delta: float, events: PackedInt32Array, ints: PackedInt32Array, floats: PackedFloat32Array, fields: PackedFloat32Array) -> void`
- `func reset() -> void`
- `static func to_world(game: Vector2) -> Vector3`
- `static func yaw_for(aim: Vector2) -> float` (= `atan2(-aim.x, -aim.y)`)
- `func canvas_point(world: Vector3) -> Vector2` — game coordinates where a 3D point is shown, computed through `Camera3D.unproject_position` and the sprite's global transform
- `var stage: Node3D` — parent of every effect, inside the viewport

- [ ] **Step 1: Copy the assets.** Sources: Earth 01 `assets/` (`fx.gd`, `earth_spike`, `earth_cracks`, `flash`), Earth 05 `assets/` (`common.gdshaderinc`, `earth_rock`, `puff`, `boulder_parts.tscn`, `LICENSE.txt`), Earth 06 `stone_spikes.tscn`. First confirm with `cmp` that the two `common.gdshaderinc` and `earth_rock.gdshader` copies are identical. Rewrite `res://spikes/...` paths to `res://vfx/earth/...`. Write `PROVENANCE.md`.

- [ ] **Step 2: Clip buried geometry.** The lab floor hid it; the layer has none. In `earth_rock.gdshader` and `earth_spike.gdshader`: `varying float ground_y;`, set from `(MODEL_MATRIX * vec4(VERTEX, 1.0)).y` at the end of `vertex()`, `discard` in `fragment()` when `ground_y < 0.0`.

- [ ] **Step 3: Write the failing test** `_check_alignment` in `earth_vfx_test.gd`:

```gdscript
for size in [Vector2i(1366, 1024), Vector2i(1194, 834)]:
    # camera at an open spot with shake offset (9, -6), then at (0, 0) with limits clamping it
    for p in [camera_centre, camera_centre + Vector2(400, -300), camera_centre + Vector2(-500, 350)]:
        _expect(layer.canvas_point(layer.to_world(p)).distance_to(p) <= 1.5, "ground lines up")
for aim in [Vector2.UP, Vector2.RIGHT, Vector2(-1, 1).normalized()]:
    _expect((Basis(Vector3.UP, layer.yaw_for(aim)) * Vector3.FORWARD).is_equal_approx(Vector3(aim.x, 0, aim.y)), "aim")
```

- [ ] **Step 4: Run it.** Expected: FAIL (no `earth_layer.gd`).

- [ ] **Step 5: Implement the layer.** `SubViewport` (`own_world_3d`, `transparent_bg`) sized `(W, round(H * sin 54°))` of the visible canvas rect; orthographic `Camera3D`, `keep_aspect = KEEP_WIDTH`, `size = W / 64`; a non-centred `Sprite2D` at the visible rect's top-left with `scale.y = 1 / sin 54°` and premultiplied-alpha blend. `update_frame` re-reads `get_viewport().get_canvas_transform()` every frame.
  Task 2 on: while `beats` and `eruptions` are both empty, hide the sprite and set the viewport update mode to disabled, so idle cost is not mixed into effect cost.

- [ ] **Step 6: Run the test.** Expected: `EARTH VFX OK`.

- [ ] **Step 7: Render probe.** `earth_capture.gd -- --probe` runs the real main scene in a window (Mobile renderer), keeps the sim unpaused despite focus loss, places one `stone_spikes.tscn` and one `Boulder` at known offsets from the player with 2D rings drawn at the same points, and saves PNGs at 0.15 s and 0.8 s to the path given by `--out=`. Open them.
  Expected: rock stands on its ring; faceted three-tone rock, dust, cracks and flash all visible; background fully transparent (no dark box or fringe); dust and crack edges fade smoothly (zoom the 0.15 s PNG — stepped alpha is a failure; try the viewport's HDR/format setting before stopping, and note what it took for the report); nothing visible below ground.

- [ ] **Step 8: Stop point.** If Step 6 or 7 cannot be made to pass, stop and report to the owner with the PNGs. Do not continue.

- [ ] **Step 9: Commit** `feat: transparent 3D layer and Earth spike assets (trial)`

---

### Task 2: Strike beats (Earth 05)

**Files:**
- Create: `godot/vfx/earth/seismic_beat.gd` (from Earth 05 `sequence.gd`)
- Modify: `godot/vfx/earth/earth_layer.gd`, `godot/tests/earth_vfx_test.gd`, `godot/vfx/earth/PROVENANCE.md`

**Interfaces:**
- Consumes: Task 1 layer. Snapshot: ints stride 12 (`action` 6, `phase` 7, `action_tick` 8), floats stride 11 (`x, y` 0–1, `aim` 8–9, `reach` 10), events stride 8 (`action_started` = 4: actor `+1,+2`, action `+7`). `sim.action_name(i)`, `sim.action_hitbox(i).windup`.
- Produces (`seismic_beat.gd`, `extends Node3D`): `var beat: int` (1–3, set before `add_child`); `static func spike_tick(beat: int, action_tick: float) -> float` (`action_tick + [0, 13, 25][beat - 1]`); `func advance_to(tick: float) -> void`; `const END := [13, 41, 66]`.
- Produces (layer): `var beats: Array` of `{node, actor, action, windup, tick, attached}`.

- [ ] **Step 1: Write the failing tests**, driving the layer with hand-built events and snapshot rows using real action ids:
  - `_check_beat_parts`: beat 1 builds 3 rock emitters; beat 2 builds 5; beat 3 builds 14 and the ring mesh. Count `CPUParticles3D` children before any cue.
  - `_check_beat_cues_are_its_own`: beat 2 advanced from `spike_tick(2, 0) = 13` to 21 creates no burst (13 is beat 1's cue); at 22 it creates 10 emitters (5 bursts × dust and gravel).
  - `_check_hitstop_holds`: same `action_tick` over 30 frames leaves the record's `tick` unchanged.
  - `_check_follow_then_stay`: while phase is windup or active the node sits at `to_world(pos + aim * reach)` with `rotation.y = yaw_for(aim)`; in recovery a moved actor does not move it.
  - `_check_end_before_active`: action gone after `action_tick = 4` (windup 7) → beat freed. Same when the actor's row disappears.
  - `_check_end_after_active`: action replaced after `action_tick = 12` → beat stays, `attached == false`, `tick` advances 60 per second, freed after `END[beat - 1] + 120`.
  - `_check_restarted_action`: a second `action_started` for the same actor and action detaches the old beat and creates a new one.
  - `_check_real_strike`: main scene, pair `["earth", "air"]`, restart into the sandbox, press Strike with `sim.submit_slot_press`, feed the layer the real events and buffers each frame → exactly one beat, whose `sim.action_name(action)` is `earth_strike_1`.

- [ ] **Step 2: Run.** Expected: FAIL.

- [ ] **Step 3: Implement.** In the beat: keep the spike's cue, motion and mesh code and numbers; drop the caster pose, `_process` timer and `eruption_hit`; create only the beat's own emitters (the other update loops then do nothing); fire cues only in `[7, 13]`, `[21, 22]`, `[34, 40]`; draw the ring only for beat 3. In the layer: actions are `earth_strike_1/2/3` by name.

- [ ] **Step 4: Run.** Expected: `EARTH VFX OK`.

- [ ] **Step 5: Commit** `feat: Earth strike beats follow the live action (trial)`

---

### Task 3: Cataclysm eruptions (Earth 06)

**Files:**
- Create: `godot/vfx/earth/cataclysm_strike.gd` (from Earth 06 `cataclysm.gd`)
- Modify: `godot/vfx/earth/earth_layer.gd`, `godot/tests/earth_vfx_test.gd`, `godot/vfx/earth/PROVENANCE.md`

**Interfaces:**
- Consumes: `field_spawned` = event 6 (field `+1,+2`, def `+7`); field record stride 14 (`def` 2, `x, y` 4–5, `angle` 12); `sim.phenomenon_info(def).name`.
- Produces (`cataclysm_strike.gd`, `extends Node3D`): `var order: float` (0–1), `var yaw: float`, set before `add_child`; builds one `stone_spikes.tscn` with `scale.y = lerp(0.88, 1.26, order)` and one fault seam across the aim; frees itself.
- Produces (layer): `var eruptions: Array` of live nodes.

- [ ] **Step 1: Write the failing tests:**
  - `_check_crater_spawns_one`: a `crater` spawn event with a matching buffer row creates exactly one eruption at `to_world(pos)`; a `fault_line` or `cataclysm` spawn creates none.
  - `_check_height_order`: with a `cataclysm` source row at `(500, 500)`, angle 0, craters at `x = 620` and `x = 1280` get `order` 0.0 and 1.0; with no source row, `order` is 0.32 (column scale about 1.0).
  - `_check_real_cataclysm`: real sim, `start_workload("ult500_ea", 42)`, advance 600 ticks through the layer: number of eruptions created equals the number of `crater` spawn events seen, and is above 10.

- [ ] **Step 2: Run.** Expected: FAIL.

- [ ] **Step 3: Implement.** `order = clamp((dot(pos − origin, Vector2.from_angle(angle)) − 120) / 660, 0, 1)`, where the origin is a live `cataclysm` row with the same angle giving a distance in 100–800 px and a sideways offset ≤ 160 px. Mark the first match with `# shortcut: overlapping same-direction casts may swap column heights; add a source id to the event if it ever matters`. Drop the spike's point list and tween timeline.

- [ ] **Step 4: Run.** Expected: `EARTH VFX OK`.

- [ ] **Step 5: Commit** `feat: Cataclysm eruptions placed by the live game (trial)`

---

### Task 4: Switch, reset and benchmark options

**Files:**
- Modify: `godot/main.gd`, `scripts/bench-ios.sh`, `scripts/check.sh`, `godot/tests/earth_vfx_test.gd`

**Interfaces:**
- Consumes: layer `setup`, `update_frame`, `reset`.
- Produces: `var earth_layer: Node2D = null`; `func _set_earth_vfx(on: bool) -> void`; toolbar button `Earth VFX: Off` / `On`; launch arguments `--earth-vfx` and `--bench-only=<name,name>`; `BENCH-HEADER ... earth_vfx=on|off`.

- [ ] **Step 1: Write the failing test** `_check_switch` on the real main scene:
  - at start `main.earth_layer == null` and the tree holds no `SubViewport`;
  - on: the layer exists with `show_behind_parent` and draws after both MultiMesh instances; set pair `["earth", "air"]`, restart, press Strike → one beat;
  - restart with a live beat → `beats` and `eruptions` empty;
  - off with a live beat → `earth_layer == null`, no `SubViewport` left.

- [ ] **Step 2: Run.** Expected: FAIL.

- [ ] **Step 3: Implement.** Button only inside the `has_debug_commands()` case; `--earth-vfx` ignored otherwise. In `_process`, after the camera moves: `camera.force_update_scroll()` then `earth_layer.update_frame(delta, events, ints, floats, feedback.fields)`. Reset beside `feedback.reset()`. `--bench-only` filters the horde phase list. `bench-ios.sh` forwards arguments 4 onward to the app.

- [ ] **Step 4: Run** the test, then add it to the dev section of `scripts/check.sh` and run `scripts/check.sh`. Expected: exit 0 with `EARTH VFX OK` and `MAIN SCENE OK`.

- [ ] **Step 5: Mac bench smoke.** Windowed, `-- --bench --bench-mode=quick --bench-only=horde500_ea,ult500_ea`, once with `--earth-vfx` and once without. Expected: headers differ only in `earth_vfx` and run id; two BENCH lines each.

- [ ] **Step 6: Commit** `feat: developer switch and benchmark options for the Earth VFX trial`

---

### Task 5: Evidence and report

**Files:**
- Modify: `godot/tests/earth_capture.gd`, `docs/WORKLOG.md`
- Create: `docs/work/0020-earth-vfx-trial.md`, `docs/work/0020-evidence/` (MP4s, a few MB each), `docs/bench/m6.5-earth-vfx.md`, `docs/decisions/0013-m6.5-earth-vfx-trial.md`

- [ ] **Step 1: Capture.** `earth_capture.gd -- --strikes` and `-- --ultimate` with `--write-movie`, encoded with ffmpeg, each shown beside the matching lab video. Watch frames from both and note differences (angle, scale against hit outlines, occlusion, timing against hitstop). In a real-time run (not movie mode), record the worst frame time at the first strike and first Cataclysm after switching on, as its own report line: benchmark warm-up hides first-use shader stalls.

- [ ] **Step 2: Device benchmark** (iPad connected and unlocked; ask the owner if it is not). `scripts/build-ios.sh <udid> --dev`, then `scripts/bench-ios.sh <udid> 120 quick --bench-only=horde500_ea,ult500_ea` and the same with `--earth-vfx`. Record both headers, frame p50/p99/max, over-8.33 and over-16.7 counts and `feedback_us`. No pass mark. If the iPad is unavailable, mark this step **unrun** in the report.

- [ ] **Step 3: Report.** Per spike: files unchanged, path-only, rewritten (reason and line counts, from `PROVENANCE.md` and `diff`); what did not carry over; look compared with the lab; cost; advice for future spikes. State plainly whether "easily integrated" holds, and where it did not.

- [ ] **Step 4: Records.** ADR 0013: owner-approved trial beyond M6.5's placeholder presentation, not a choice of visual stack, with the retest trigger "M11 visual selection or the next spike integration". One WORKLOG line.

- [ ] **Step 5:** `scripts/check.sh` exit 0. **Commit** `docs: Earth VFX integration trial report`
