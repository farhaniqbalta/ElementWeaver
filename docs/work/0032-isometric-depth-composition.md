# 0032 · Isometric depth composition (M6.2 review)

**Date** 2026-12-08 · **Branch** `m6.2-isometric` (PR #29; reviewed on #27 before the rename) · **Status** Verified on Mac with rendered tests; not on the iPad.

## Defects

- **Pawns in front of effects:** the raised VFX layer is one full-screen image drawn over the 2D world. Every raised effect therefore painted over pawns standing in front of it.
- **Flame Rampart over walls:** fire behind a map wall painted over the wall. The flame tongues were drawn with depth testing off, and nothing in the 3D world stood for the 2D walls.

## Fix

The rendering architecture is unchanged. Each frame still has the 2D world, the ground pass, then the raised layer.

- **Depth stand-ins:** [depth_stand_ins.gd](../../godot/vfx/depth_stand_ins.gd) puts invisible stand-ins in the raised VFX world for what the 2D world draws under the layer:
  - one per pawn, shaped like the pawn's head and body;
  - one per wall or pillar, as tall as the 2D cover (56 and 72 view px).
- **How a stand-in works:** [holdout.gdshader](../../godot/vfx/holdout.gdshader) draws it first among the see-through effects.
  - It multiplies colour and alpha already drawn behind it by zero, which erases solid rock behind it.
  - It writes depth, so see-through effects behind it are rejected.
  - Wherever a stand-in is nearer than an effect, the layer stays clear and the 2D pawn or cover shows. An effect in front of a stand-in still draws over it.
- **Flame tongues:** they now depth-test, against the stand-ins only. They are still additive and write no depth, so they look the same.
- **Wiring in `main.gd`:**
  - The cover is rebuilt on each world change, with the 2D cover mask.
  - The pawns are refreshed from the pawn buffer every frame, but only while a raised layer draws.
- **Unchanged:**
  - The flat water ground pass: stand-ins are not on its render layer.
  - Pawns behind Stone Bastion or Monument walls: they are covered as before, because the rock is nearer than their stand-in.
  - Camera alignment: the stand-ins use the same camera, which follows the canvas transform, so movement, zoom and shake carry over.

## Validation

- **New rendered regression test:** [`depth_composition_test.gd`](../../godot/tests/depth_composition_test.gd). It needs the dev bridge and a real renderer, like the cover test:
  `godot --path godot --fixed-fps 60 --resolution 1280x960 -s res://tests/depth_composition_test.gd`.
  Each case renders the same frame with and without an effect and compares pixels.
  - **Pawns:** pawns in front of and behind a solid box and a see-through box, at the base camera, zoomed in (1.6) and mid-shake (offset 9, −6). Also the real Stone Bastion at the base camera.
  - **Fire behind a wall:** a sheet of fire behind a map wall must leave the wall's top face unchanged, while still showing above the wall.
  - **Before the fix:** the test failed all 6 box cases, and 14 of 27 wall-top pixels were painted by fire. After the fix it passes.
- **Existing tests:** the rendered cover test ([`isometric_cover_test.gd`](../../godot/tests/isometric_cover_test.gd)) still passes, and so does `scripts/check.sh`.

## Remaining limitations

- **Effects that skip depth testing still draw over pawns in front of them:** the Air soft billboards (vapour and grit in Living Current and Heaven's Breath, Whirling Sphere sprites) and the Water storm cloud, which is its own full-screen layer. They are soft haze or overhead, so this was left as is.
- **Pawn against pawn:** crowded pawns still draw in entity-slot order ([work/0029](0029-isometric-cover.md#open-visual-issues)).
- **Stand-in shape:** a pawn's stand-in is its head and body, not its ground shadow. Effects still cover the shadow.
- **Cost:** one depth pass of a quad per pawn, plus a GDScript loop over the pawn buffer, runs while a raised layer draws. It is not measured on the iPad; the device benchmark is pending.
