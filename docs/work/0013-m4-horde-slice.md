# 0013 — M4 horde combat slice: implementation plan

**Status:** Authorized. Branch `m4-horde-slice`. Planning is done and implementation has not started. Spec: [M4](../milestones/M4-horde-slice.md).

## Build order
Run `scripts/check.sh` and commit after each step.
1. **Map data.**
   - Bump the pack schema to v3 with `maps`. Each map has width and height, `nav_cell`, `player_start`, AABB and circle `colliders`, `spawn_points` and `sources`. Validate maps at load.
   - Maps live in `pack.json`, so the fingerprint and state hash cover them.
   - Arena bounds and the grid come from the map. Add entity-versus-static push-out after the pair pass.
   - Retire `setup(size)`. The camera follows the player and is clamped to the map.
   - Update every `schema_version: 2` literal, including `TEST_PACK_JSON`.
2. **Flow fields.**
   - Use multi-source Dijkstra on the nav grid: costs 10/14, no corner cutting, fixed neighbour order, and goal ties broken by goal slot order.
   - Key fields by (attacking team, nav class). Do a full rebuild when the goal cells or the obstacles change, and time it (diagnostics are not hashed).
   - Add a runtime obstacle toggle command for the rebuild test.
3. **AI, admission and spawning.**
   - Run a deterministic core think pass every tick, in slot order, that emits the same `Command`s the player uses (ADR 0006).
   - AI always sends **non-zero aim**, which avoids the O(n²) `nearest_enemy` scan and commits the rusher's windup direction. AI never sends `SlotAim`.
   - Retargeting has a cooldown.
   - Admission caps attackers per target, caps by role, and enforces a minimum gap between attacks. Pressure profiles are data.
   - The spawner is bounded: live cap, per-tick budget, bounded pending queue, per-group `max_alive`.
   - Add every new authoritative field to `state_hash`.
   - Reuse scratch storage in `query_radius`.
4. **Encounters in data.**
   - 4 fixtures: small swarm, swarm with rusher, multiple lanes, dense.
   - 2 approach patterns: `front` and `lanes`, both with jitter.
   - Pressure profiles: default, harder, and dense within the default envelope.
   - Swarm and rusher archetypes and actions. The rusher has a long windup, a lunge and a long recovery.
5. **Presentation.**
   - Fixture and pressure selection, quick restart, and an end panel that offers repeat, vary or stop without pressure.
   - Bound `feedback.gd`: cache the player key and cap sound triggers per frame.
   - Bounded decorative defeat from cached (index, generation) transforms, with a fallback for entities that spawn and die between frames. Don't add positions to events.
   - Per-archetype instance colours, plus nav and spawn debug overlays.
6. **Bench.**
   - `docs/bench/horde-workload.md` v0.
   - A Rust headless horde example. It gives Mac-relative numbers only.
   - A Godot `--bench horde` mode for the 300, 500, concentrated and dense workloads, with health bars both on and off.
   - Keep the legacy bouncer sweep.
   - Update `smoke.gd` (snapshot contract v5: API, commands and coordinates).

## Open, not decided here
- Player death and fail state. Provisional: show the end panel and offer a retry.
- All tuning values.

ADR 0010 should record AI-as-commands ordering, the flow-field and admission model, and map ownership.

## Owner steps
- iPad device runs (the device must be unlocked).
- Agree the pilot criteria and protocol with the owner and designer.
- Gameplay acceptance is **not claimed** until the playtest evidence exists.
