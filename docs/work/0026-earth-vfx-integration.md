# 0026 · Earth VFX in play (Earth 10, 11, 12, 06, 15, 16)

**Date:** 2026-12-05 · **Branch:** `vfx-earth` (stacked on `vfx-water-08`, PR #22) · **Status:** built, Mac captures; not seen on the iPad; no benchmark (owner: later, with all VFX)

[Design](../superpowers/specs/2026-12-05-earth-vfx-design.md) · [plan](../superpowers/plans/2026-12-05-earth-vfx.md) · [provenance](../../godot/vfx/earth/PROVENANCE.md)

## What was built

All six Earth lab effects (ElementWeaver-Visual-Experiment `28683b2`; owner: "all six", including the two still Pending in the lab) show in play, presentation only. No change to `crates/`, the pack or gameplay values.

| Move | Lab effect | Driven by |
|---|---|---|
| E01-E03 basic combo | Earth 10 (Stone Fist 07, Mountain Sweep 08, Tectonic Overturn 09) | each strike action's first tick, at the player along the aim; the lab lead-in is mapped onto the windup so contact lands on the game's last hit tick |
| E04 Stone Bastion | Earth 11 | each `stone_bastion` field, along its line; collapses when the field ends |
| E05 Fault | Earth 12 | each `fault_line` born during the player's `earth_fault` along the aim, stretched to the 280 px rupture; sinks when the field ends |
| E06 Cataclysm | Earth 06 | each `cataclysm` field: eruption k at field age 1 + 18k (on the game's craters, tested) |
| EH01 Monument Drive | Earth 15 (Pending) | the heavy raises it; the `monument` field carries it; `monument_wall` settles it; collapses when the wall ends |
| ED01 Seismic Leap | Earth 16 (Pending) | the dodge: pillar on tick 0, shadow while lunging, landing ring on tick 9 |

How it draws: `godot/vfx/earth/earth_fx.gd` lives in the Water overlay's SubViewport (one 3D render for both elements). Effects never run their own clock; the driver advances each to an age from the game tick, so pause holds them. `--no-earth-vfx` turns Earth off and brings back the 2D shapes of `stone_bastion`, `fault_line`, `cataclysm`, `crater`, `monument` and `monument_wall`, which are hidden while it is on.

## Changes to the copied lab files

Paths only, except `cataclysm.gd` (real-time tween replaced by `sample(age)`). See the provenance table.

## Limits

- Lighting is the Water overlay's (bluish ambient and sun): the Earth stone reads lavender-grey instead of the lab's warm sandstone. Needs an owner look; a separate Earth light would need render layers on every spawned rock.
- Holding Strike for the heavy first shows a Stone Fist: the game starts Strike 1 before the hold turns it into the heavy, and its hit can land.
- Particle dust and gravel inside the effects, and Cataclysm's seams, finish in real time (they keep moving through a pause).
- Not driven: Monument Drive's per-body crush beat; the player's visual lift during the leap.
- Not seen on the iPad; no performance number.

## Verification

`scripts/check.sh` green, with `earth_vfx_test.gd` (port, field lifecycles, beats, hitstop hold, Fault filtering, leap) and `earth_main_test.gd` (wall on its field, strike effect, every Cataclysm eruption on its crater, world change, `--no-earth-vfx`). Mac captures of every move via `godot/tests/earth_capture.gd`.
