# Fire VFX provenance

Copied from ElementWeaver-Visual-Experiment `28683b2` (`lab/spikes/`), include paths rewritten to `res://vfx/fire/`. All art is original lab work (shaders, particle system); no third-party assets.

| Files | Lab source | Lab status | Edits |
|---|---|---|---|
| `composite.gdshader`, `flame.gdshader`, `ember.gdshader`, `smoke.gdshader`, `scorch.gdshader`, `tongue.gdshaderinc` | fire-15-sunforge-abilities (Fire 14's flame, unchanged there) | Fire 14 Approved | include paths |
| `flame.gd` | fire-15-sunforge-abilities `stage.gd`, its particle core | Fire 14 Approved / Fire 15 Pending | One shared system for every Fire move, stepped once per game tick by the driver; casts keep their own frame (crest puffs and fireballs), fireballs can follow a game projectile and leave no mark, marks can be moved and cut short by the driver; the unused rolling ring head, the stage's world, body, poses, timeline and wall/vent/front emitters dropped (moves live in the driver) |
| `dragons_breath.gd` | fire-16-dragons-breath | Pending | Emits into the shared `flame` instead of extending its own `fire_flame.gd`; `_process` → `advance(dt)` |
| `flame_jet.gd` | fire-17-flame-jet | Pending | Same as `dragons_breath.gd` |
