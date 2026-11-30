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

## Final review (PR #12, reviewed at `6cdc08a`)
The reviewer approved the architecture and left two targeted findings. Both were **confirmed by failing tests**, then fixed:

| Finding | Verified | Fix | Tests |
| --- | --- | --- | --- |
| A deferred candidate for a pair suppressed discovery of a *different* rule after a participant transformed in place, costing at least a tick | Yes, on two paths: budget deferral and capacity deferral | Deduplication against deferred suppresses only the **same rule** for the pair. The stale deferral fails revalidation when its turn comes. Pruning stale entries at re-deferral was tried and dropped as redundant. | `deferred_candidate_does_not_suppress…_after_a_transform` (failed before); `capacity_deferred_candidate_does_not_suppress…` (failed before, and fails without the guard) |
| A transform into a smaller projectile could inherit unsafe speed; attraction (`pull`) could move a projectile faster than its tunnelling limit | Yes: 354 px/s inherited against a 240 limit; 16.7 px per tick against 4 | A transform into a projectile clamps velocity to the product's limit; attraction moves projectiles at most at that limit. Other field motion (Draw, Carry, launch) was already validated at load; crosswind flow moves bodies, not fields | `transform_into_a_small_projectile_caps…`, `attraction_moves_a_projectile_no_faster…` (both failed before) |
| Verify workloads really cast their elements | Gap | Workload test checks which actions start: Earth/Air only for `concentrated_force` and `horde500_ea`, Fire/Water only for `overlap` and `horde500_fw` | `magic_workloads_execute_their_elements_actions` (fails on the old setup bug) |

**Cost:** same-session `dense_overlap` is p50 ~600 µs both before and after these fixes.

## Benchmarks
[bench/m5-hardening](../bench/m5-hardening.md):
- Unchanged workloads give identical defeats and reactions.
- New 500-crowd progressive-strike workloads cost about the same as `horde500`.
- In the stress cases, signatures survive saturation and the full store blocks instead of losing products.
- All-pairs discovery around 250 fully overlapping fields costs 0.5–1.1 ms per tick on the Mac, identical before and after (profiling target).

**Device (iPad, release `4474e28`, quick mode):** `overlap`, `concentrated_force` (Earth/Air, corrected), `horde500_fw` and `horde500_ea` all hold 120 Hz. No frame over 16.7 ms, no tick over 4 ms, no dropped ticks, tick p99 ≤ 1.34 ms ([bench/m5-hardening](../bench/m5-hardening.md#device)). This is the first real device measurement of the Earth/Air force-primitive crowd case.

## How the workload bug happened
In step 14a the edit to `setup` was applied by an **unchecked** text replace that matched nothing, so it silently didn't land. The other edits in that commit were audited and did land. Edits are now made with asserted replacements. The workload test now asserts the declared player.

## Remaining deferred risks
- **All-pairs discovery cost** at the field cap: unmeasured on the device for fully overlapping layouts. The first remedy is a reactive-pair filter, then a spatial index.
- **Capacity-blocked deferral at a permanently full store** keeps re-queuing (bounded by `max_deferred_reactions`, counted).
- **Transform ownership:** products now answer to the initiator. This is owner-visible once companions own fields (M8/M9). Confirm it then.
- **No mud trench from the pool:** a fault through the pool now does nothing. A pool-specific signature would be a design decision.
- **Fields pass through map colliders;** waves and bolts ignore walls (unchanged).
- **Owner-visible policies** (transform credit to `a`, priority deferral replacing adopted item 3 text, no mud from the pool, the meaning of `truncated`): **owner-confirmed 2026-11-30** ("confirm all four"), as the reviewer recommended. Mud from the pool remains a possible future signature (a design decision).
- **M5 gameplay identity check** is still pending. The M7 sustained gate is not claimed.
