# M2 — Core simulation foundation — DONE (2026-11-29)
Scope:
- Fixed timestep with a catch-up tick cap and pause/resume semantics.
- Entity store; planar movement with facing and momentum; uniform-grid spatial index; collision queries; seeded RNG.
- Ordered command queue.
- Versioned snapshot/event contract v1, documented.
- Input-replay harness (same binary + same inputs = same state hash).
- Render interpolation, plus a latency ADR.
Exit: headless tests for movement, collision, spatial queries and replay determinism.
iPad check: build-ios.sh install + launch smoke test at milestone end (ADR 0003).
