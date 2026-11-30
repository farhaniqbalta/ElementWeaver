# 0011 — Phenomena, reactions and property-based Manipulate (M5)

**Status:** **Adopted** 2026-11-30 by the owner, who delegated the call: "if you think adopting the adr 0011 is good, adopt it". It was recommended for adoption because the design was exercised through M5a, M5b, the M5a checkpoint and the owner's impression of the bending refinement. Items 19–20 had been individually accepted earlier. It is implemented on `main` (M5a, PR #10; M5b, PR #11). Amended 2026-11-30 by the post-merge hardening (items 21–26, below). Adoption fixes the architecture; content, tuning and gameplay validation stay open (the M5 identity check). Preserves ADRs 0006, 0007, 0008 and 0010. Content follows [R51-D01–D07](../design-decisions.md#r51-workshop-review-2026-11-30); the plan answers were all A ([M5 plan §7](../milestones/M5-implementation-plan.md#7-review-questions-answered-by-the-owner-2026-11-30-all-a)).

## Decisions
1. **Phenomena are a separate generational store** (`field.rs`), not actors. Actor buffers, AI, admission, collision and the M4 benchmark are untouched by field counts; the M4 workloads reproduce exactly (identical defeats and nav rebuilds).
   - Every field carries ADR 0006 attribution: owner, team captured at creation, credited actor, up to 4 contributors, lineage and spawn serial. Environment fields have no owner or team.
   - Fields affect actors not on their team. Environment fields affect everyone.
2. **Properties are a bounded tag registry** (≤ 32). Elements, phenomena, reaction matchers and Manipulate eligibility use tags. Core code never matches element names.
3. **Reactions:**
   - Tag matchers (`all/any/none`), optionally pinned to a phenomenon for signature overrides at higher priority. Equal-priority ambiguity is rejected at load; no match is valid.
   - A closed output set.
   - One pass per tick after actions: candidates from current state; ordering by (priority, rule id, spawn serials); deferred FIFO first; a per-tick budget; revalidation; bounded candidates, executions and deferral; contact deduplication per (pair, rule) with cooldown.
   - A transform keeps the field id.
4. **Lineage policy:** reaction products get lineage + 1, and `max_lineage_depth` stops automatic cascades. **Fields created or moved by a deliberate player Manipulate restart at 0,** so a legitimate new action can always restart an interaction (R2 §8).
5. **Property-based Manipulate:**
   - One resolver serves preview and execution. Eligibility comes from tags; the consequence is the selected phenomenon's own `on_<verb>` block.
   - Load validation requires every phenomenon a verb can select to define that verb's consequence.
   - Selection model S1 (ray then point) is the default and S2 (point then point) is a hashed world setting for comparison. Taps follow ADR 0007's point-aim rule.
   - A modest standalone effect fires when nothing is eligible.
   - The manipulator is credited and its team takes over the field.
6. **Statuses use the stat-modifier system,** with reserved sources ≥ `0xFFFF_0000`. Refresh, not stack. Status damage is attributed to the applier.
7. **`mass` stat** (default 1.0): knockback, burst impulse and Draw flow divide by it. M3b/M4 behaviour is unchanged at 1.0.
8. **Element variants:** an action may name per-element variants. The active element picks the variant at start, while combos follow the base chain, so a mid-combo swap continues the chain with the new element (requirements §2).
9. **Field updates run before actions;** reactions run after actions. A field spawned this tick starts aging next tick and can react on its spawn tick.
10. **Contract:** snapshot v6 adds the phenomena buffer and events 6–10. Reaction and manipulate events carry positions.

