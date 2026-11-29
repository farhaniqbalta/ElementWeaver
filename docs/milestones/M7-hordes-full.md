# M7 — Hordes, full  **[GATE: 300-enemy benchmark]**
Scope:
- Ranged enemy behaviour. Destructible spawners and nests share one "destructible + emit on destroy" primitive with containers.
- Dynamic obstacles (destroyed or created walls, earth pillars) dirty the flow fields. Field update budget: incremental or rate-limited, in ms per tick.
- Hazard cost layers in the flow field, so enemies and companions avoid hazards without per-agent pathing.
- Spawn/despawn policy with bounded live resources. Encounter data.
- **Workload spec v1** (requirements §7):
  - melee/ranged mix;
  - field and projectile counts and reactions per second;
  - drops;
  - spawn churn;
  - active companions;
  - the debug/Mobile renderer with a stand-in VFX tier;
  - scripted replay input.
- Quality tier stub, so the tier the benchmark ran on is documented.

**Gate (pass/fail):**
- 300 active enemies on the iPad (release build);
- frame p99 ≤ 16.7 ms, with ≤ 1% of frames over budget;
- sim tick p99 ≤ 4 ms;
- memory flat over a 30-minute sustained run;
- thermal state logged every minute.
- A 500-enemy stress run characterises headroom.
- Screen Hz is recorded.
- An explicit **re-gate is required after the production renderer is chosen** (instancing and overdraw under real VFX).

Exit: gate results in `docs/bench/`. Tests:
- deterministic field updates after obstacle changes;
- nest destruction;
- spawn/despawn churn;
- ranged attacks;
- hazard cost avoidance.

## Design direction (addendum 002)
- **[A]** Keep the physical-device performance gate unchanged.
- **[A]** Encounter variety and pacing: mixed archetypes, spatial pressure, rest beats. Difficulty must **not** come only from count or health.
- **[P]** Add the remaining archetypes as needed (ranged, shield bearer, summoner via nests, elite), each justified by an encounter role.
