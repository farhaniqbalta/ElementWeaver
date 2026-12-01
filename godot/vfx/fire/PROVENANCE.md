# Provenance (Fire 08)

Copied from `../ElementWeaver-Visual-Experiment/lab/spikes/fire-08-pixelfx-3d/` (branch `spike/fire-05-effekseer` working tree; the Fire 08 folder is **uncommitted** there, so each source is pinned by SHA-256). Revision 2 (the finisher wall at full presentation size, wider than the hit shape; the owner chose to keep it for now).

Licence: the textures come from the spike's `gen.mjs` using pixelfx 0.3.1 (MIT; flame recipe adapted from Hugo Duprez's MIT fire), per the spike write-up. `gen.mjs` is not copied; regenerate from the lab if the look changes.

| File | Source | Source SHA-256 | Change | Note |
| --- | --- | --- | --- | --- |
| `flame3d.gdshader` | `flame3d.gdshader` | `54d738b9ec2986455c91cdce87480f26c7d137dd4dce115e4ff092811f9b925b` | unchanged |  |
| `textures/strip.png` | `bake/strip.png` | `91e6366b3ed517736e50a5ad953a205b88c936824d7e5bbe15df9b5afdbdc70e` | unchanged | baked by the spike's gen.mjs |
| `textures/sweep.png` | `bake/sweep.png` | `32b410c419d1dc6ae1ef2e85fcb52e2635c57ce1e491a27c7f66d1cee4c689f4` | unchanged | baked by the spike's gen.mjs |
| `textures/head.png` | `bake/head.png` | `e7d88094af5940aa27744a3dfc2ff965d99dbf5c45207632c9f4b4a260abdd5c` | unchanged | baked by the spike's gen.mjs |
| `textures/lick.png` | `bake/lick.png` | `4017c148e677fc234a1d3eff21f22b846adc9d07749349046b987973190905d4` | unchanged | baked by the spike's gen.mjs |
| `textures/burst.png` | `bake/burst.png` | `98bac925a6aedbf6d506961a40d4d716c747ade9da9d37d365686b132e3ee081` | unchanged | baked by the spike's gen.mjs |
| `textures/molten.png` | `bake/molten.png` | `b1d69fb2025b3ea50d8d6c94e541c985ce283985cc712201593ed9f698daf853` | unchanged | baked by the spike's gen.mjs |
| `textures/blaze.png` | `bake/blaze.png` | `2c207ab6a26aa18a7fd0d683c758fd5d606ea900dae7af9c76c64976e6628a0e` | unchanged | baked by the spike's gen.mjs |
| `textures/surge.png` | `bake/surge.png` | `767adb40ef58b35f08c46695fca165ea8c766e408082d8ee9eb37b1905948197` | unchanged | baked by the spike's gen.mjs |
| `textures/smoke.png` | `bake/smoke.png` | `7ea95edf078160086f0908faadffd4d358b8e89637e447cf8d8076631eee3be8` | unchanged | baked by the spike's gen.mjs |
| `fire_cast.gd` | `fire3d.gd` | `0cd9a09eca81ea8abd68778126cd2a7960a47af75d1b0661b7b9395f15347ad4` | rewritten | sim, caster, targets, lights and structure guides removed; textures loaded as resources; camera basis set to the layer's; ground glow dropped; the flame geometry (about 450 lines) kept |

Written for the game: `live_fire.gd` (the live game shaped like the spike's `sim`). `sim.gd`, `caster.gd`, `trace.gd`, `stage.gd` stay in the lab.
