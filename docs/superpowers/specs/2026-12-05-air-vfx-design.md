# Air VFX integration — design

**Status:** approved by the owner and implemented (2026-12-05); see [work/0027](../../work/0027-air-vfx-integration.md). Branch `vfx-air`, stacked on `vfx-earth`.

## Intent

Put Air's lab effects into the game the way Water and Earth went in: one shared 3D overlay over the 2D game, driven by live game state on game time, switchable (`--no-air-vfx`). The owner chose **Silk Veil for the combo plus the Living Current kit for everything else** (all Pending in the lab; the approved Air 01 dome is not used).

| Move | Lab effect (ElementWeaver-Visual-Experiment `28683b2`) | Driven by |
|---|---|---|
| A01 Wind Sweep, A02 Air Dome, A03 Spiral Gale | Air 05 Silk Veil (shapes 0, 1, 2) | the player's `air_strike_1/2/3` actions |
| A04 Wandering Cyclone | Air 06 move 0 | each `cyclone` field (its live position is the cyclone's centre) |
| A05 Carry | Air 06 move 1 | the player's `air_carry`, linked to the nearest mobile field it can carry (its live trail) |
| A06 Tempest | Air 06 move 2 | each `tempest` field (eye on the field) |
| AH01 Heaven's Breath | Air 07 (driver API) | the player's `air_strike_heavy` channel |
| AD01 Whirling Sphere | Air 08 (driver API) | the player's `air_dodge` |

**Goals:** every Air move shows its lab effect where and when the game acts; pause holds them; world change clears them; `--no-air-vfx` restores the 2D shapes.

**Non-goals:** no gameplay, pack or core change; no new lab art; no benchmark; no caster body or palm poses (the game has no body; palms default to the player's position).

## Approach

Air 07 and 08 are driver-ready (like Earth 15/16). Air 05 and 06 are single showreel scripts (`stage.gd` with `seek(t)`); their per-move bodies are pure shader inputs, so each move is extracted into a small effect node that builds the move's mesh and materials exactly as the stage does and exposes `sample(...)` with the stage's uniforms. Lab files are copied to `godot/vfx/air/` with path edits; the extraction keeps the stage's constants. One driver `air_fx.gd` joins `earth_fx.gd` in the shared overlay.

## Fit to the game

- **Scale:** the Air lab is 100 px per unit; the overlay is 64, so Air nodes sit under a root scaled 100/64. Local +X is the aim in Air.
- **Clock:** shader `life`/`age` from game ticks. The combo's gather (0.32–0.40 s) is longer than the game's 3–5 tick windups, so as with Earth the lead-in is mapped onto the windup by key beats (release on the first active tick), then 1:1.
- **A03:** drawn from the cast point along the aim (the lab's column), not following the `gale_column` projectile; the column spans about the projectile's travel.
- **A04 / A06 lifetimes:** the cyclone lives 150 ticks (lab body 200), the tempest 601 (lab 340). The body holds while the field lives, then the lab's break-up plays from the field's end.
- **A05:** Carry has no field of its own. The link trail follows the nearest carryable field (the pack's `mobile` + `on_carry` fields, e.g. `gale_column`) within 300 px in the aim's 90° sector on the active tick; with none, it links to the core's standalone gust 300 px along the aim (an empty trail collapses the lab body onto the caster).
- **Refraction / haze passes** read the screen; in the transparent overlay there is nothing to bend. Kept if they look right on the Mac captures, dropped otherwise (recorded).
- **Particles:** the lab's leaves, grit, dust and vapor sheets are generated (untracked in the lab, present locally); they are copied in, so every effect keeps its particles. (Corrected after approval: the draft said they were missing.)
- **2D shapes** hidden with Air on: `cyclone`, `tempest`, `heaven_breath`. `gale_column` keeps its 2D shape: Carry can send the projectile away from where A03's column stands.

## Testing

Headless: extraction (each move node builds, samples its whole life), placement and turn, beats, pause hold, field lifecycles (early end breaks up, two at once), Carry's link, channel and ride lifecycles, world change. In-game test like `earth_main_test.gd`. Mac captures of every move.

## Calls I made (owner may correct)

- Combo lead-ins compressed onto the game's short windups.
- A03 from the cast point, not riding the projectile.
- Particles kept (the sheets exist); refraction kept only if it works in the overlay.
- The gale projectile keeps its 2D shape (it can be carried away from the column).
- No caster poses.
