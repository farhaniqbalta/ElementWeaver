# Water abilities VFX: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** W04, W05 and W06 show their lab effects in play, driven by the live field records.
**Architecture:** `water_fields.gd` (Node3D in the water overlay's SubViewport) reads the phenomena buffer and the player state each frame and owns one effect per Water field.
**Tech Stack:** Godot 4.7.2 GDScript, existing `Sim` bridge (`phenomena_buffer`, `phenomenon_info`). **Spec:** [design](../specs/2026-12-05-water-abilities-vfx-design.md)

## Global Constraints

- No change to `crates/`, the pack or gameplay values. Lab source `28683b2`. Copies change paths plus the listed position/timing constants only.
- Phenomena record stride 14: `index, generation, def, team, x, y, prev_x, prev_y, extent, remaining, age, drawing, angle, width`.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never merge.

## Review Focus

1. A field drawn mid-life (spring, storm pool): exactly one visual, on the field, at every step. Test: drawn spring and drawn rain pool.
2. Fields ending early (consumed by a reaction) or many at once: effects freed, bounded. Test: 12 springs then none.
3. Placement at iPad pixel size, including the storm's own cloud viewport. Test: alignment at 2388×1668.
4. Windup before the field exists (ult gather) and a Draw with nothing to draw. Test: both.
5. Transforms keeping the field id with a new def. Test: def change frees the effect.

### Task 1: Effects in the game project

**Files:** copy to `godot/vfx/water/spring/{spring.gd,pool.gdshader}`, `godot/vfx/water/draw/{draw.gd,blob.gd}`, `godot/vfx/water/storm/{storm.gd,cloud,floor,rain,splash .gdshader}` (shared `noise.gdshaderinc`); extend `godot/tests/water_vfx_test.gd`.
- [ ] Test: each effect instantiates and samples over its range (spring 0..426, blob 0..end and empty, storm 0..1180 step 7) with no error. Run: fails (missing).
- [ ] Copy; paths only; `AT`, `FROM`, `TO`, `SPEED`, `RADIUS`, `LIFE`, `POOL_AGE` become `var`. Run: `WATER VFX OK`. Commit.

### Task 2: Field-driven manager

**Files:** create `godot/vfx/water/water_fields.gd`; modify `water_view.gd` (`show_fields`), `main.gd` (feed it, hide placeholders); extend the test.
**Interface:** `water_fields.update(fields: PackedFloat32Array, names: Dictionary, player: Dictionary, tick: float)`; `player` = `{action: String, t: int, pos: Vector2, aim_point: Vector2}`; `effect_for(key) -> Node3D`; `count() -> int`.
- [ ] Tests (RED first): spring placed on its field (projects within 1 px at 2388×1668) and freed when it ends; 12 springs → 12 effects → 0; drawn spring → one blob that tracks the live position, no spring; storm children = live pools minus drawn; ult windup gathers at the aim point and binds the torrent; empty Draw pulse; def change frees.
- [ ] Implement; `scripts/check.sh`; windowed Mac capture of W04, W05, W06. Commit.

### Task 3: Records and PR

- [ ] Work note `docs/work/0025-water-vfx-integration.md` (Water 08 and these; copy changes; limits; no bench), WORKLOG line, design statuses. iPad install for the owner. Push; PR; do not merge.