## M5b additions (proposed together with the above)
11. **Line shape:** an oriented segment with width. Containment and overlap are exact (circle–line, line–line), and every field carries an angle.
12. **Earth Fault** acts on the ground, not a selected field: a rupture segment along the aim shoves actors away from its axis (impulse / mass), damages them, and marks itself with a short-lived line phenomenon.
13. **Magma seam signature** (R51-D04): a priority rule pinned to the fault line turns it into a persistent hot line that damages actors on it. **Area denial only:** no obstacle and no navigation change. Mud trench (fault × wet) is the Water/Earth pair use.
14. **Projectiles reuse the phenomena store:** a projectile hits the first non-team actor touched and is consumed. Actions can launch outputs with a speed.
15. **Air Carry/Turn** captures up to 4 movable fields in a 90° sector and launches them with momentum (drag). **The caster's team takes over**, so turned hostile projectiles hit their former allies.
16. **Unified field motion:** Draw (sustained to a destination), free momentum with drag, constant `flow` along the angle, and **attraction** (`pull`) toward a centre for bodies and movable fields. Gravity is a data-only fixture on `pull`, needing no new reaction rules.
17. **Environment sources:** map sources map to permanent, environment-owned phenomena. They spawn only for encounters that opt in (and the sandbox), so M4 workloads stay identical. A source can feed Draw (`on_draw.spawn`) and pinned rules (pool → Steam).
18. **Exact ambiguity check for pinned matchers:** the pinned phenomenon's real tags are checked. The conservative check falsely rejected Magma seam plus Mud trench at the same priority.

