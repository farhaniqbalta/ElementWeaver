# 0011 — Phenomena, reactions and property-based Manipulate (M5)

**Status:** **Adopted** 2026-11-30 by the owner, who delegated the call: "if you think adopting the adr 0011 is good, adopt it". It was recommended for adoption because the design was exercised through M5a, M5b, the M5a checkpoint and the owner's impression of the bending refinement. Items 19–20 had been individually accepted earlier. It is implemented on `main` (M5a, PR #10) and `m5b-earth-air` (PR #11). Adoption fixes the architecture; content, tuning and gameplay validation stay open (the M5 identity check). Preserves ADRs 0006, 0007, 0008 and 0010. Content follows [R51-D01–D07](../design-decisions.md#r51-workshop-review-2026-11-30); the plan answers were all A ([M5 plan §7](../milestones/M5-implementation-plan.md#7-review-questions-answered-by-the-owner-2026-11-30-all-a)).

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

## Measured
- **Headless (Mac, relative):** the `overlap` workload (~200 fields, ~200 enemies) runs at tick p50 119 µs and p99 264 µs. The M4 workloads gained 3–8 µs at p50 from the status, field and reaction passes.
- **Device:** see [bench/m5a](../bench/m5a.md) and [bench/m5b](../bench/m5b.md).

## Revisit if
- Candidate gathering (all pairs) shows up in device tails near `max_phenomena`. Switch to the phenomena grid then.
- The checkpoint finds S1/S2 selection or tap destinations unpredictable.
- Contributor or credit rules need finer policy for team or environment reactions (M8, M9).
