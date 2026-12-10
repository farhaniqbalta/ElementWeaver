# Character rig and clips (M6.4a)

Ported unchanged from the Visual-Experiment lab (Anim 03-07) except `preload` paths.

- `rig/Superhero_Male_FullBody.gltf`: Quaternius Universal Base Characters [Standard], CC0 1.0, textures and materials stripped.
- `pose_rig.gd`: shared two-bone IK pose driver (identical in all four lab kits).
- `fire/`, `water/`, `earth/`, `air/`: key-pose kits (`clips()` -> `{name: [keys, length_ticks, lead]}`, `build(skeleton, track_root)`). Each element keeps the `pose_anim.gd` it was approved with; they differ slightly, so they are not merged.
- `clip_library.gd`: all kits as one `AnimationLibrary`; `length_ticks(clip)` is valid after `build`.
