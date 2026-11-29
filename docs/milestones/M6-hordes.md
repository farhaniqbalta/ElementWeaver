# M6 — Hordes — GATE (300-enemy benchmark)
Scope:
- Shared flow fields that update when obstacles change.
- Enemy behaviors: chase, melee, ranged.
- Destructible spawners and nests; spawn/despawn policy with bounded live resources.
- Debug views for flow fields and spawners.
- Benchmark: 300 active enemies at sustained 60 FPS for 30 minutes, plus a 500-enemy stress run; results in `docs/bench/`. GPU side re-validated once the renderer is chosen.
Exit: benchmark recorded; tests for flow-field updates, spawner destruction and spawn/despawn churn.
iPad check: all benchmark numbers from device only; 30-min sustained run (ADR 0003).
