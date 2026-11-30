# 0011 — Phenomena, reactions and property-based Manipulate (M5a)

**Status:** **Proposed** 2026-11-30, pending owner/designer review at the M5a checkpoint. It is implemented on `m5a-fire-water` so it can be evaluated. Preserves ADRs 0006, 0007, 0008 and 0010. Content follows [R51-D01–D07](../design-decisions.md#r51-workshop-review-2026-11-30); the plan answers were all A ([M5 plan §7](../milestones/M5-implementation-plan.md#7-review-questions-answered-by-the-owner-2026-11-30-all-a)).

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

## Measured
- **Headless (Mac, relative):** the `overlap` workload (~200 fields, ~200 enemies) runs at tick p50 119 µs and p99 264 µs. The M4 workloads gained 3–8 µs at p50 from the status, field and reaction passes.
- **Device:** see [bench/m5a](../bench/m5a.md).

## Revisit if
- Candidate gathering (all pairs) shows up in device tails near `max_phenomena`. Switch to the phenomena grid then.
- The checkpoint finds S1/S2 selection or tap destinations unpredictable.
- Contributor or credit rules need finer policy for team or environment reactions (M8, M9).
