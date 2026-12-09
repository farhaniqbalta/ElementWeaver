# 0036 · Arena 04 in the game (visual experiment)

Branch `m6.3-arena` (M6.3) (from `m6.1d-moveset-adjustments`). Opt-in with `--arena` (always on in iOS builds); without it the game is unchanged.

**What:** the visual lab's Arena 04 (floating island, cumulus sea; `ElementWeaver-Visual-Experiment/lab/spikes/arena-04-cumulus-sea`) drawn as a 3D SubViewport under the 2D world.
- `godot/arena/`: the lab's shaders, cloud bed and stage, copied. `arena_stage.gd` is the lab stage minus its own viewport, camera sync, args and placeholder player. Only the relief cloud bed is kept.
- `godot/arena/arena_view.gd`: mounts the stage, syncs an orthographic camera to the game's isometric `Camera2D` (same maths as `water_view.sync_camera`, 100 px per metre, matches the lab's 8.53 m game view).
- `main.gd`: with `--arena` the sandbox map is `meadow` and the first fixture is `meadow_swarm`. The layer and the 2D floor swap by world size (7200 × 4800), so other fixtures still show the graybox.
- `pack.json`: map `meadow` (7200 × 4800, no colliders, four spawn points) and encounter `meadow_swarm` (the small-swarm fronts, no carriers).

**Run:** `scripts/build-bridge.sh macos` (the pack is embedded), then `godot --path godot -- --arena`.

**Not done / known limits:**
- The sim boundary is the full rectangle; the island outline is not a collider, so the player and enemies can walk over the rim into the sky (the island is an ellipse inside the rectangle).
- Mac only; no iPad build or benchmark. The cumulus march (up to about 48 steps per pixel) is the main cost risk on iPad; the lab notes mitigations.
- Frame time on the Mac under the movie recorder is not representative; FPS was not measured.
- The grass and 90k-tuft MultiMesh are built at startup, adding load time.
- Water/Earth/Air/Fire effect cameras are unchanged; effects and shadows were only glanced at in one frame.
