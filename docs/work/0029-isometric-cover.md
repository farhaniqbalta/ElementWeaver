# 0029 · Isometric arena cover and iPad install

**Date** 2026-12-08 · **Branch** `experiment/isometric-vfx` (merged by #26; now M6.2, `m6.2-isometric`) · **Status** Cover fix verified on Mac. Build installed and launched on iPad.

The prototype branched from `main` at `d5b0e92`. Commit `a8a7f90` introduced the isometric view, and merge `6e2c77a` brought in Water, Earth, Air and Fire VFX. Walls now rise 56 projected units and pillars 72, up from 24 for both. Cover hides pawns behind it while leaving pawns in front visible. Arena collision footprints and gameplay rules are unchanged.

The [rendered cover test](../../godot/tests/isometric_cover_test.gd) reproduced the overlap and verified both sides of a wall and a pillar in Godot’s Mobile renderer on Mac. The Godot input, feedback, and four elemental integration checks also passed. Xcode automatically renewed the development provisioning profile. After the owner verified the developer on the iPad, the updated build launched and its process was confirmed running. The profile expires December 15 at 7:23 p.m. Melbourne time. Device playtesting and performance measurements are pending.

## Open visual issues

- ~~Flame Rampart can draw over a wall because the spell overlay does not share cover depth.~~ Fixed by depth stand-ins ([work/0032](0032-isometric-depth-composition.md)).
- Crowded pawns draw in entity-slot order and can overlap in the wrong depth order.
- Equal-duration up and right inputs covered equal ground distance. Up traveled half as far on screen because the projection compresses depth.
