# 0025 · Water VFX in play (Water 08, W04-W06)

**Date:** 2026-12-05 · **Branch:** `vfx-water-08` · **Status:** built, Mac captures; Water 08 placement confirmed on the iPad by the owner; size and volume to be tuned at a later owner review; no benchmark (owner: later, with all VFX)

Designs: [Water 08](../superpowers/specs/2026-12-05-water-08-integration-design.md) · [W04-W06](../superpowers/specs/2026-12-05-water-abilities-vfx-design.md). Plans: [Water 08](../superpowers/plans/2026-12-05-water-08-integration.md) · [W04-W06](../superpowers/plans/2026-12-05-water-abilities-vfx.md).

## What was built

Every Water move with an approved lab effect (ElementWeaver-Visual-Experiment `28683b2`) now shows it in play, presentation only. No change to `crates/`, the pack or gameplay values.

| Move | Lab effect | Driven by |
|---|---|---|
| W01-W03 basic combo | Water 08 | the player's action and action tick (`water_chain.gd`): holds between strikes, dissolves when the chain stops, pauses with hitstop |
| W04 Rising Spring | Water 10 | each live `spring_pool` record |
| W05 Draw | Water 12 (on Water 11) | a drawn `spring_pool` / `rain_pool` / `flood_water`: the blob rides the live field, then shows the landed pool; an empty Draw shows the pulse at the aim point |
| W06 Torrential Dominion | Water 09 | the live `torrent` (gathering over the aim point during the windup), with the live rain pools and floods as its own |
| Small pools: W03 `wake`, Water dodge `ski_pool` | Water 10's pool surface, already settled (owner: they had no texture) | each live record; Draw turns them into the blob |

The W03 breaker is reshaped for the top-down view (owner: "looks ugly"; chose reshaping over tilting the camera): `water_fx.top_down` makes it a crescent whose ends taper and trail, with no cut end face, a foam lip, soft lobes instead of the lab's fine jitter and a lighter back. Off, it is the lab look.

How it draws: `godot/vfx/water/water_view.gd` is a transparent SubViewport over the 2D game, under the HUD. Its top-down orthographic camera follows the canvas transform the game draws with (shake, limits and smoothing included), and it renders at the window's height with the visible area's shape (the iPad renders about 1.6x the logical screen). `water_fields.gd` keeps one effect per live Water field and frees it when the field ends. `--no-water-vfx` turns it all off and brings the placeholders back.

## Changes to the copied lab files

- All: `res://` paths, a header line naming the source.
- `spring.gd`: `AT`, `RADIUS`, `LIFE` became settable. `draw.gd`: `FROM`, `TO`, `SPEED`, `POOL_AGE` became settable. `storm.gd`: the optional mist path. Shaders: include paths only.

## Limits

- The 2D circles of `spring_pool`, `rain_pool`, `flood_water`, `torrent`, `wake` and `ski_pool` are hidden while the effects are on, and `tide_crest` while the breaker shows: if an effect failed, those zones would be invisible.
- No Spring beads before its pool exists and no Draw ball-up before the pool moves (0.1 s each).
- The top-down camera reads height (the breaker, the blob) less than the lab's angled view.
- Rain pools carried off the storm's floor are not drawn. Other wet fields keep their 2D look when drawn.
- The Water heavy (WH01) and dodge (WD01) have no lab effect yet.
- No mist bake in the game project (the lab's optional AetherFX texture): the effects warn and draw without it.

## Bugs found on the Mac captures (each test RED → GREEN)

- Overlay on the iPad drawn ~1.6x too large from the corner (texture pixel size): sized in logical units.
- Draw blob lagging the pool (~70 px): started before the field moved, so its speed read 0.
- Landed Draw pool invisible: off the effect's floor plane; nodes now centred on the trip.
- Storm pools offset 340 px and clipped: the storm floor works in its centre's frame.

## Final review fixes (fresh reviewer; each test RED → GREEN)

- A world change drops every water effect (the new world's tick restarts at 0, so a storm could replay).
- The dissolving combo stays at the player's last spot on death (it jumped to the world origin).
- The overlay follows the camera in the same frame (it lagged ~5 px at walk speed).
- A re-Draw of a pool in flight takes the new path; no false "nothing drawn" pulse.
- The `tide_crest` circle shows whenever the breaker does not (a fast re-combo hid a crest that still hit).

Deferred minors: pools over 16 across overlapping storms; a landed pool moved by Air Carry stays drawn at the old spot; an interrupted ult windup drops its cloud without a fade; sub-tick fraction drift; one misplaced doc comment; a mist warning per effect.

## Checks

`scripts/check.sh` (includes `godot/tests/water_vfx_test.gd` and `godot/tests/water_main_test.gd`). Dev captures (need a window): `godot/tests/water_capture.gd`, `godot/tests/water_abilities_capture.gd`.
