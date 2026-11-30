# M5 implementation plan (for review)

**Status:** review questions answered (all A); **implementation authorized by the owner on 2026-11-30**. **M5a is done** ([work/0015](../work/0015-m5a-fire-water.md); checkpoint: owner found the interaction good). **M5b steps 9–14 are done** ([work/0016](../work/0016-m5b-earth-air.md)), including the device benchmark ([bench/m5b](../bench/m5b.md)), with the Earth/Air concentrated-crowd case measured after a workload fix ([bench/m5-hardening](../bench/m5-hardening.md#device)). **R51-C01 bending refinement** (owner clarification and answers): progressive hitbox, piercing travelling field, and streams, sweeps and finishers for all four elements ([work/0016 §bending](../work/0016-m5b-earth-air.md#elemental-bending-refinement-r51-c01)). **Pending:** the M5 exit identity check ([protocol](../playtests/M5-exit-identity-protocol.md)). Scope: [M5 spec](M5-elements-reactions.md). Content: [R51-D01–D07, R51-R01](../design-decisions.md#r51-workshop-review-2026-11-30).

**Constraints carried forward:**
- deterministic replay;
- renderer-independent core and thin bridge;
- controller-agnostic commands (ADR 0006);
- M3b input semantics and element binding at commitment (ADR 0007);
- core-owned hitstop and knockback (ADR 0008);
- M4 horde architecture (ADR 0010) and the M4 benchmark;
- hidden recipes, no ordinary depletion, two-element provisional capacity.

Every number below is a **provisional default** in pack data.

**2026-12-01:** the element Ultimate refinement ([R51-C02](../design-decisions.md#r51-c02)) has its own [design](../superpowers/specs/2026-12-01-m5-ultimates-design.md) and [plan](../superpowers/plans/2026-12-01-m5-ultimates.md). Ultimate "candidates" in step 9 below were never built; that plan delivers them.

## 1. Shape of the work
M5 splits into two halves with a gameplay checkpoint between them ([R51-D02](../design-decisions.md#r51-d02)):

| Phase | Delivers | Exit |
| --- | --- | --- |
| **M5a: Fire/Water** | Phenomena (fields), element properties, the reaction resolver, statuses, Fire Vent and Water Draw with source and destination selection, Steam, the pressure burst, the sturdy test enemy, contract v6, placeholder presentation, an overlap benchmark. | Automated tests. **Device checkpoint:** the owner (and the designer if available) plays the L1–L3 route. The owner decides whether to proceed to M5b. |
| **M5b: Earth/Air** | Oriented-line shape, Earth Fault, the **Magma seam** signature (damaging denial), projectiles plus a hostile test fixture, Air Carry/Turn, the Gravity data fixture, the `pool_east` environment source. | M5 exit evidence: identity playtest across all four elements and six pairs, device benchmark incl. concentrated crowd with a real force primitive. |

Each step below is its own commit with tests. `scripts/check.sh` passes at every step. One PR per phase.

## 2. Core architecture (proposed; review points marked ◆)

### 2.1 Phenomena store ◆
**Proposal:** a separate generational store `Phenomena` for fields, with its own spatial grid. Fields are not actors. That keeps actor buffers, AI, admission and collision unchanged, and keeps the M4 benchmark comparable.

| Field fields (hashed) | Notes |
| --- | --- |
| `def` | Phenomenon definition id (pack): shape, lifetime, tags, per-tick effects, per-verb consequences. |
| `pos`, `vel`, `shape` | `circle {radius}` in M5a; `line {length, angle, width}` in M5b. |
| `remaining`, `intensity` | Lifetime and a 0..1 strength. Consumed fields despawn. |
| `owner`, `owner_team`, `credited`, `contributors[≤4]`, `lineage_depth`, `spawn_serial` | ADR 0006 attribution extended (M5 spec). Environment-owned fields use `EntityId::NONE` with a team or `None`. |
| `last_reacted[(other serial, tick)]` | Contact deduplication and per-pair re-trigger cooldown (bounded). |

Alternative: fields as entities with a new `Motion`. Rejected for M5 because it would mix field counts into actor caps, AI scans and the horde benchmark.

### 2.2 Element properties and phenomenon definitions (pack schema v4)
- `elements` becomes objects: `{ "id": "fire", "tags": ["hot"] }`. Ids stay opaque and extensible, with no hardcoded element enum.
- New `tags` registry (bounded, ≤ 32, a bitmask): `hot`, `wet`, `mobile`, `ground` initially.
- New `phenomena` definitions, for example `heat_patch`, `wake`, `steam`, plus `seam` in M5b:

  ```json
  { "id": "steam", "shape": {"circle": {"radius": 70}}, "lifetime": 360, "tags": ["hot", "wet", "mobile"],
    "tick": {"every": 20, "damage": 3, "status": "scalded"},
    "on_vent": {"damage": 10, "impulse": 520, "radius": 120, "residue": "wet_ground"},
    "on_draw": {"speed": 260, "mass": 1.0} }
  ```

  **Per-phenomenon consequence blocks** (`on_vent`, `on_draw`, `on_carry`) implement "eligibility by property, consequence by phenomenon" ([R51-D01](../design-decisions.md#r51-d01)). The verb's rule stays consistent (Vent always consumes heat into a burst). Steam bursting harder and leaving wet ground is the surprising outcome, expressed through the same primitives.
- **Actions** gain a closed output list, applied at an action-local tick:

  ```json
  "outputs": [ {"at": "active_start", "spawn_field": "heat_patch", "where": "aim_point"} ]
  ```

  Manipulate actions gain `manipulate: {verb, eligible_tags, select, range}`.
- **Validation:** unknown tags, phenomena and statuses are rejected; a manipulate verb without eligible tags is rejected; consequence blocks must exist for each verb that can select that phenomenon; bounds are checked.

### 2.3 Reaction resolver (M5 spec requirements)
- **Rules:** `{id, priority, a: {tags_all, tags_any, def?}, b: {...}, condition: "contact", outputs: [transform | consume | spawn_field | apply_status | damage | impulse], cooldown}`.
  - General rules match tags.
  - **Signature overrides** add `def` constraints and a higher priority (Magma seam in M5b).
  - No match is valid. Equal-priority ambiguous rules are rejected at load.
- **Tick order:** commands → spawner → think → actions (hitboxes, action outputs) → **phenomena update** (transport, lifetime, per-tick effects) → **reaction pass** → movement and collisions.
- **Candidate gathering** reads start-of-pass state:
  - field–field contacts come from the phenomena grid;
  - each pair is deduplicated by (serial pair, cooldown);
  - ordering is (priority, rule id, participant spawn serials).
- **Bounds (pack rules):**
  - `max_phenomena` (spawns beyond it are refused and counted);
  - `max_reaction_candidates` and `max_reactions_per_tick`;
  - a bounded **FIFO** for deferred reactions, revalidated (alive, generation, contact) before applying;
  - `max_lineage_depth` (cascade limit).
- **Determinism:** independent reactions are order-invariant; the same history gives an identical replay. Tests cover both (M5 spec).

### 2.4 Statuses
Statuses are per-actor entries `{id, remaining, source}`, implemented through the existing **stat-modifier system** (slow = a `MaxSpeed` Mul modifier with a reserved source range). Periodic damage goes through `deal_damage` with captured team and credit. M5a needs `scalded` (light DoT) and `soaked` (slow); M5b needs `burning`, if the seam uses it. ◆ Status stacking rule: refresh, no stacking (proposal).

### 2.5 Displacement and the test enemy ◆
- **Proposal:** a new stat **`mass`** (default 1.0). Knockback and impulses apply `dv = impulse / mass`. That lets Earth's "powerful displacement" ([R51-D05](../design-decisions.md#r51-d05)) and Water's "mass" read differently on light and heavy bodies.
  - Existing archetypes get `mass` 1.0 and are unchanged; M3b feel is preserved.
  - Adding the stat is a pack schema change. Its alternative (impulse ignores weight) makes the test enemy fly like the swarm.
- **Test enemy `bulwark`** ([R51-D06](../design-decisions.md#r51-d06)), data only: health ~120, radius 18, mass ~3, speed ~80, the swarm bite reused at a slower cadence. It appears only in M5 magic fixtures; **M4 fixtures and swarm values stay untouched.**

### 2.6 Manipulate: source selection and destination aiming ◆ (prototype comparison)
**One resolver** (`World::resolve_manipulate`) serves both the preview and execution (ADR 0007 pattern).

| Verb | Source | Destination | Motion character ([R51-R01](../design-decisions.md#r51-r01)) |
| --- | --- | --- | --- |
| Fire **Vent** | eligible *hot* phenomenon | none (bursts in place) | instant |
| Water **Draw** | eligible *wet* phenomenon | drag point | **gathering, mass, sustained flow:** the field moves as a slow wave toward the destination, pushing bodies along its path (impulse ∝ its `on_draw.mass`), and settles there |
| Air **Carry/Turn** (M5b) | eligible *mobile* phenomena or projectiles in a sector | aim direction | **redirection, acceleration, momentum:** a fast launch whose velocity decays slowly after release; projectiles change team |
| Earth **Fault** (M5b) | the ground along the aim line | — | heavy, short windup, line rupture |

Two source-selection models to compare on device (a setting, both deterministic):
- **S1 (baseline), ray then point.**
  - Drag: source = the first eligible phenomenon intersecting the aim ray within range (stable tie: lowest spawn serial); destination = the drag endpoint (fraction of range).
  - Tap: point aim follows ADR 0007's existing tap rule, so the aim goes to the nearest enemy inside the intent cone (half range ahead with none). The source is the first eligible phenomenon along that ray, else the nearest eligible inside the cone. The destination (Draw) is that aim spot. *(Aligned with the implementation on 2026-11-30 so taps behave the same across point actions; the device checkpoint reviews it.)*
- **S2, point then point.** Source = the eligible phenomenon nearest the drag endpoint; destination = mirrored back toward the caster. This gathers toward you.

**Preview:** the source is highlighted and the destination is marked while held.
- If nothing is eligible, the release does a modest standalone effect (Vent: a small heat puff; Draw: a short splash) with a distinct "no source" cue. It never redirects against intent.
- Manual drag is always authoritative.

### 2.7 Attribution and credit
Every field carries its owner, captured team, credited actor and contributors.
- **Products:** the detonator or manipulator is credited, and contributors stay traceable (M5 spec).
- **Environment-triggered reactions:** environment credit, so no player meter credit.
- **Meter:** the existing credited-damage baseline is kept pending the Ultimate comparison ([R05-D04](../design-decisions.md#r05-d04)).
- No double credit.

## 3. Contracts
- **Gameplay pack v4:** element objects with tags, a tags registry, `phenomena`, `reactions`, `statuses`, action `outputs` and `manipulate`, the `mass` stat, and new bound rules. `schema_version` 4. All test packs and the shipped pack are migrated in one step.
- **Snapshot/event v6:**
  - a new **phenomena buffer**: index, gen, def, team, x, y, extent, angle, remaining, intensity, tag bits;
  - new events: `field_spawned`, `field_ended {expired|consumed}`, `reaction {rule, a, b, product, x, y}`, `manipulate {verb, source, x, y}`, `status {actor, id, on|off}`;
  - **reaction and manipulate events carry a position.** The M4 note allowed positions where data demonstrably limits cues; a consumed field has no snapshot afterwards.
  - Actor buffers are unchanged.
- **Bridge:** `phenomena_buffer()`, `player_preview_manipulate(slot)` (source id, destination), names and tags lookups. The fixture and debug views are extended.

## 4. Presentation (placeholder, Godot)
- Fields get outlines plus a non-colour pattern per tag (hot = flicker edge, wet = ripple, steam = drifting puffs). Lifetime fade.
- A Manipulate eligibility highlight and destination marker. A reaction cue at the event position. Threat cues stay above products ([V12](../research/synthesis/gameplay-validation-plan.md)).
- All of this is bounded like M4's `feedback.gd` (ring buffers, capped audio).
- **Representative spectacle concepts come from R11.1.** M5 implements only placeholders. R11.1 needs its own authorization and runs alongside M5 design.

## 5. Step plan
**M5a**
1. Pack v4 parser and validation: tags, element objects, phenomena, statuses, the `mass` stat; migrate packs. Tests: validation, migration, determinism unchanged.
2. Phenomena store and grid; action `outputs` spawn fields; lifetime and per-tick effects; statuses via modifiers. Tests: spawn, expiry, ticking damage attribution, hashing.
3. Reaction resolver with bounds, deduplication, FIFO, lineage; the Steam rule (hot × wet contact → transform). Tests: property match, roles, no match, priority and ambiguity rejection, consumption, cascade limits, stale revalidation, order invariance, replay.
4. Manipulate resolver: Vent and Draw, S1 and S2, preview, standalone fallback, `on_vent` and `on_draw` consequences, the pressure burst and its wet residue. Tests: eligibility bounded to tags, tie-breaks, manual override, displacement scales with mass, burst opens space.
5. The `bulwark` test enemy and an M5 magic fixture (an encounter in the graybox with bulwarks and swarm); sandbox presets for Fire/Water.
6. Contract v6 (phenomena buffer, events), bridge, placeholder presentation, the debug view of fields and reactions.
7. Benchmark: workload spec v3 adds **overlap** (many fields and reactions plus a crowd) beside the unchanged M4 workloads. Headless plus device.
8. **M5a device checkpoint:**
   - the owner plays the Fire/Water L1–L3 route (Steam, Draw, Vent pressure burst) and alternative uses (Draw a wake into a lane, Vent a patch);
   - record legibility, reproduction, Water vs Fire identity, and S1 vs S2;
   - the owner decides on M5b.

**M5b**

9. Oriented-line shape. Earth Fault (seismic rupture, mass-scaled displacement). Earth Strike, Control and Ultimate candidates.
10. **Magma seam** signature override (Fault × hot field → a damaging line field; no obstacle, no nav change).
11. Projectile store plus a hostile test projectile fixture. Air Carry/Turn (momentum and team transfer). Air's other slots.
12. Gravity data-only force fixture (no new rules). The `pool_east` environment source (environment-owned Steam at contact, bounded regeneration).
13. Six-pair opportunity check: each pair has a scripted fixture showing its source-free use ([R5.1 §2.4](../research/R05.1-creative-magic-workshop.md#24-source-free-use-for-all-six-pairs-two-equipped)). Steam dominance is watched in play.
14. M5 exit evidence: identity playtest; device smoke; M4 horde workloads rerun; concentrated crowd with Earth Fault and Gravity as the real force primitive; overlap budgets, event volume and frame tails.

## 6. Out of scope for M5
- **M6:** runtime loadout rules, acquisition and swap costs, two vs three equipped elements, hold-to-repeat vs hold-to-heavy.
- **M9:** walls, terrain modification and dynamic navigation obstacles.
- An obstacle-aware hit model (revisit with projectiles if needed).
- Production VFX.
- Companions.
- Balancing of M4 enemies (deferred to M6.5).
- Final Ultimate charge rules.

## 7. Review questions (answered by the owner, 2026-11-30: all A)
**Owner answers: 1A 2A 3A 4A 5A.**
1. Phenomena live in a separate store.
2. Add the `mass` stat (default 1.0).
3. S1 selection is the default, with S2 as a comparison setting.
4. Reaction and manipulate events carry positions.
5. The owner plays the M5a checkpoint, and the designer reviews the recording and notes.

Implementation still needs explicit authorization.

1. **Phenomena as a separate store** (§2.1)? **A.** Separate store (recommended). **B.** Fields as entities.
2. **Add the `mass` stat** (§2.5)? **A.** Yes, default 1.0 so M3b/M4 behaviour is unchanged (recommended). **B.** No; impulses ignore weight.
3. **Manipulate selection** (§2.6)? **A.** Implement S1 as default and S2 as a comparison setting (recommended). **B.** S1 only. **C.** A different model.
4. **Positions in reaction and manipulate events** (§3)? **A.** Yes (recommended). **B.** Keep events position-free and use caches.
5. **M5a checkpoint participants?** **A.** Owner, with designer review of the recording and notes (recommended). **B.** Owner and designer live.
