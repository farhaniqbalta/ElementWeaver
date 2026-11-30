# 0017 — M5 post-merge engineering hardening

**Status:** implemented on branch `m5-hardening` (from `main` after PRs #10 and #11). It is a review-driven correction pass: no new gameplay, no retuning, no M6. M5 gameplay acceptance is **not** claimed.

**Decisions:** ADR 0011 amendment, items 21–26 ([ADR 0011](../decisions/0011-phenomena-reactions-manipulate.md#amendment-2026-11-30-post-merge-engineering-hardening)). Contract notes are in [pack v4](../contracts/gameplay-pack-v4.md#reaction-semantics-post-merge-hardening-2026-11-30).

## Findings and disposition
Each was verified against the code before it was changed. "Failed on main" means the new regression test was run on unmodified main and failed there.

| # | Finding | Verified | Disposition | Regression test (in `tests/hardening.rs` unless noted) |
| --- | --- | --- | --- | --- |
| P1.1 | Candidates truncated in slot order before sorting, so a later-discovered signature could be lost; deferred ran first regardless of priority | Yes | Bounded best-K admission by total order; merged queue stably sorted by priority; canonical deduplication against deferred | `signature_found_after_candidate_capacity_still_wins`, `fresh_high_priority_runs_before_older_deferred_low_priority` (both failed on main) |
| P1.2 | On a tie between the two role orders, the earlier *slot* won, not the lower serial | Yes | Explicit (priority, rule, serial a) order | `symmetric_rule_gives_role_a_to_the_lower_serial_after_slot_reuse` (failed on main) |
| P1.3 | Transform kept every piece of motion and pierce state, and kept participant b's owner | Yes | Central `transform_field` policy (ADR item 23) | `transformed_product_answers_to_the_initiator…`, `transform_resets_motion…and_keeps_orientation` (both failed on main) |
| P1.4 | At a full store, `spawn_field` products vanished while the event, cooldown and consumes went ahead (shipped `pool_steam` did this) | Yes | Execution-time preflight, consumes first, blocked → deferred and counted; load rejects conflicting outputs | `full_store_defers…`, `a_reaction_that_frees_its_own_capacity…`, `conflicting_outputs_are_rejected_at_load` (all failed on main); `capacity_policy_replays_identically` |
| P2.1 | Team filtering across effects | Reviewed | Already consistent (field's current team; environment affects all). Documented as a table, no code change | — |
| P2.2 | Original owner vs controller | Reviewed | Documented: `owner` vs `owner_team`/`credited`/`contributors`. No new state | covered by the P1.3 tests |
| P2.3 | Permanent source lifecycle | **Real bug found:** Earth Fault through the pool matched mud trench and **destroyed the renewable pool** | Rules that end a participant can't take a permanent phenomenon in that role | `a_fault_through_the_pool_does_not_destroy_the_permanent_source` (failed before the fix) |
| P2.4 | Carried piercing wave hit history untested | Gap | Test added | `carried_piercing_wave_does_not_rehit…` (mutation: `hit.clear()` in Carry fails it) |
| P2.5 | Projectile tunnelling | Shipped speeds are safe (worst: spit bolt 520 px/s vs 1,080 limit) | Load validation for carry, draw and launch speeds | `projectile_speeds_that_could_tunnel_are_rejected` |
| P2.6 | Deferred revalidation after transform, expiry and slot reuse | Already correct (generation-safe ids, rule recheck) | Test added | `deferred_candidates_revalidate…` (passes on main too); P1.1/P1.3 tests cover transform |
| P2.7 | Discovery and cooldown costs | Measured | Recorded as profiling targets (ADR amendment) | `magic_stress` |
| — | **Additional (found while benchmarking):** `workload::setup` ignored `Workload::player`, so `concentrated_force` always ran Fire/Water | Yes | Fixed; spec v6; the [bench/m5b](../bench/m5b.md#correction-2026-11-30-m5-hardening) device claim is corrected | `shipped_workloads_build_and_replay_identically` now asserts the declared player |

## Benchmarks
[bench/m5-hardening](../bench/m5-hardening.md):
- Unchanged workloads give identical defeats and reactions.
- New 500-crowd progressive-strike workloads cost about the same as `horde500`.
- In the stress cases, signatures survive saturation and the full store blocks instead of losing products.
- All-pairs discovery around 250 fully overlapping fields costs 0.5–1.1 ms per tick on the Mac, identical before and after (profiling target).

**Device:** not yet measured. The quick run failed to launch because the iPad was locked; see [bench/m5-hardening](../bench/m5-hardening.md#device). The Earth/Air force-primitive crowd case has **never** run on the device; the earlier report ran Fire/Water.

## How the workload bug happened
In step 14a the edit to `setup` was applied by an **unchecked** text replace that matched nothing, so it silently didn't land. The other edits in that commit were audited and did land. Edits are now made with asserted replacements. The workload test now asserts the declared player.

## Remaining deferred risks
- **All-pairs discovery cost** at the field cap: unmeasured on the device for fully overlapping layouts. The first remedy is a reactive-pair filter, then a spatial index.
- **Capacity-blocked deferral at a permanently full store** keeps re-queuing (bounded by `max_deferred_reactions`, counted).
- **Transform ownership:** products now answer to the initiator. This is owner-visible once companions own fields (M8/M9). Confirm it then.
- **No mud trench from the pool:** a fault through the pool now does nothing. A pool-specific signature would be a design decision.
- **Fields pass through map colliders;** waves and bolts ignore walls (unchanged).
- **M5 gameplay identity check** is still pending. The M7 sustained gate is not claimed.
