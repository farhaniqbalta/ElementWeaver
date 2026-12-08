# 0030 · Isometric Water and Air VFX

**Date** 2026-12-08 · **Branch** `experiment/isometric-vfx` (merged by #26; now M6.2, `m6.2-isometric`) · **Status** Verified on Mac and installed and launched on iPad.

- Integrated Water 13 Raging Current and Water 14 Water Ski from the visual lab. The heavy ring follows the held action and aim. Bolts follow live projectile records, and Water Ski follows the dodge and its deposited pool. The game still owns the projectile paths, collisions, and field lifetimes.
- Moved flat water surfaces into a ground pass beneath actors and cover. The same orthographic camera framing keeps the ground and raised effects aligned while the camera moves.
- Reduced Air effect height to 60% of the previous scale, tightened the strike veils, and faded the wind ribbons. Cyclone and Tempest fit the live field radii. Attack ranges and collision rules are unchanged.

Water and Air VFX tests, the input test, and the Earth and Fire main-scene checks passed. The Mac Mobile renderer showed the Raging Current ring, Water Ski, the pawn above its puddle, and a more readable Cyclone. A newly signed release was installed and its process confirmed running on the iPad. Device playtesting and performance measurements are pending.

Large raised effects can still obscure enemies (pawns in front of an effect: fixed by [work/0032](0032-isometric-depth-composition.md)). For Earth, the proposed follow-up is to put ground debris below actors, let the impact briefly cover characters, and show a thin enemy silhouette through persistent solid rock. Water bolt hit splashes use the last known projectile position plus one step because the bridge does not expose the exact impact point.
