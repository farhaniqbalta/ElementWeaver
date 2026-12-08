# 0028 · Fire VFX in play (Fire 14 combo and marks, Fire 15 abilities, Fire 16 heavy, Fire 17 dodge)

**Date:** 2026-12-05 · **Branch:** `vfx-fire` (stacked on `vfx-air`, PR #24) · **Status:** built, Mac captures; not seen on the iPad; no benchmark (owner: later, with all VFX)

[Design](../superpowers/specs/2026-12-05-fire-vfx-design.md) · [plan](../superpowers/plans/2026-12-05-fire-vfx.md) · [provenance](../../godot/vfx/fire/PROVENANCE.md)

## What was built

The owner's pick: every Fire move, with the Flame Jet dodge (ElementWeaver-Visual-Experiment `28683b2`), presentation only. No change to `crates/`, the pack or gameplay values.

| Move | Lab effect | Driven by |
|---|---|---|
| F01 fireball, F02 roundhouse sweep, F03 twin fireballs fusing | Fire 14 (Approved) | each strike action's first tick, at the player along the aim; the lab lead-in compressed onto the windup (4, 4, 6), commit on the first active tick; F01 strikes 160 px out; F03's fused ball follows the `fire_wave` and blooms where it ends |
| Burning marks | Fire 14 | each `heat_patch` and `ember_patch` field, following it (Carry), burning down when it ends |
| F04 Flame Rampart | Fire 15 | each `flame_rampart` field: the lab's open curve fitted to the 280 px line, bulging away from the caster, dying down with the field |
| F05 Vent | Fire 15 | `fire_vent`: the hot field the core ends on the active tick flashes over where it was (a curtain rolls forward and along itself); with none, a small flashover at the aim point |
| F06 Solar Inferno | Fire 15 | `ult_fire`'s windup swirls round the player; each `inferno_front` field carries the rolling front across its 520 px line; its wake is the `ember_patch` marks |
| FH01 Dragon's Breath | Fire 16 | `fire_strike_heavy`: gathers on tick 0, commits on 8, steers while held, stops when Active ends (16) or on release |
| FD01 Flame Jet | Fire 17 | the shared `dodge` (Fire's): jets opposite the travel from tick 0, cut at the lunge's end (8) |

How it draws: one shared flame system (`godot/vfx/fire/flame.gd`, the Fire 15 stage's particle core) in the overlay's SubViewport; every move only emits into it. Flame and emitters step once per game tick, so pause holds the fire. The flame's density buffer mirrors the overlay camera and renders only while flame or smoke lives. `--no-fire-vfx` turns Fire off and brings back the 2D shapes of `fire_wave`, `heat_patch`, `ember_patch`, `flame_rampart` and `inferno_front`.

## Limits

- The Vent's contraction plays just after the core's burst (a quarter second), because the source is known only when the core ends it.
- The Inferno front is the lab's flame stretched over a line almost three times wider, at 1.5 times the emission: thinner than the lab.
- Fire moves at 60 Hz on a 120 Hz screen (the lab's emission is per 60 Hz frame).
- F01's fireball leaves no mark: in the game only fields burn.
