# 0037 · Arena 04 rendering cost (M6.3a)

Branch `m6.3a-arena-perf`, a follow-up to [0036](0036-arena-experiment.md). The aim is to cut the arena layer's per-frame GPU work without changing the picture. Gameplay, the Rust core, the pack and the exported meadow map are untouched (`export_map.gd` output is byte-identical to `main`).

## What changed

- **Baked static fields** (`meadow_bake.gdshader`, `arena_stage.gd _bake_fields`). These values never change after load:
  - the distance to the movement boundary (`edge_sdf`: an `atan` and a texture fetch);
  - the meadow's broad colour fbm;
  - the wind-phase fbm.
  
  They are now rendered once into a 896 × 704 RGBA16F target (8 texels per metre over 112 × 88 m). The bake uses the same shader maths as before, so values match the old per-pixel results; the baked distance is within 1.3 cm of `sdf()`. It replaces:
  - two 4-octave fbm and two `atan` per ground pixel;
  - three fbm and two `atan` per grass vertex (×9 vertices per tuft, ~112k tufts);
  - an `atan` in every cloud-march sample, about 60 per cloud pixel.
- **Cloud march** (`cloud_relief.gdshader`):
  - **No depth texture.** On Mobile, reading it costs a depth copy and a split render pass. Where the ray crosses the island's top inside the rim (10 cm margin), the pixel is skipped using the baked distance. Everywhere else, the bed's written depth and the ordinary depth test sort it against cliffs, trees and islets, as before.
  - **Shorter march.** The march starts at `cloud_ceiling()`, the highest the field can reach with the current shape uniforms (about 0.87 of the bed). It takes the same steps as before from there, so hits are unchanged; this saves about 13% of steps.
  - **Explicit LOD.** `bank` and `detail` now use `textureLod`, because implicit derivatives are undefined inside the early-exit loop. The noise has no mipmaps, so the result is identical.
  - The slices and plane beds keep their soft depth fade; it moved to `cloud_fade.gdshaderinc`.
- **Culling.** Grass is split into 48 rim sectors. Flowers, foliage and rocks are split into 6 m cells. Each part is its own MultiMesh with a tight AABB, so the game camera and the shadow pass skip what they cannot see. Before, each was one island-sized MultiMesh drawn whole every frame.
- **Small foliage.** Lobes under 10 cm use a 12 × 6 sphere instead of 24 × 12 and cast no shadow: 1,084 of 1,981 lobes, mostly vine clumps that are 10–15 px on screen. The canopies keep the full sphere and their shadows.
- **Shadows.** The hanging roots (already in the island's shadow) and the floating fragments (over the unshaded clouds) no longer cast shadows.
- **Draw calls.**
  - `_toon()` shares one material per colour; it used to create a new one per mesh.
  - The 70 petals are one MultiMesh instead of 70 nodes; their CPU motion and wrap are unchanged.
- **Optional render scale.** `--arena-scale=0.75` renders the 3D layer below window resolution. The layer is its own viewport, so pawns, VFX and the HUD stay at full resolution. The default stays 1.0 until the owner judges the look on the device.
- **Fix found on the way.** A viewport texture set on the shared `sea_relief.tres` material was never bound: the bed sampled the default white texture, and the clouds covered the whole sky. The bed now takes a private copy (`ArenaCloudBed.own_material()`). As a result, the stage no longer edits the saved resource at runtime either.

## Measurements

Method: `tests/arena_capture.gd` (new; layer only, no Rust bridge). It uses Godot 4.7.2 with the Mobile renderer on **llvmpipe** (software Vulkan, 2 CPU cores) at 1366 × 1024, at a fixed 60 fps, and averages 8 frames per shot. A CPU rasteriser weighs vertex and fragment work differently from the M1 GPU, so only the ratios mean anything. **Nothing has been measured on the iPad.**

| shot | `main` GPU ms (2 runs) | this branch | ratio |
|---|---|---|---|
| spawn | 1292 / 1531 | 407 | 3.5× |
| lab_player (stream, petals) | 944 / 1080 | 115 | 8.8× |
| sea_south (mostly cloud bed) | 1264 / 1289 | 792 | 1.6× |
| rim_north | 1123 / 1082 | 189 | 5.8× |
| rim_west | 1347 / 1466 | 767 | 1.8× |
| overview | 1298 / 1214 | 829 | 1.5× |

- **Picture.** Stills were diffed against `main` at the same frame. In every shot, at most 0.06% of pixels differ by more than 8/255, and at most 0.01% by more than 24/255. The visible differences are slightly more faceted outlines on the smallest shrub lobes.
- **With `--arena-scale=0.75`:** spawn 266 ms and rim_west 459 ms, on top of the gains above.
- **Build time** (stage `_ready`, headless, median of 5): 274 → 313 ms on desktop. Creating about 250 chunk nodes costs more than the old single MultiMeshes. Filling MultiMesh buffers float by float in GDScript was slower than the engine's per-instance setters, so the setters stay. Load time is not improved by this branch.

## Validation

- `tests/arena_test.gd`: all 20 checks pass. It ran on Linux against a locally built bridge (Rust 1.97 with `--ignore-rust-version`, because the 1.100 toolchain could not be downloaded). The petal check now reads `Transform3D.origin`.
- Main scene with `--arena`, 300 frames: no script or shader errors.
- `export_map.gd`: output byte-identical to `main` (boundary and 16 colliders).
- **Not run:** `scripts/check.sh` on the Mac, and anything on the iPad.

## Next

- **iPad.** Run the four configurations from 0036 (`--arena` on and off, effects on and off) on this branch and on `main`, plus `--arena --arena-scale=0.75`. Then decide the default scale.
- **Biggest remaining cost: open sky between cloud banks.** There every pixel still takes all 48 steps and misses. Options:
  - bake `cloud_top` itself into a low-rate heightfield, which changes the silhouettes' fine detail;
  - use fewer steps;
  - run a half-resolution bed pass.
  
  All of these change the look, so they need the owner's eye.
- **Latent look bug.** `cloud_noise.png` is imported without mipmaps, so `softness_blur` (the mip bias) does nothing. Enabling mipmaps would soften the creases and needs retuning.
- **Load time.** Bake the generated stage offline into resources (as `export_map.gd` does for the map).
