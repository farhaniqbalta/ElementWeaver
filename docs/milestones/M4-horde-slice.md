# M4 — Horde slice  **[early benchmark]**
Validates horde scalability early, before elements and loadout build on the enemy model (requirements §8).

Scope:
- **Map data in the gameplay pack:**
  - versioned JSON: static AABB/circle colliders, spawn points, source placements;
  - cell walkability grid;
  - validated at load.
- Obstacle collision for movement (and for projectiles later).
- **Arena dimensions come from map data, not the viewport.** The camera and viewport map onto the world; `setup(size)` goes away (PR #1 review carry-forward).
- **Flow field v1:**
  - shared per (goal set × movement class);
  - a **multi-source field toward the nearest allied target**, so player and companions both attract enemies;
  - full rebuild on change for now, with its cost measured.
- Enemies:
  - chase, plus melee that reuses M3b actions;
  - deterministic target selection with a retarget cooldown.
- A simple spawner. A live-entity cap under churn.
- `World::query_radius` uses a reusable scratch buffer (no per-call allocation).
- **Profile the debug health-bar overlay** (PR #4 review): its per-frame `entity_ints`/`entity_floats` snapshots and the GDScript loop over them. Report the cost at 300/500 enemies and either bound it (e.g. a damaged-only buffer from the bridge) or exclude it from the benchmark.
- **Horde workload spec v0** (`docs/bench/horde-workload.md`): enemy mix, arena, a scripted player via the replay harness, spawn churn.
- **Concentrated-crowd collision benchmark:** most entities packed into a small radius, a stand-in for future gravity and crowd-control pulls. It is re-run in M5 with the real force primitive (PR #1 review carry-forward).
- Headless `--bench horde` scene. Debug views for the flow field and spawner.

Exit:
- Tests:
  - flow field to multiple sources is correct;
  - deterministic field rebuild after an obstacle change;
  - live cap respected under churn;
  - target selection deterministic;
  - replay hash.

iPad check: 300 and 500 enemy benchmark recorded (frame p50/p99/max, sim per-tick p99). This benchmark is re-run at the end of **every later milestone** to catch regressions.

## Design direction (addendum 002)
- **[A]** Validate an **enjoyable encounter**, not only enemy count. Keep two separate workloads:
  - the **stress workload** (benchmark: count, churn, packed crowd);
  - a **designed encounter** (a few scripted waves mixing archetypes).
- **[A]** Enemy archetypes are data: archetype, behaviour, and actions reusing the M3b action system. No per-enemy code.
- **[P]** Smallest representative set, all melee so it needs no M5/M6 primitives:
  - **swarm**: weak and numerous, the horde spectacle;
  - **rusher**: telegraphed charge (lunge action), which tests dodge and timing;
  - **tank**: slow and resilient, rewarding heavy attacks and knockback.
- Later, not in M4: ranged attacker (needs projectiles, M5), element carrier (M6), shield bearer, summoner (spawners, M7), elite.
- **[P]** Enemy hit reaction: data `poise`, where enough damage staggers (interrupts windup). This was deferred from M3b and needs enemy actions.
- **[T]** Archetype stats, telegraph lengths, wave composition.
- **[U]** Owner confirms the M4 archetype set.

**Gameplay check (informal; the formal gate is M6.5):** the designed encounter is readable and asks for different responses (dodge the rusher, focus or knock back the tank, sweep the swarm).
