# Air VFX provenance

Copied from ElementWeaver-Visual-Experiment `28683b2` (`lab/spikes/`), paths rewritten to `res://vfx/air/`. All art was made in the lab (shaders, meshes, pixelfx sprite sheets, baked vapor/dust); no third-party assets. The `bake/*.png` sheets are generated and untracked in the lab (`gen.mjs`, `bake_*.py`); they are copied as built on 2026-12-05 and imported here, loaded with `load()` instead of the lab's runtime `Image.load_from_file`.

| Files | Lab source | Lab status | Edits |
|---|---|---|---|
| `silk_veil/veil.gdshader`, `bake/{leaf,grit,dust}.png` | air-05-silk-veil | Pending | none |
| `silk_veil/silk_veil.gd` | air-05-silk-veil `stage.gd` | Pending | One move per node: the stage's constants, layers, grid mesh, leaves/grit/dust kept; caster, poses, world, HUD and the screen-haze layer dropped; `sample(life, clock)` replaces `seek(t)` |
| `current/{current,refract}.gdshader`, `{path,noise}.gdshaderinc`, `bake/{vapor,grit,leaf}.png` | air-06-living-current-kit | Pending | none |
| `current/living_current.gd` | air-06-living-current-kit `stage.gd` | Pending | One move per node: constants, strands mesh, material pair and motes kept; caster, poses, orb, camera, HUD dropped; `sample(t, age_ticks, center, trail)` replaces `seek(tick)`; motes move on the body's age while the phase drives their fade |
| `heavens_breath/*` | air-07-heavens-breath | Pending | `DIR`, sprite loading, added `idle()` |
| `whirling_sphere/*` | air-08-whirling-sphere | Pending | `DIR`, sprite loading, added `idle()` |
