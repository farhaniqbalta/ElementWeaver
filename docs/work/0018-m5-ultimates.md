# 0018 — M5 element Ultimates (R51-C02)

**Status:** implemented on branch `m5-ultimates` (PR #13). **External technical review: approved for merge** at `d30c122` (2026-12-01); the owner merges. **Owner review of all four Ultimates: "fine"** ([record](../playtests/M5-ultimates-review-2026-12-01.md); protocol answers not recorded). M5 stays open until the owner closes it. No M6 work.
**Decisions:** [R51-C02](../design-decisions.md#r51-c02) · [design](../superpowers/specs/2026-12-01-m5-ultimates-design.md) · [plan](../superpowers/plans/2026-12-01-m5-ultimates.md) · ADR [0006](../decisions/0006-actors-teams-attribution.md) and [0011](../decisions/0011-phenomena-reactions-manipulate.md) amendments.

## 1. Previous implementation
One shared `ultimate`: a 220 px blast (80 damage) for every element, creating nothing. Measured before the change: it **refilled its own meter** (25 swarm, 3 rushers or 2 bulwarks → 100 again). An element variant without `meter_cost` would have been a free cast.

## 2. Design and behaviour per element (numbers provisional)
| | Source | What it does |
| --- | --- | --- |
| Fire, Infernal Tide | `inferno_front`, 520×70 line, 360 px/s for 2.5 s | 60 damage once per body (up to 600), leaving 24 `ember_patch` (hot, movable) |
| Water, Torrential Dominion | `torrent`, radius 300, 12 s, placed within 360 | 4 damage and soaked every 0.5 s (96); rain pools (≤ 6) and flood water (≤ 3) that outlast it |
| Earth, Cataclysm | `cataclysm`, 3 s | 10 eruptions out to 780 px: 45 damage, mass-scaled shove, a `fault_line` and a visible crater |
| Air, Tempest | `tempest`, radius 260, 10 s, placed within 360 | pull 220 and swirl 260, 4 damage every ⅓ s (120), gathers movable fields, turns enemy projectiles |

Casting commits for the wind-up (0.3–0.4 s); dodge can cancel afterwards; movement and casting continue while effects persist.

## 3. Primitives
**Reused:** action outputs, field store, tick effects, pull, piercing projectiles, radial effect, reaction rules, Manipulate verbs, statuses.
**New** (all default to previous behaviour): repeating emitter (+ one-shot burst), `projectile.max_hits`, output `turn_deg`, `swirl`, `turns_projectiles`, `meter: false`, `source` + `rules.reserved_phenomena` (shipped 8). No new runtime state beyond what was already hashed; snapshot stays v7.

## 4. Reaction participation
Sources carry no tags and react with nothing; their products do, through existing rules only: embers or Fire on water → Steam (a test turns all 30 wakes in the front's path); Cataclysm's fault lines → magma seam on heat, mud trench on water; Tempest brings movable fields together; Vent and Draw work on the products. The permanent pool stays protected.

## 5. Persistence and aftermath
Effects keep element, owner, captured team and credit after a swap or death. Recasting the same element replaces your own source; its products remain. Children outside the arena are skipped. At a full store children are skipped and counted; the source itself uses reserved slots.

## 6. Meter and attribution findings
- Each Ultimate's **own damage returns 0 meter** (tested over its full lifetime with 100 targets), which ends the old self-refund.
- Vent bursts and ruptures on Ultimate products charge; turned enemy bolts charge; moved Ultimate patches don't.
- **⚠ Open finding: reaction damage can refill the meter completely** (policy A charges reactions). Three routes were measured on static targets; all other single casts beside the pool and all other pairs returned **0**.

| Route | Mechanism | Targets → meter |
| --- | --- | --- |
| **Fire alone, beside the pool** | ember patches on the permanent pool keep making Steam (`pool_steam`, every 90 ticks per patch) | 3 → 100 (about 3 s), 6 → 100, 12 → 100 (about 1.5 s) |
| **Water + Fire** (either order) | rain × embers → Steam | 3 → 72–100; 10 and 25 → 100 |
| **Fire then Earth** | embers × fault lines → magma seams (Earth then Fire returns 0) | 3 → 94; 10 and 25 → 100 |

  So a crowd near water, or Fire paired with Water or Earth, can sustain repeated casts. The approved design reports this and adds no safeguard without the owner's decision. Static targets overstate a moving fight. The pool is in the sandbox and Magic Lab. Tests `known_*` in `tests/ultimates.rs` pin two of these routes.
- The base Ultimate (reachable only with no element) still refunds itself, by decision, so M4 baselines stay comparable.

## 7. Documentation
Decision register, game design, requirements, M5 spec and plan, ADR 0006 and 0011 amendments, pack contract, R11.1 brief, identity protocol, this record, [bench](../bench/m5-ultimates.md), worklog; correction in [0016](0016-m5b-earth-air.md) (aim previews).

## 8. Automated validation
`scripts/check.sh` passes: 484 tests across both feature sets (54 in `tests/ultimates.rs`), production and dev smoke tests, feedback test, main scene. Tests for each primitive were watched failing first. Mutation checks: meter flag removed from each persistent source, source flag removed from the front, reservation set to 0, turn guard removed.

**Presentation:** all four rendered on the Mac (windowed): front and embers, rain streaks and pools, craters with fault line, cyclone spiral. Aim previews now use the element variant (this also fixes Strike previews).

## 9. Benchmarks
[bench/m5-ultimates](../bench/m5-ultimates.md). M4 workloads identical; new Ultimate workloads tick p99 ≈ 0.34 ms on the Mac and ≤ 1.32 ms on the iPad.

## 10. Device observations
Quick benchmark on the reference iPad (build `d1e7ae5`): all six changed and new workloads hold 120 Hz, no frame over 16.7 ms, tick p99 ≤ 1.32 ms ([bench](../bench/m5-ultimates.md#device)). No gameplay observations yet.

## Final review
One independent whole-branch review. No critical findings; two important:
- **Fixed:** Infernal Tide stayed pinned to the arena wall and stacked its embers there. A travelling source now ends at the edge (test watched failing first).
- **Recorded, not changed:** the pool refill route (§6).

Deferred minor findings: live sources count against ordinary capacity (as the design words it, accepted); Tempest's pull can drag a turned bolt back inward; turning and swirl still act on a source's final tick; validation doesn't force a source's damaging children to be `meter: false`. (The stale comments and the turn preview are fixed below.)

## PR #13 technical follow-up
The owner restricted the external review to engineering correctness. **Deferred to future game balancing:** the meter refill routes (§6), unchanged. **Accepted:** reserved field capacity and best-effort secondary emissions.

| Check | Result |
| --- | --- |
| Four Ultimates under saturation | Deterministic (same state hash and counters twice). Fields never exceed `max_phenomena`; all 4 sources take reserved slots; peak = ordinary cap + 4 (`all_four_ultimates_under_saturation_…`) |
| Failed emissions | All 65 scheduled children are refused and counted (24 + 21 + 20); no crash; an eruption's burst still lands when its children are refused. The counting test fails if the counter is removed |
| Benchmarks | Casts, sources, peaks and refusals reported ([bench](../bench/m5-ultimates.md)); three device-run workloads cast no Ultimate in the device window |
| Device rerun | Not needed: identical state hashes between `d1e7ae5` and the current code |
| Fixes | Two stale comments (pierce bound, spawn limit, plus the refusal counter's); the line preview now uses the output's orientation (`preview_turn`, tests failed first) |

### Future technical considerations (documented, not changed)
- **Aggregate emitter work has no global budget.** Live *children* are bounded per rule (≤ 64) and by the store, but **bursts are not stored fields**: a burst-only rule is limited only to 32 positions per tick and 4 rules per source, and nothing caps the sum across sources. Shipped content produces at most one burst per 18 ticks. Add a per-tick burst budget before content uses dense bursts or many casters.
- **Opposing-team projectile turning:** two turning fields of different teams overlapping a projectile would flip it every tick. Unreachable today (only players cast Ultimates); decide a once-per-projectile policy before enemies or multiple teams get turners.
- **A cast is refused only if the store is completely full** (more than 8 extra sources beyond the ordinary cap); meter would be spent. Unreachable with one player (at most 2 sources).
- **Point-aimed line outputs** (the Air crosswind) still preview as a spot: the line appears along the aim from the caster, which the point preview doesn't draw. Observed during this check, not changed.

## Final technical approval (2026-12-01)
The external technical review of `d30c122` is complete: **approved for merge**.
- **Accepted:** deterministic four-Ultimate execution under saturation, bounded field storage, exact rejected-emission counting, benchmark verification and instrumentation, the line-preview orientation fix, and the documentation and debt tracking.
- **Device:** the existing run (`20261130T175605Z-EBA48F04`, build `d1e7ae5`) is accepted **for its documented workload scope** ([bench](../bench/m5-ultimates.md#what-the-device-run-exercised)); no further run for these changes. It does not cover four simultaneous Ultimates or a saturated store.
- **Validation at `d30c122`:** `scripts/check.sh` (484 tests across both feature sets, 54 in `tests/ultimates.rs`; smoke, feedback, main scene) and GitHub CI pass; simulation state hashes identical to the benchmarked build.
- **Preserved:** the future technical considerations above. The meter policy is unchanged (deferred to balancing).
- This is a technical approval, not gameplay acceptance of M5.

## Deviations from the plan (decisions taken during the build)
- `torrent` and `tempest` lifetimes are 721 and 601: a field expires before its final tick (existing behaviour), and this delivers the designed 96 and 120 damage. One extra rain pool appears on the storm's last tick.
- Cataclysm and craters are drawn as earth-coloured circles (the ground-line pattern draws a rectangle).
- An extra preview key shows how far Cataclysm reaches.
- Ultimate benchmark workloads pause other buttons for 1 s around each refill so the cast isn't swallowed.
- At maximum cast range, the far side of a storm is beyond Fire Vent's 300 px reach.
- One lint exemption on the shared radial effect.

## 11. Remaining tuning and design decisions
- The meter refill routes (above): **deferred to future game balancing** (owner, 2026-12-01). Options noted: accept, cap the gain while an Ultimate is live, or give no meter from reaction damage while one is live.
- All numbers; relative reward between the four; meter gain rate.
- Opposing-team cyclones would flip a shot every tick (unreachable: only players cast Ultimates).
- Waves, bolts and eruptions ignore walls (unchanged).
- The front looks like a thin lens; presentation polish belongs to R11.1.

## 12. Before closing M5
- **Done:** external technical review (approved); iPad quick benchmark (accepted for its documented scope); an informal owner play impression.
- **Done:** the owner reviewed all four Ultimates and found them fine ([record](../playtests/M5-ultimates-review-2026-12-01.md); partial: protocol answers not recorded).
- **Remaining:** designer review and the owner's decision to close M5. The meter loop is deferred to game balancing. No M7 or production claim.

## Closure (2026-12-01)
The owner closed M5 ([M5-CL](../design-decisions.md#m5-cl)). Open items carried forward; none was completed by closing:

| Item | Carried to |
| --- | --- |
| Full identity protocol unrecorded; elemental bending (R51-C01) not formally validated in play | M6.5 gate (proposed) |
| Designer review of the Ultimates not recorded | unscheduled |
| Environment source (pool) built, validation not recorded | M6 integration, before M6.5 |
| R11.1 spectacle validation plan not delivered | before M6.5 validation |
| Meter refill loop; all tuning, including M4 balancing | balancing (M6.5) |
| Four simultaneous Ultimates, a saturated store and fully overlapping fields at the cap unmeasured on the iPad | M7 sustained gate (proposed) |
| No per-tick burst budget; opposing-team turners; crosswind point preview; waves, bolts and fields ignore walls; transform ownership with companions | when content or M8/M9 reaches them |
