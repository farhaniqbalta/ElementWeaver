# 0034 · M6.2 · VFX lifecycle and resource hardening

**Branch:** `m6.2-isometric` (PR #29, which replaced #27). **Review:** "PR #27 — Harden VFX Lifecycle and Resource Management" (third review before `main`).

## Audit

| System | Creation | End of a live effect | Detached (plays out) and its bound | World change |
| --- | --- | --- | --- | --- |
| Earth (`earth_fx.gd`) | on the field record or the player's instance (serial) | field gone: `ended` set | collapse to the lab's `END`; Cataclysm +60 ticks, Monument +120, Leap +60 after landing or cancel; strikes past their lab `END` | `reset()` frees all |
| Air (`air_fx.gd`) | same | field gone: `ended` set | veil `SPAN`, ribbon `END`, released torrent and sphere dissolve over a fixed span from release (`k >= 1`) | `reset()` |
| Fire (`fire_fx.gd`, `flame.gd`) | same; one shared flame pool | mark, wall and front end with the field | marks burn down (+0.6 s), released walls run `wall_tick` to its end, vents `vent_tick`, F03 ball at most 1.2 s after its wave; puffs, smoke and embers have finite lives | `reset()` frees nodes and clears the pool |
| Water (`water_fields.gd`, `water_motion.gd`, `water_view.gd`) | same | blob, spring and pool end with the field; bolt per its end reason | storm to its `END`, pulse to `PULSE_END`, splashes and droplets age out; chain effect to `FINISH` | `reset()` frees `motion` and every field effect |

- Every detached effect ends on its own **game-time** bound: nothing waits on another event to end it.
- A pause holds them by design and resuming finishes them.
- A transform keeps the field id with a new definition, and every driver drops the old effect.
- Swapping elements needs no cleanup, because effects belong to fields and action instances, not to the loadout.
- Render passes:
  - the overlay and ground viewports update only while something is live (`_set_live`);
  - the flame pass and its composite only while fire exists;
  - each Water storm's cloud pass is a child of its storm, so it goes with it;
  - depth stand-ins are fed only while a raised layer draws.
- Particle caps already existed: flame 3,000, smoke 320, embers 900, Water droplets 700 and 300. Per-field effects are bounded by the core's `field_cap`.

## Confirmed defect and fix

**A saturated flame pool starved live hazards.**
- The flame pool's cap did not care who asked. A held Dragon's Breath fills it to about 2,900–2,970 puffs, and so do its flames still burning after release.
- A Flame Rampart, an Inferno front or a burning patch cast then got no new flame, so a live hazard went dark.
- Regression test `fire_vfx_test`: fill the pool, then a live Rampart must still burn. It failed on the old pool (3000 → 3000) and passes now.

**Fix** (`flame.gd`, `abilities.gd`):
- Hazard emitters (Rampart, Inferno front, patch marks) pass `hazard = true`.
- Hazard puffs keep their own cap of `MAX_FLAME`, and decorative puffs keep the shared cap of `MAX_FLAME`, so alone either looks exactly as before.
- In overlap, hazards may use `HAZARD_RESERVE` (1,200) past the decorative cap. The total is bounded at 4,200, and the MultiMesh is sized for it.
- Decoration yields; hazards are never hidden.

## Diagnostics (dev builds)

- Each driver has `dissipating()`, counting effects detached from a live field or the current action.
- `water_view.diagnostics()` reports:
  - live and dissipating effects;
  - flame-pool use, hazard puffs, decorative refusals and starved hazard puffs;
  - Raging Current droplets;
  - overlay node count;
  - active render passes;
  - peaks since the last world change.
- The dev HUD shows one extra line; release builds (no `debug_pulse`) do not call it.

## Measurements (Mac)

The harness is `godot/tests/vfx_lifecycle_test.gd`, which also runs in `scripts/check.sh`. It drives the real main scene at a fixed 60 fps:
- Each pair (fire+water, earth+air, water+earth, air+fire) runs 7 full kit rounds with element swaps. A round is: 3-hit combo, 1 s held heavy, 3 dodges, control, manipulate, ultimate.
- Then 20 s idle, 2 more rounds and 20 s idle again.
- Plus: overlapping Ramparts with a 5 s Dragon's Breath and 4 Flame Jets; 6 world changes during held heavies; a 5 s pause mid-cast; teardown.

| | Base | Peak while casting | After dissipation | After a second round |
| --- | --- | --- | --- | --- |
| Overlay nodes | 34 | 431 | 34, or 41 with Water (the Water motion driver, 8 nodes, kept for the world) | same as after: no growth |
| Live effects (all drivers) | 0 | Earth 6, Air 5, Fire 30, Water 6 | 0 | 0 |
| Flame puffs / marks / fireballs | 0 | 2,970 / 30 / 2 | 0 | 0 |
| Water bolts / splashes / pools | 0 | 5 / 1 / 2 | 0 | 0 |
| Render passes drawing | 0 | 3 | 0 | 0 |
| Godot resources | 98 | 115 | 98 | 98 |
| Godot objects | ~1,800 | ~2,710 | base + 2 to 32 (Water driver) | no growth |
| Video memory (windowed) | 74 MB | 209 MB | 125 MB after the first round, then 155 MB | no growth past the plateau |

- **Overlap:** total flame peak 2,966 of 3,000 + 1,200. 3,350 decorative puffs were refused and **0 hazard puffs were starved**.
- **World changes:** back to base after each. **Pause:** effects held unchanged for 5 s, then finished after resume.
- **Teardown:** freeing the main scene leaves **0 orphan nodes**.
- **Retained, not leaked:**
  - the Water motion driver is built on first use and freed on world change;
  - video memory reaches a plateau of render targets and shader and pipeline caches on first use; repeated rounds don't grow it;
  - Godot objects settle at a fixed level.
- **Windowed runs:** the game pauses when its window loses focus (`main.gd`). The harness counts focus losses and resumes once after each (3 in the measured run). Before that, an unfocused window froze effects and looked like a leak.

## Results

`scripts/check.sh` passes, now including `vfx_lifecycle_test.gd`. The rendered depth composition test passes. The windowed lifecycle run passes.

## Limitations

- Mac only; the iPad was not touched and its benchmark was not run. Device memory and the hazard reserve's cost in overlap are unmeasured.
- In the rare overlap case, up to 1,200 extra hazard flame quads can draw in the flame pass.
- Video memory is read from Godot's monitor (`RENDER_VIDEO_MEM_USED`) on the Mac renderer and is indicative only.
- Earth's particle copies run on engine time, not game time: they finish their short bursts during a pause (an existing behaviour, unchanged).
- No object pooling, no central lifecycle framework, and no new limits beyond the flame reserve: the existing lifecycles were sufficient everywhere else.
