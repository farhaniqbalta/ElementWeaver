# 0027 · Air VFX in play (Air 05 combo, Air 06 kit, Air 07 heavy, Air 08 dodge)

**Date:** 2026-12-05 · **Branch:** `vfx-air` (stacked on `vfx-earth`, PR #23) · **Status:** built, Mac captures; not seen on the iPad; no benchmark (owner: later, with all VFX)

[Design](../superpowers/specs/2026-12-05-air-vfx-design.md) · [plan](../superpowers/plans/2026-12-05-air-vfx.md) · [provenance](../../godot/vfx/air/PROVENANCE.md)

## What was built

The owner's pick: the Silk Veil combo plus the Living Current kit for every other Air move (ElementWeaver-Visual-Experiment `28683b2`, all Pending in the lab), presentation only. No change to `crates/`, the pack or gameplay values.

| Move | Lab effect | Driven by |
|---|---|---|
| A01 Wind Sweep, A02 Air Dome, A03 Spiral Gale | Air 05 Silk Veil | each strike action's first tick, at the player along the aim; the lab gather is mapped onto the windup so the release lands on the first active tick (3, 3, 5) |
| A04 Wandering Cyclone | Air 06 | each `cyclone` field, following it; breaks up when the field ends |
| A05 Carry | Air 06 | `air_carry`: the ribbon from the player to the field it captures (the pack's mobile `on_carry` fields in the aim's 90° sector within 300 px), or, when there is none, to the core's standalone gust 300 px along the aim |
| A06 Tempest | Air 06 | each `tempest` field, fitted to its 260 px radius; breaks up when the field ends |
| AH01 Heaven's Breath | Air 07 | `air_strike_heavy`: forms on tick 0, commits on tick 8, follows and steers while held, disperses when Active ends (tick 14, or on release when held) |
| AD01 Whirling Sphere | Air 08 | `air_dodge`: forms under the player, rolls with the tick's velocity, tears apart when the lunge ends (tick 10, or on release when held) |

How it draws: `godot/vfx/air/air_fx.gd` lives in the shared overlay's SubViewport beside Water and Earth. Effects run on the game tick only (pause and hitstop hold them). `--no-air-vfx` turns Air off and brings back the 2D shapes of `cyclone`, `tempest` and `heaven_breath`. `gale_column` keeps its 2D shape: Carry can send the projectile away from A03's column.

## Changes to the copied lab files

Air 05 and Air 06 stages are split into one-move nodes (`silk_veil.gd`, `living_current.gd`) that keep the stage constants and particles; Air 07/08 keep their API with `idle()` added. The generated sprite sheets are copied and imported. See the provenance table.

## Limits

- Holding Strike for the heavy first shows a Wind Sweep: the game starts Strike 1 before the hold turns it into the heavy.
- A03's column is the lab's length (about 560 px) and stands where it was cast; it does not follow the gale projectile.
- A targetless Carry wraps a small knot of current where its gust lands.
- The first use of each Air effect stalls the Mac capture for a few frames (shader compile); not measured, not seen on the iPad.
- Lighting is the shared overlay's (bluish ambient), as for Earth.

## Verification

`scripts/check.sh` green, with `air_vfx_test.gd` (port, beats, hitstop and pause hold, channel and ride lifecycles, field lifecycles, Carry targeting) and `air_main_test.gd` (a landed strike shows one Wind Sweep, Crosswind's cyclone, heavy torrent, dodge sphere, world change during a heavy, `--no-air-vfx`). Mac captures of every move via `godot/tests/air_capture.gd`.
