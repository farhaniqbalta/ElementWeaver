# M6.5b · Spell effects from the lab — design (2026-12-19)

Branch `m6.5b`, from `m6.5a`. PR into `m6.5` once #39 (M6.5a) is merged.

## Intent

M6.5a made Control, Manipulate and Ultimate spell slots holding Void, Water Sphere and Lightning, drawn as placeholder discs. The owner now wants the lab's effects on them ("apply the new vfx"). It is the same kind of port as M6.4f, where the fusion effects were brought into the game.

| Spell (game) | Lab effect | Lab status | Lab files |
|---|---|---|---|
| Void | Air 12 · Vacuum | Approved | `lab/spikes/air-12-vacuum/` (`vacuum_fx.gd`, `lens.gdshader`, `wind.gdshader`) |
| Water Sphere | Water 22 · Charged Water Orb, impact variant A | Approved | `lab/spikes/water-22-charged-orb/` (`orb_fx.gd`, `water.gdshader`, `floor_fx.gdshader`) |
| Lightning | Lightning 06 · Thunder Javelin | Pending; latest build used (owner rule: "for pending spike, use latest spike") | `lab/spikes/lightning-06-thunder-javelin/` (`javelin_fx.gd`, `bolt`, `glow`, `magic_circle`, `post`, `scorch` shaders) |

The lab repo is `/Users/user/VSCode/Projects/ElementWeaver-Visual-Experiment` at `8101e31`. The spike docs are in `docs/spikes/`.

## Goals

1. Each spell shows its lab effect in play, following the game's state:
   - **charge:** the player's current action is the charge action (`water_sphere` or `lightning`) and its `t`; the level is read from the game's thresholds;
   - **throw and flight:** from the cast to the landing field, `*_fly_N`, whose age runs 0 → lifetime;
   - **impact and aftermath:** at the fly field's end;
   - **Void:** its whole life follows the `void` field's age (0 → 174) and its collapse burst.
2. The placeholder discs are hidden while the effect draws: `void`, `water_sphere_fly_*`, `lightning_fly_*`, and `scorch_*`, since the javelin draws its own scorch.
3. Screen moments as approved: the freezes, impact frames, white flash, darkening, Void's lens bend and the camera zoom.
   - Each is a feel setting with the approved look as the default (owner preference: configurable, with defaults).
   - A freeze briefly holds the whole game, the simulation included, so the picture and play stay in step.
   - A freeze must not drop held input. `set_paused` sends ClearInput, which now cancels a charge; the freeze must not use it.
4. Camera shake goes through the existing trauma path (`feedback.trauma`), like the fusions.
5. The caster's pose comes from the existing hero poses (`godot/character/hero_pose.gd`), keyed by the new action names.
6. Cost: each effect stays within the 2 ms script budget per frame on the Mac (the M6.4f budget), and on the iPad at the PR.

## Non-goals

- The lab's enemy reactions: being swallowed and shrinking, tumbling, lying on their backs, being electrocuted. The core moves the enemies and the jelly layer draws them; Void's pull already drags them in.
- New caster animation or a rig.
- Changing any spell's gameplay numbers or timings. The effect follows the game; where the lab's timing differs, the game wins (below).
- Effects for the old moves, and any new spells.

## Anti-goals

- The effect and the game disagreeing: a landing drawn somewhere other than the burst, or a charge level shown that wasn't reached.
- A freeze that eats or cancels the player's held input.
- A frame-rate drop on the iPad from the full-screen passes.

## Where the lab and the game differ (the game wins)

- **Void:**
  - the lab's cast is 26 ticks, the game's windup 10;
  - the void lives 174 ticks in both;
  - the lab's crush is 12 ticks and then the clap; the game's burst fires on the field's last tick (emit at 173), so the crush plays into the burst.
- **Water Sphere:**
  - levels at 0, 90 and 180 ticks (same as the lab);
  - the game's flight is 36 ticks (the fly field's life), so the lab's arc is fitted to that;
  - the ball starts at the caster and lands at the fly field's position.
- **Lightning:**
  - levels at 0 (a tap), 120 and 180 in the game, against 60, 120 and 190 in the lab;
  - the game's level action has a 4-tick windup against the lab's 10-tick wind-up;
  - the flight is 10 ticks in the game, 9 to 11 in the lab.
- **Scale:** the lab works in metres (Air 12 and Lightning 06 at 100 px a unit, Water 22 at 64 px a unit). The ring and strike radii must match the game's burst radii:
  - Water Sphere 85, 130 and 180 px;
  - Lightning 110, 160 and 210 px;
  - Void's pull 192 px.

## Approach

**Chosen** (the only sensible one; it is how M6.4f was done): an overlay driver plus one effect script per spell, ported closely from the lab. The driver sits beside `fusion_fx.gd`, in the `water_view` overlay (the transparent 3D SubViewport in the game's camera).
- It reads the field records, the player dict (`action`, `t`, `aim`, `aim_point`), and the spawn and end events.
- It starts, follows and ends an effect.
- It hands its shake to main.

The full-screen work goes in one screen pass over the final frame: Void's lens, darkening, impact frames, the flash, Lightning's `post`, and the zoom. It is a new `canvas_item` pass with `hint_screen_texture`, on a CanvasLayer above the game and the overlay; the lab's `lens.gdshader` and `post.gdshader` (both `canvas_item`) are the starting point. The game's existing `hint_screen_texture` shaders are spatial and sit inside the overlay viewport, so they see only the overlay, not the final frame.

**Considered:**
- **Baked flipbooks or videos of the lab clips.** Cheap to draw, but they can't follow play (aim, distance, level, a cancelled charge). Dropped.
- **Rewriting each effect from scratch in a game-native style.** Loses what the owner approved. Dropped.

## My calls (owner to check)

- **Feel settings:** one Settings toggle, "Big hits: on/off", covers the freezes, the impact frames, the white flash and the zoom; it is on by default. Off is also the low-flash choice that the lab's Air 12 notes ask for. The lens and darkening stay always on. Shake keeps its existing setting.
- **Lightning's ground bolts:** they jump to the enemies inside the strike radius on the landing tick. That is the burst's own test, so they match who was hit. The driver gets enemy positions from the entity snapshot main already reads. Only the enemies' own electrocuted look is left out (non-goal).
- **Order:** Void, then Water Sphere (both approved), then Lightning (pending). Each spell is a separate commit, and the branch is installable after each one.
- **Sound:** none (nothing in the game has sound yet).

## Constraints

- Godot 4.7 Mobile renderer on the iPad. The lab runs GL Compatibility, so shaders may need small changes.
- Rust stays authoritative. The effects only read state; a freeze only holds the clock in main.
- Light testing (owner):
  - per effect, a headless or windowed unit test like `fusion_vfx_test`;
  - one in-game test casting all three spells through play, like `fusion_main_test`: the effect script is present, the placeholder hidden, shake > 0, and the overlay visible;
  - no `check.sh`.
- Bench only what changed: script time per effect on the Mac, and one iPad run at the PR.

## Left to the builder

- **Driver structure:** whether to extend `fusion_fx.gd` into a general field-effect driver or add a `spell_fx.gd` beside it.
- **How the charge and throw link to the landing field:** for example, the fly field's spawn event names its parent action serial (the `spawned` map in main).
- **The screen pass:** where it sits in the node tree, and how zoom is done (camera or screen scale about a point).
- **Hero pose mapping** for `void`, `water_sphere*` and `lightning*`.
- **Freeze:** how main holds the clock (for example, skip `sim.advance` for N frames and keep input).
