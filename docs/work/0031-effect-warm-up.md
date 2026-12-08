# 0031 · M6.2a: effect warm-up at start

**Date** 2026-12-08 · **Branch** `m6.2a-effect-warm-up` (PR #30 into `m6.2-isometric`; was `experiment/isometric-warmup`, #28) · **Status** Verified on Mac. Device measurement pending until after the owner's next updates.

The owner reported that the game lags the first time each elemental effect appears. The cause is first-use setup:
- Each effect's shaders are compiled the first time something draws with them.
- Each effect builds its meshes when it is created.

Later casts reuse both, so only the first cast stalls.

## Change

- **Warm-up at start:** `water_view.warm_up()` creates one of every effect the drivers create on a cast (`WARM_UP`). It shows all of their parts (hidden meshes, and empty multimeshes given one copy) and lights the shared flame system. It draws both effect layers for four frames, then frees everything.
- **Fire:** Dragon's Breath and Flame Jet draw nothing of their own; they feed the shared flame system, which the warm-up lights.
- **Loading cover:** `main.gd` runs the warm-up at start behind a "Loading…" cover, with the game clock paused.
- **Tests:** [`warm_up_test.gd`](../../godot/tests/warm_up_test.gd) checks that the cover is up and the game holds still during the warm-up. Afterwards it checks that the cover is gone, every warm-up effect is freed, the overlay idles and the game runs. It fails when the warm-up is removed, and it is in `scripts/check.sh`.
- **First-cast timing:** `--bench --bench-mode=firstcast` runs with `scripts/bench-ios.sh` on a dev build.
  - It casts each element's combo, heavy, control, manipulate and dodge twice in one launch, with two dummies ahead.
  - It records the worst frame in the second after each press.
  - Ultimates are included: dev builds fill the meter with the debug pulse on a dummy first.

## Mac result

Worst frame in ms after each first cast, measured on a Mac at 60 Hz (a normal frame is about 17 ms). The shader cache was cleared before each run to match a first launch.

| Move | Before: first | After: first | After: again |
| --- | --- | --- | --- |
| Water heavy (Raging Current) | 1245 | 48 | 18 |
| Water dodge (Water Ski) | 1174 | 48 | 17 |
| Air heavy | 164 | 33 | 44 |
| Earth, Air, Water combos | 115–119 | 22–36 | 17–35 |
| Air control, Air dodge | 112–114 | 30–37 | 29–31 |
| Fire combo | 38 | 50 | 17 |

Most other first casts now cost the same as a repeat. Fire combo and the Water heavy and dodge still cost about 30 ms more the first time, probably from building meshes in GDScript.

## Ultimates (2026-12-08)

The owner reported that the first ultimate still lagged in real play. With the warm-up as above and a cold shader cache, the **Fire ultimate cost 1,019 ms the first time** (15 ms again).

- The cause: the warm-up drew the flame system's flames, but never its smoke, embers or scorch marks. Those appear only as flames die or a front ends, and the Inferno is the first move that makes them all at once.
- The fix: `flame.warm()` lights one of each during the warm-up (`water_view.warm_up` calls it instead of a muzzle flash), behind the same loading screen.
- `warm_up_test` now checks that every part of the flame system draws during the warm-up. It fails on the old warm-up.

Worst frame in ms after each first ultimate, cold cache, Mac:

| Ultimate | Before: first | After: first | After: again |
| --- | --- | --- | --- |
| Fire (Inferno) | 1019 | 24 | 14 |
| Earth | 57 | 43 | 7 |
| Water | 22 | 23 | 23 |
| Air | 14 | 11 | 11 |

These are single runs. Smaller first-time hitches remain: Fire heavy 85 ms, Water heavy 48 ms and Water dodge 39 ms, each about 7–11 ms on repeat. They are a few frames each and weren't chased.

## Not done

- **Godot's shader baking:** the export setting `shader_baker/enabled` baked nothing, in both the headless and the windowed export. Our effects build their materials in code, which it likely doesn't cover. The setting was reverted.
- **Not covered by the warm-up:** the Earth spike detail tiers, and whatever causes the remaining hitches of a few frames listed above.
- **Not measured on the iPad.** That runs together with the next benchmark.
