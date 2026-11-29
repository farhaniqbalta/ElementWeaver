# 0006 — PR #1 second review: P1 fixes before merge

## P1-1: complete authoritative state hashing
- `World::state_hash` now also covers:
  - world config (width, height, cell_size, seed);
  - `max_radius`;
  - entity-store layout: slot count, every slot's generation and occupancy (vacant slots included), and free-list order.
- New store accessors: `Entities::slot_states()` and `Entities::free_list()`.
- Excluded on purpose, as documented in code: derived caches (grid, corrections) and undrained events.
- Regression tests in `world.rs`:
  - `hash_covers_world_config`;
  - `hash_covers_vacant_slot_generations`;
  - `hash_covers_free_list_order` (the last two also assert that the next spawned id differs, so the state matters);
  - `identical_histories_hash_equal`.

## P1-2: no stale benchmark results
- `main.gd` reads `--bench-id=<id>` and writes it into the `BENCH-HEADER` and the final `BENCH done run_id=<id>` line. The file is written only on completion.
- `scripts/bench-ios.sh`:
  - generates a unique run id (UTC time + uuid) and passes it;
  - fails if the launch didn't start, if the file is missing, or if the header or completion line doesn't match the id;
  - default timeout raised to 60 s, since a full sweep plus launch takes about 35 s.
- **Verified on the iPad:**
  1. old build without ids: rejected as stale (exit 1);
  2. new build, full run: accepted (exit 0), id matches;
  3. 8 s timeout: rejected (exit 1), refusing the previous run's file.

## Verified
`scripts/check.sh`: 23 core unit tests, 4 replay tests, 1 bridge test, Godot smoke test. CI passes.

## Carried forward (from the review; put into the milestone files)
- Decouple production arena dimensions from viewport dimensions → M4 (the map data defines the arena).
- Clear transient input on pause/resume, validated in M3b.
- Concentrated-crowd collision benchmark (future gravity/CC) → M4 workload, re-run in M5 with the force primitive.
- Keep measuring bridge costs, with no premature unsafe or zero-copy work → standing note in ADR 0002.
