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
3. **The puddle (owner: 2a).** Water 22's laid-down sheet plays as the splash settles, then fades into the game's own wet-ground look. Water Sphere's landing spawns a real `wet_ground` field, and that look is drawn where that field is. So what you see always matches the puddle that reacts.
4. Screen moments as approved: the freezes, impact frames, white flash, darkening, Void's lens bend and the camera zoom.
   - Each is a feel setting with the approved look as the default (owner preference: configurable, with defaults).
   - A freeze briefly holds the whole game, the simulation included, so the picture and play stay in step.
   - A freeze must not drop held input. `set_paused` sends ClearInput, which now cancels a charge; the freeze must not use it.
5. Camera shake goes through the existing trauma path (`feedback.trauma`), like the fusions.
6. The caster's pose comes from the existing hero poses (`godot/character/hero_pose.gd`), keyed by the new action names.
7. Cost (owner: 1a): the effects are ported as approved, with no cut in counts or look. Then the hot paths that go over the 2 ms script budget on the Mac are sped up: packed arrays, MultiMesh, or the GPU. The iPad check at the PR is "no frame drop", and any effect that drops frames there gets the same treatment.

## Non-goals

- The lab's enemy reactions: being swallowed and shrinking, tumbling, lying on their backs, being electrocuted. The core moves the enemies and the jelly layer draws them; Void's pull already drags them in.
- New caster animation or a rig.
- Changing damage or knockback. Timings change to the lab's (below).
- Effects for the old moves, and any new spells.

## Anti-goals

- The effect and the game disagreeing: a landing drawn somewhere other than the burst, or a charge level shown that wasn't reached.
- A Void that looks less than the lab's.
- A freeze that eats or cancels the player's held input.
- A frame-rate drop on the iPad from the full-screen passes.

## Timing: the lab's wins (owner)

Owner: "I like the void a lot, so make sure the vfx is close, and the charging levels is curated, so make sure the timing is close too."

So where M6.5a's numbers differ from the lab's, the pack data changes to the lab's. The effect then plays the lab's timeline unchanged, driven by the game's state. A tap still casts Lv 1.

| Spell | M6.5a | M6.5b (lab) |
|---|---|---|
| Void | windup 10; field 174 ticks, burst on its last tick (173) | windup 26 (the lab's cast); field 186 ticks: draw 174, then the 12-tick crush; burst at 185 (the thunderclap, lab tick 212) |
| Water Sphere | levels at 0 / 90 / 180; flight 36 every level; ring 85 / 130 / 180 px | levels at 0 / 90 / 180 (unchanged); flight 38 / 46 / 56 (one fly field per level); ring 85 / 135 / 180 px |
| Lightning | levels at 0 / 120 / 180; throw windup 4; flight 10; strike 110 / 160 / 210 px | levels at 0 / 120 / 190 (the javelin is drawn reaching Lv 1 at 60, as in the lab; a tap still casts Lv 1); throw windup 10 (the lab's wind-up); flight 11 / 10 / 9; strike 109 / 160 / 218 px (lab 1.7 / 2.5 / 3.4 m at 64 px) |

Each spell's damage and knockback stay as they are. Lightning Lv 3's knockback stays under the wall-tunnelling limit (860). The core's spell tests follow the new numbers.

The freezes (Void 10 ticks at the crush; Water 3 / 5 / 8 and Lightning 3 / 5 / 12 at impact) hold the whole game while "Big hits" is on, as in the lab.

**Void is the owner's favourite.** Its port is the closest of the three, beat for beat with the lab's clip. Any cut in it is the owner's to approve.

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
