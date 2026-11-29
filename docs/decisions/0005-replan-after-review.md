# 0005 — Re-plan milestones after review; add companion

**Current status:** Historical milestone sequence. [The roadmap](../roadmap.md) and [ADR 0009](0009-gameplay-quality-gates.md) supersede its schedule to add M6.5, design checkpoints and validation dependencies. The foundation ordering, companion decision and benchmark cadence still apply.

**Decision:** Replace M3–M8 with the sequence below. Foundations that later milestones depend on (actor-agnostic actions, teams and attribution, pack loader, stat modifiers) move to the front, and the horde benchmark moves early. Adopt the companion ([addendum 001](../requirements-addendum-001-companion.md)).

| New | Was |
| --- | --- |
| M3a Actors & data foundation | new (from review findings 1, 2, 4, 6) |
| M3b Actions, combos & touch | M3 |
| M4 Horde slice (early benchmark, map data) | part of M6 + M7 |
| M5 Elements, fields & reactions (+ force, redirection) | M4 |
| M6 Loadout, stealing & swapping | M5 |
| M7 Hordes, full **[gate]** | M6 |
| M8 Companion | new |
| M9 Arena systems | M7 |
| M10a Waves & endless / M10b Economy, run state & save | M8 |
| M11 App shell | new |

**Why:** see [reviews/2026-11-29](../reviews/2026-11-29-milestone-review.md). Every reviewer found the plan deferring foundations that earlier milestones need. Retrofitting actor identity, teams or stats after combat exists would rework every system. Requirements §8 asks for the horde benchmark early.

**Unchanged:**
- engine-first, with the visual stack undecided;
- five action slots;
- open-ended element model;
- Mac-first testing with iPad checks (ADR 0003).
- From M4 on, every milestone's iPad check re-runs the horde benchmark.