19. **(Owner-accepted 2026-11-30.) Progressive action hitbox** ([R51-C01](../design-decisions.md#r51-c01) bending): optional travel, growth, extension, band and sweep across the active phase. It uses the same per-action hit-once semantics and defaults to static. Presentation draws the same geometry.
20. **(Owner-accepted 2026-11-30.) Piercing travelling field:** `projectile.pierce` hits each actor touched once, through a bounded hashed hit list, and ends after 16 hits. Strike finishers spawn these waves beyond a close fallback hit, so a full field store never leaves Strike doing nothing.

## Amendment 2026-11-30: post-merge engineering hardening
**Owner-confirmed 2026-11-30** ("confirm all four"): transform credit to the initiator `a`; priority-ordered deferral replacing item 3's "deferred FIFO first"; no reaction between a fault and the permanent pool; `truncated` counting candidates. The external reviewer recommended all four.
Corrects the implementation of items 3 and 17 to their stated intent, after a post-merge review ([work/0017](../work/0017-m5-hardening.md)). The architecture is unchanged. Item 3's "deferred FIFO first" is replaced as follows; this is a change to adopted text.

21. **Priority-aware admission:**
    - Discovery keeps the best `max_reaction_candidates` by the total order (priority desc, rule id, serial a, serial b). Discovery (slot) order never decides survival.
    - `truncated` now counts every candidate beyond the bound (it used to count truncation events).
    - Deferred and fresh candidates are merged and **stably sorted by priority**: a fresh signature runs before an older lower-priority deferral, and deferrals keep FIFO order within a priority. Deferral overflow drops the lowest priority.
    - Deduplication against deferred candidates is by the unordered serial pair **and the same rule**. A deferral whose pair now matches a different rule (after a transform kept the ids) doesn't block that rule, and fails revalidation itself.
22. **Participant roles:** on a symmetric match, the **lower spawn serial** plays `a`, independent of slot order.
23. **Transform policy** (`World::transform_field`):
    - **Kept:** field id, serial, position and orientation.
    - **Reset:** fresh lifetime and age.
    - **Reaction-derived:** lineage and contributors come from the reaction. The product **answers to the initiator `a`** (owner, team, credited), like a spawned product.
    - **Motion:** Draw motion survives only if the product has `on_draw`; momentum only with `on_carry` or a projectile; push only if a motion survives.
    - **Pierce history** survives only if the product pierces.
    - **Owner-visible:** a wake owned by someone else (e.g. a future companion) that the player's heat turns into Steam is now credited to the player. In solo play nothing changes.
24. **Capacity:** reaction products are **required**.
    - At execution the resolver preflights store room; slots freed by the reaction's own consumes count.
    - A blocked candidate fires nothing (no event, cooldown, budget or consumption), is counted as `capacity_blocked` (hashed), and is deferred.
    - Consumes run before other outputs.
    - Load rejects a participant consumed or transformed more than once.
    - **Action outputs** (finisher waves, residue) stay **best-effort**: Strike keeps its close hit when the store is full.
25. **Permanent sources** (item 17) are never consumed or transformed: a rule that ends a participant can't take a permanent phenomenon in that role. Before, Earth Fault through the pool matched mud trench and destroyed the renewable pool for the rest of the run.
26. **Projectile tunnelling:** load rejects a projectile whose carry, draw or launch speed exceeds 2 × its narrowest half-extent per tick. At runtime, a transform into a projectile clamps inherited velocity to that limit, and attraction moves projectiles no faster than it. Shipped worst case: the spit bolt carried at 520 px/s against a 1,080 limit.

**Team and attribution semantics** (documented, unchanged):

| Effect | Who is affected |
| --- | --- |
| Field ticks, projectiles, flows (Draw/Carry push, crosswind), pull, rupture, Vent/reaction bursts, statuses | Actors **not on the field's current team** (`owner_team`). Environment fields (no team) affect everyone. Static bodies ignore pushes. Damage also honours `friendly_fire`. |
| Pull on fields | Every movable field (`on_carry`), regardless of team. |

- **`owner`** is who created the field, or the reaction initiator for products and transforms.
- **`owner_team`** is the team currently in control: it changes on Draw, Carry and transform.
- **`credited`** is the actor currently answering for the field's effects.
- **`contributors`** are the bounded history of everyone involved.

No new state was needed: "original owner" vs "current controller" is `owner` vs (`owner_team`, `credited`).

**Profiling targets** (recorded, not changed without device evidence):
- Candidate discovery is all-pairs. With about 250 fully overlapping fields it costs about 0.5–1.0 ms per tick on the Mac (`magic_stress`), identical before and after this amendment.
- The contact list is re-sorted after every execution, and `on_cooldown` is a linear scan per pair.
- Deferred deduplication scans per candidate.
- Each transform clones the product's definition.

The first cheap step, if device tails need it, is to skip pairs where neither phenomenon can take part in any rule. A spatial index comes after that.

## Amendment 2026-12-01 (implemented on `m5-ultimates`): element Ultimate primitives
For [R51-C02](../design-decisions.md#r51-c02); details in the [design §5](../superpowers/specs/2026-12-01-m5-ultimates-design.md#5-mechanism). All default to previous behaviour.

27. **Repeating emitter:** a phenomenon may periodically create child phenomena and one-shot bursts at preset positions in its own frame (≤ 4 rules, ≤ 64 live children per rule, validated). No randomness or new runtime state. Children on or outside the arena edge are skipped, a travelling source ends there, and a full store skips and counts children.
28. **Pierce limit and orientation:** `projectile.max_hits` (default 16, ≤ 1024); action outputs may turn the spawned field relative to the aim.
29. **Swirl and turning:** `swirl` moves non-team bodies around a field's centre (mass-scaled; fields are not swirled). `turns_projectiles` changes a non-team projectile's side once and sends it along the tangent, keeping hit history and the tunnelling cap.
30. **Sources:** `source` phenomena are created only by action outputs, one live per (owner, definition), cannot be consumed or transformed, carry no tags or Manipulate consequences, and may use `reserved_phenomena` slots. Every other spawn, **including the capacity preflight of item 24**, sees `max_phenomena − reserved_phenomena`.
31. **Meter:** `meter: false` phenomena give no meter (ADR 0006 amendment) and may not apply damaging statuses.

## Measured
- **Headless (Mac, relative):** the `overlap` workload (~200 fields, ~200 enemies) runs at tick p50 119 µs and p99 264 µs. The M4 workloads gained 3–8 µs at p50 from the status, field and reaction passes.
- **Device:** see [bench/m5a](../bench/m5a.md) and [bench/m5b](../bench/m5b.md).

## Revisit if
- Candidate gathering (all pairs) shows up in device tails near `max_phenomena`. Switch to the phenomena grid then.
- The checkpoint finds S1/S2 selection or tap destinations unpredictable.
- Contributor or credit rules need finer policy for team or environment reactions (M8, M9).
