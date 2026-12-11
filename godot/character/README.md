# Player character: Hero 02 · astral wanderer (M6.4d)

Ported from the Visual-Experiment lab (`spike/hero-02-astral-wanderer`, concept A); only `res://` paths and
the stage code changed. Original, built in code: no third-party assets.

- `hero_props.gd`: the robe (a swept surface of revolution with a pointed hood) and the scarf ribbon (lab `props.gd`).
- `robe.gdshader`: felt cloth, element hem band and clasp, the hood's starry face and eyes.
- `hero.gd`: builds the wanderer (robe, scarf, two floating hands with halos, shadow, element ground glow); `apply(pose, colour, time)`.
- `hero_pose.gd`: one move vocabulary for every element (strike, finisher, heavy, cast, ultimate, dodge, ride; swap and
  hit reactions) as key tables over each action's own phases from the pack. Pure; `tests/hero_pose_test.gd`.
- `character_view.gd`: the transparent SubViewport the hero (and the enemies' jelly layer) render in, laid out like the 2D world.

M6.4a's Quaternius rig and clip kits were removed in M6.4d (owner: simplify the character; faster timing).
