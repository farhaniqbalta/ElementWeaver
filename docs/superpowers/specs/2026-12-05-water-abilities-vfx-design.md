# Water abilities VFX (W04, W05, W06): design

Status: approved by the owner 2026-12-05 ("okay go", option 2: live pools drive the effects); built ([work/0025](../../work/0025-water-vfx-integration.md)). Owner: Water 08 sits on the caster on the iPad; size and volume to be tuned at a later review.

## Intent

Every Water move with a lab effect looks like the lab in play, on the Water 08 overlay (`godot/vfx/water/water_view.gd`). Presentation only.

| Move | Lab spike (ElementWeaver-Visual-Experiment `28683b2`) | Game data |
|---|---|---|
| W04 Rising Spring | Water 10 `water-10-rising-spring` | `water_surge` → `spring_pool` r 90, 420 ticks |
| W05 Draw | Water 12 `water-12-draw-blob` (on Water 11 `draw.gd`) | `water_draw`; a wet field moves to the aim point while its record's `drawing` is 1 |
| W06 Torrential Dominion | Water 09 `water-09-torrential-dominion` | `ult_water` → `torrent` r 300, 721 ticks; emits `rain_pool` (r 70) and `flood_water` (r 90) |

Non-goals: the Water heavy (WH01) and Water dodge (WD01) have no lab effect and keep their placeholders. No benchmark (owner: later, with all VFX). No gameplay, pack or `crates/` change.

## Approaches

1. Copy each effect and anchor it once at cast. Least work, but the lab's hard-coded distances and speeds (spring at 220 px, Draw at 200 px/s, ult at 340 px) are out of date with the pack, a drawn pool leaves its visual behind, and a drawn rain pool shows twice.
2. **Chosen:** the live phenomena records drive the effects. One manager keeps one effect per live field (index, generation) and frees it when the field ends. The lab code keeps the whole look; only its positions and timings become inputs.

## Design

- **Spring** (`spring_pool`): the effect is placed so its pool sits on the field; clock = 6 + field age.
- **Draw** (any `spring_pool`, `rain_pool` or `flood_water` whose `drawing` turns 1): a blob effect starts from the field's position, heads for the player's aim point, and its clock is set from the live distance travelled, so it stays on the real field whatever the speed. After it lands it shows the pool until the field ends. The field is never drawn by its spring or storm again. A `water_draw` that draws nothing shows the lab's empty pulse at the aim point.
- **Storm** (`torrent`): placed so its centre sits on the field; clock = 24 + field age, running on after the torrent ends until the lab's end (1180). Its rain pools and floods are the live `rain_pool` / `flood_water` records instead of its own schedule. During the 24-tick windup it gathers over the player's aim point.
- **Placeholders:** the 2D circles of `spring_pool`, `rain_pool`, `flood_water` and `torrent` are hidden while the effects are on (as `tide_crest`). Risk: if an effect fails, those wet zones are invisible; `--no-water-vfx` restores them.
- **Copies:** lab files copied to `godot/vfx/water/{spring,draw,storm}/`. Changes beyond paths, each listed in the work note: positions, speed, radius and lifetimes become instance variables set before the effect enters the tree.

## Left to the builder

Matching a field to its windup, the frame clock fraction, effect node layout.
