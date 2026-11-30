# 0018 — M5 element Ultimates (R51-C02)

**Status:** implemented on branch `m5-ultimates`; **not validated in play.** M5 stays open until the owner's review. No M6 work.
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
- Each Ultimate alone returns **0 meter** (tested over its full lifetime with 100 targets), including against the old self-refund.
- Vent bursts and ruptures on Ultimate products charge; turned enemy bolts charge; moved Ultimate patches don't.
- **⚠ Open finding: Fire + Water together refill the meter completely.** Steam created by rain × embers is a reaction product, so its damage charges. Measured on static targets, casting both about 2 s apart:

| Targets | Meter afterwards |
| --- | --- |
| 3 | 80–84 |
| 10 | 100 (about 2–3 s after the second cast's effect) |
| 25 | 100 (1.5–2 s) |
| 80 | 100 (1–1.2 s) |

  With two equipped elements this allows alternating casts indefinitely in a crowd. The approved design reports it and adds no safeguard without the owner's decision. Static targets overstate a moving fight; the play review should judge it.
- The base Ultimate (reachable only with no element) still refunds itself, by decision, so M4 baselines stay comparable.

## 7. Documentation
Decision register, game design, requirements, M5 spec and plan, ADR 0006 and 0011 amendments, pack contract, R11.1 brief, identity protocol, this record, [bench](../bench/m5-ultimates.md), worklog; correction in [0016](0016-m5b-earth-air.md) (aim previews).

## 8. Automated validation
`scripts/check.sh` passes: 472 tests across both feature sets (48 in `tests/ultimates.rs`), production and dev smoke tests, feedback test, main scene. Tests for each primitive were watched failing first. Mutation checks: meter flag removed from each persistent source, source flag removed from the front, reservation set to 0, turn guard removed.

**Presentation:** all four rendered on the Mac (windowed): front and embers, rain streaks and pools, craters with fault line, cyclone spiral. Aim previews now use the element variant (this also fixes Strike previews).

## 9. Benchmarks
[bench/m5-ultimates](../bench/m5-ultimates.md). M4 workloads identical; new Ultimate workloads tick p99 ≈ 0.34 ms on the Mac.

## 10. Device observations
None yet.

## Deviations from the plan (decisions taken during the build)
- `torrent` and `tempest` lifetimes are 721 and 601: a field expires before its final tick (existing behaviour), and this delivers the designed 96 and 120 damage. One extra rain pool appears on the storm's last tick.
- Cataclysm and craters are drawn as earth-coloured circles (the ground-line pattern draws a rectangle).
- An extra preview key shows how far Cataclysm reaches.
- Ultimate benchmark workloads pause other buttons for 1 s around each refill so the cast isn't swallowed.
- At maximum cast range, the far side of a storm is beyond Fire Vent's 300 px reach.
- One lint exemption on the shared radial effect.

## 11. Remaining tuning and design decisions
- The Fire + Water meter loop (above): accept, cap, or exclude reaction damage while an Ultimate is live.
- All numbers; relative reward between the four; meter gain rate.
- Opposing-team cyclones would flip a shot every tick (unreachable: only players cast Ultimates).
- Waves, bolts and eruptions ignore walls (unchanged).
- The front looks like a thin lens; presentation polish belongs to R11.1.

## 12. Before closing M5
The owner's iPad review of the four Ultimates ([protocol, step 4](../playtests/M5-exit-identity-protocol.md)), also the retest trigger for the M5-X01 exception; designer review; the device benchmark; a decision on the meter loop. No M7 or production claim.
