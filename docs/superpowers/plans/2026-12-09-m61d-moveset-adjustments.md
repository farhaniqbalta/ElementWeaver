# M6.1d Moveset Adjustments Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (the owner chose native execution) to implement this plan task-by-task.

**Goal:** Seven owner adjustments to existing moves.

**Architecture:** Gameplay stays in `packs/gameplay/elemental/pack.json` plus two small core rules (`leaves`, `after_active`). Presentation changes are local to each effect.

**Tech Stack:** Rust core, Godot 4.7.2 GDScript and shaders.

**Spec:** `docs/superpowers/specs/2026-12-09-m61d-moveset-adjustments-design.md`

## Global Constraints

- Wave travel, damage, reactions, wall blocking, storm hit circle and rain pools do not change.
- Effects follow the core (contract v9); no new snapshot fields or event layout.
- Tests first; `scripts/check.sh` passes; commits are local until the owner asks.
- Mac only; no iPad run without the owner asking.

## Review Focus

- A wave consumed or broken (Draw, Vent, reaction, rising wall) leaves no puddle or fire.
- A Water dodge interrupted before it ends (hit, death, world reset) leaves no stray pool and no stuck ski effect.
- The longer Earth jump never ends inside a wall or outside the arena.
- A lifted pawn returns to the ground when the jump is cancelled, the player dies or the world restarts.
- The lifted offset never applies to another pawn after the population changes mid-jump.

---

### Task 1: A wave leaves its puddle when it ends

**Files:** Modify `crates/game-core/src/{phenomena.rs,pack.rs,field.rs}`, `packs/gameplay/elemental/pack.json`; Test `crates/game-core/tests/heavy_dodge.rs`.

**Interfaces:** Produces phenomenon key `"leaves": "<phenomenon>"` (`PhenomenonDef.leaves: Option<PhenomenonId>`).

- [ ] Tests: `attack_3_leaves_its_ground_when_the_wave_ends` for fire (`fire_wave`/`heat_patch`) and water (`tide_crest`/`wake`): no ground field while the wave lives; once it is gone, exactly one, within 4 px of the wave's last position. `consumed_wave_leaves_nothing`: `end_field(id, true)` spawns none.
- [ ] Run `cargo test -p game-core --test heavy_dodge`: FAIL.
- [ ] Implement in `end_field_as`: after removal, for `Expired | Hit | Blocked`, spawn `leaves` at `f.pos`, angle and origin of the ended field. Validation: the target is not a source, emitter or itself a `leaves` field. Data: `tide_crest.leaves = wake`, `fire_wave.leaves = heat_patch`; drop the second output of `water_strike_3` and `fire_strike_3`.
- [ ] `cargo test --workspace --all-features`: PASS. Commit.

### Task 2: Held Water glide, puddle on release

**Files:** Modify `crates/game-core/src/{action.rs,world.rs}`, the pack; Test `crates/game-core/tests/heavy_dodge.rs`.

**Interfaces:** Produces output key `"after_active": true`: fired once when the action leaves its active phase, never on its start or on channel re-emission.

- [ ] Tests: `water_dodge_glides_while_held`: held 40 ticks, still `water_dodge`, travelled > 200 px, no `ski_pool`; after release exactly one pool under the player. Existing `water_dodge_leaves_one_pool_at_the_destination` still passes (adjust only its tick counts). Steering: drag north while held turns the glide.
- [ ] Run: FAIL.
- [ ] Data for `water_dodge`: `windup 0, active 10, recovery 10`, `lunge_speed 480, lunge_ticks 10, lunge_ease_in 3`, no ease out, `channel.turn_deg 6`, `invulnerable [1,8]`, `cooldown 30`, output `ski_pool` with `after_active`. No cancels (as today).
- [ ] `cargo test --workspace --all-features`; `godot --headless -s res://tests/water_vfx_test.gd`: PASS. Commit.

### Task 3: Longer Earth jump with a lifted character

**Files:** Modify the pack, `godot/main.gd`, `godot/disc.gdshader`, `godot/vfx/{depth_stand_ins.gd,water/water_view.gd,earth/earth_fx.gd}`; Tests `heavy_dodge.rs`, `godot/tests/earth_main_test.gd`.

**Interfaces:** `main.leap_lift() -> float` (view px, 0 outside the jump); `show_pawns(buffer, stride, lifted := -1, lift := 0.0)`.

- [ ] Tests: core `earth_dodge` travels 170–195 px on open ground and is invulnerable through the landing tick. Godot: during an `earth_dodge` `leap_lift() > 20` mid-jump, 0 after landing and after a restart.
- [ ] Data: `windup 14`, `lunge_speed 780`, `lunge_ticks 14`, `invulnerable [0,15]`. `LEAP_LAND := 14`.
- [ ] Lift = `LEAP.lift(k) * 50.0`, `k = (t + 1) / LEAP_LAND`; shader uniforms `lifted` (instance index, -1 none) and `lift`; the stand-in of the same index rises by `lift / PX`.
- [ ] Both suites PASS. Commit.

### Task 4: Lower Earth wall and fault

**Files:** Modify `godot/vfx/earth/{stone_bastion.gd,fault.gd}`; Tests `godot/tests/earth_vfx_test.gd`, the rendered depth test.

- [ ] Test: highest point of a risen Bastion and fault, measured from the node AABBs, is below limits (wall about half of today's; fault below an enemy's radius). Run: FAIL.
- [ ] Defaults: `height_scale 0.8`; `H_MAX 0.22`.
- [ ] Rerun the depth test; if its "wall covers pawns" case now fails, restate what a low wall should cover. Commit.

### Task 5: One puddle under the wave, ragged storm edge

**Files:** Modify `godot/vfx/water/water_fx.gd`, `godot/vfx/water/storm/{cloud.gdshader,floor.gdshader}`.

- [ ] The chain effect's built-in `field` floor puddle goes: the core's `wake` is drawn by `water_fields.gd` when it appears.
- [ ] Storm cloud and shadow edge: radius varied by drifting noise, ±15 %; hit-area overlay and rain pools untouched.
- [ ] Capture screenshots of both attack 3s and the storm; compare wave end and ground effect by eye. Commit.

### Task 6: Record

- [ ] `docs/design-decisions.md` entry (revises M6.1b), `docs/work/0035-m61d-moveset.md`, WORKLOG line, names of the workloads whose state changed; `scripts/check.sh`. Commit.
