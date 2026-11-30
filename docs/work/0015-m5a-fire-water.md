# 0015 — M5a: Fire/Water elemental foundation

**Status:** implemented on branch `m5a-fire-water`. **Checkpoint held on 2026-11-30:** the owner found the interaction good and decided to proceed to M5b. Visuals were not judged (placeholders), and the experiment was partial. See the [record](../playtests/M5a-checkpoint-2026-11-30.md).
- **Authorization:** owner, 2026-11-30.
- **Plan:** [M5 implementation plan](../milestones/M5-implementation-plan.md); the review answers were all A.
- **Decisions:** [R51-D01–D07](../design-decisions.md#r51-workshop-review-2026-11-30) and [ADR 0011 (adopted 2026-11-30)](../decisions/0011-phenomena-reactions-manipulate.md).

## Steps
| Step | Delivered | Commit |
| --- | --- | --- |
| 1 | Gameplay pack v4: tag registry, element objects with tags, statuses, phenomena definitions, optional `mass` stat, M5 bound rules | `e9b802b` |
| 2 | Phenomena store, statuses through stat modifiers, element action variants (combos follow the base chain), action outputs, field/status events | `d208124` |
| 3 | Bounded deterministic reaction resolver; Steam rule (hot × wet) | `2a18e65` |
| 4 | Property-based Manipulate (Fire Vent, Water Draw), S1/S2 selection, standalone fallback, full L1–L3 route | `ef81a56` |
| fixes | Contact deduplication after slot reuse (it could re-fire inside a cooldown); player actions restart lineage (repeating the route in place had been cut off) | `af85cf1` |
| 5 | Shipped Fire/Water content, starting loadout (Fire + Water in every build), `bulwark` test enemy, `magic_lab` fixture | `51e4084` |
| 6 | Snapshot/event v6, bridge, placeholder field and magic presentation, S1/S2 toggle, contract docs (pack v4, snapshot v6) | `ff53f50` |
| 7 | `overlap` benchmark workload (spec v3) | `e40b802` |
| access | Adjustable camera shake (100/50/25/off), saved (owner review: motion sickness) | `3788ceb` |
| perf fix | Instanced phenomena rendering (one MultiMesh plus shader) after the device run found ~10 ms GDScript field drawing; MultiMesh bounds from the world | `281dda4` |
| 8 | Device checkpoint: [protocol](../playtests/M5a-checkpoint-protocol.md) · [record](../playtests/M5a-checkpoint-2026-11-30.md): interaction good, proceed to M5b | — |

## Automated validation
`scripts/check.sh` passes:
- fmt and clippy with both feature sets;
- 66 core unit tests (2 ignored timing tests) and the action, horde, **magic (22)** and replay suites, plus bridge tests, under both feature sets;
- production and dev smoke tests (contract v6, phenomena buffer, Manipulate preview);
- the decorative-feedback test and the main scene.

The magic tests cover:
- variants and outputs, field expiry and attribution, team filter, status slow and expiry, phenomena cap;
- combo across an element swap;
- Steam once in place, no match, override precedence, ambiguity rejection;
- cascade limit, per-tick budget, stale deferral, order invariance;
- the full L1 → L2 → L3 route with residue and displacement;
- bounded eligibility, standalone fallback, S1 vs S2, preview equals execution;
- Draw flow vs mass, contact deduplication after slot reuse, repeating the route;
- replay.

Mutation-checked: lineage limit, reaction budget, burst impulse, flow mass, deduplication sort, lineage restart.

## Benchmarks
- **M4 regression (headless):** all four M4 workloads reproduce **identical** defeats, live counts and nav rebuilds. Hashes differ because of the pack fingerprint and the added stat. Tick p50 rose 3–8 µs on the Mac from the status, field and reaction passes.
- **`overlap` (headless, Mac relative):** ~199 fields around ~200 enemies, 989 reactions per 60 s, tick p50 119 µs and p99 264 µs.
- **Device (iPad, release):**
  - The first run found a **presentation defect**: ~200 fields drawn in GDScript cost ~10 ms per frame, dropping `overlap` to 60 Hz.
  - Fixed with instanced field rendering. After the fix, every workload, `overlap` included, holds 120 Hz with no frame over 16.7 ms.
  - Tick p99 ≤ 1.31 ms, no tick over 4 ms, no dropped ticks.
  - The M4 workloads are unchanged.
  - Details: [bench/m5a](../bench/m5a.md).

## Open, deferred and known limits
- **Not done:** the checkpoint has not run. No discovery, identity or experience result is claimed.
- **ADR 0011:** adopted 2026-11-30 (see later change).
- **Tap semantics:** plan §2.6 was aligned to ADR 0007's point-aim tap rule; the checkpoint reviews it.
- **S1 near-on-ray pick:** with a Steam lane, S1 may select the nearest Steam on the ray (noted in the protocol).
- **Candidate gathering is all pairs.** It is affordable at ~200 fields; switch to the grid if device tails demand it.
- **Placeholder visuals only;** R11.1 is not authorized.
- **`overlap` tick p50 varied between device runs** (0.17 vs 0.51 ms). Probably CPU frequency scaling; not verified.
- **Out of scope:** M5b (Earth, Air, Magma seam, projectiles, Gravity, `pool_east`) waits for the owner's decision. M4 balancing is deferred to M6.5. All values are provisional.

## Later change (2026-11-30, R51-C01)
After the checkpoint, the owner applied the elemental bending refinement. Fire/Water strikes are now streams, sweeps and finisher waves, and a combo-window defect was fixed ([work/0016](0016-m5b-earth-air.md#elemental-bending-refinement-r51-c01)). The [checkpoint record](../playtests/M5a-checkpoint-2026-11-30.md) stands as written; its evidence covers the earlier strikes.
