# Fire VFX integration — design

**Status:** approved by the owner and implemented (2026-12-05); see [work/0028](../../work/0028-fire-vfx-integration.md). Branch `vfx-fire`, stacked on `vfx-air`; its PRs go to `vfx-integration`.

## Intent

Put Fire's lab effects into the game the way Water, Earth and Air went in: the shared 3D overlay, driven by live game state on game time, switchable (`--no-fire-vfx`). The owner chose **every Fire move, with the Flame Jet dodge**:

| Move | Lab effect (ElementWeaver-Visual-Experiment `28683b2`) | Lab status | Driven by |
|---|---|---|---|
| F01 fireball, F02 roundhouse sweep, F03 twin fireballs fusing | Fire 14 Sunforge Groundshot (its moves live on in Fire 15's stage) | Approved | `fire_strike_1/2/3` |
| Burning impact marks | Fire 14 marks | Approved | each `heat_patch` field (the mark lives as long as the field: "mark duration left to integration") |
| F04 Flame Rampart | Fire 15 | Pending | each `flame_rampart` field |
| F05 Vent | Fire 15 | Pending | `fire_vent` and the source it vents |
| F06 Solar Inferno + burning wake | Fire 15 | Pending | `ult_fire`, then the `inferno_front` field and its `ember_patch` wake |
| FH01 Dragon's Breath | Fire 16 (driver API) | Pending | `fire_strike_heavy` |
| FD01 Flame Jet | Fire 17 (driver API) | Pending | the shared `dodge` while Fire is the active element |

**Goals:** every Fire move shows its lab effect where and when the game acts; pause holds the fire; world change clears it; `--no-fire-vfx` restores the 2D shapes.

**Non-goals:** no gameplay, pack or core change; no new lab art; no benchmark (owner: later, with full VFX); no caster body or poses (the stage's fist, foot and palm paths are kept as emitter paths).

## How Fire differs

Water, Earth and Air are meshes and shaders. Fire is one particle system: up to 3000 flame "puffs" simulated in GDScript, drawn as additive tongues into an offscreen density buffer (its own SubViewport and a camera that mirrors the scene's), coloured by one fire-ramp composite, plus smoke, embers, fireballs, scorch marks and a fire light. Every Fire move only *emits* into that one system.

## Approach

One shared flame system in the overlay, all Fire moves feeding it. The core is Fire 15's stage particle code (puffs, crest and ring-head behaviours, fireballs, marks, smoke, embers, density buffer, composite, light), extracted into `flame.gd` and stepped by game-tick deltas, not real time, so pause holds it. Each move becomes an emitter that replays the stage's emission for its move on a game-derived move clock, in caster space (lab: metres, caster at the origin facing +X), placed and turned by the player's position and aim at the cast. Fire 16 and 17 already have driver APIs; they are pointed at the shared flame system instead of creating their own. Driver `fire_fx.gd` joins `earth_fx` and `air_fx` in the overlay.

Rejected: one flame system per effect (several offscreen buffers and composites, several thousand-particle caps) and re-authoring Fire as meshes (new art; the owner approved this flame).

## Fit to the game

- **Scale:** about 30 px per metre (Fire 14 to 17); Fire nodes sit under a root scaled 30/64. The density buffer's camera copies the overlay's orthographic camera every frame, and its viewport follows the overlay's size.
- **Clock:** move clocks come from game ticks. The lab's lead-ins (F01 0.22 s, F02 0.25 s, F03 0.3 s, F06's rotational windup) are longer than the game's windups (4, 4, 6, 20 ticks), so, as for Earth and Air, the lead-in is compressed onto the windup and the commit lands on the first active tick. Hitstop holds the move clock.
- **F01:** the fireball strikes the ground at the hitbox's far edge (160 px) instead of the lab's 6 m. It blooms but leaves no lab mark: in the game only `heat_patch` and `ember_patch` fields burn, and a mark with no field would look like a hazard that does nothing.
- **F02:** the lab sweep already reaches about 125 px (hitbox 120 px): unchanged.
- **F03:** the twin palm balls fuse ahead of the player; the fused ball then follows the `fire_wave` projectile; the burning mark is the `heat_patch` the strike spawns 220 px ahead.
- **Marks:** one burning mark per `heat_patch` / `ember_patch`, following the field (Air can carry heat patches) and burning down when the field ends.
- **F04:** the open curved curtain is fitted to the `flame_rampart` line (280 px), centred on it, concave toward where the caster stood; it dies down when the field ends.
- **F05:** the vented source is the hot field the core ends on the vent's active tick (exact, without re-running the selection); the lab's contraction and flashover play where it was. With no source, a small flashover at the aim point (the core's standalone effect). (Corrected after approval: the draft used the Manipulate preview during the windup, which can disagree with a drag's final aim.)
- **F06:** the windup's flames swirl round the player; the front follows the `inferno_front` field, sized to its 520 px line; its wake is the `ember_patch` marks.
- **FH01:** channel on the heavy, commit at tick 8, steer while held, burn out when Active ends (tick 16) or on release when held (Air's rule).
- **FD01:** jets on the dodge's lunge (ticks 0–7), opposite the travel, cut out when the lunge ends.
- **2D shapes** hidden with Fire on: `fire_wave`, `heat_patch`, `ember_patch`, `flame_rampart`, `inferno_front`.
- **Light:** the fire light joins the overlay's lighting (it also warms Earth's rocks nearby).

## Testing

Headless: the shared flame system steps only on ticks (pause holds, no real-time drift); each emitter fires on its beat and places its fireball, crest, curtain or front where the game acts; marks follow their fields and burn down; Vent picks the same source as the game; channel and jet lifecycles; world change clears every particle. In-game test like `air_main_test`. Mac captures of every move.

## Calls I made (owner may correct)

- One shared flame system; Fire 16/17 use it instead of their own.
- Lab lead-ins compressed onto the game's windups.
- F01 and F03 strike where the game hits, not at the lab's 6 m and 5.5 m.
- Marks last as long as their fields (heat patch 7 s, ember patch 6 s).
- The Rampart curtain is stretched to the 280 px field.
- The heavy and the dodge end with Active and the lunge, as the game's own wind and push do.
