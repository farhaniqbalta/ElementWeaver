# M5 hardening benchmark (2026-11-30)

- **Branch:** `m5-hardening`. **Workload spec:** v6 (adds `horde500_fw` and `horde500_ea`; fixes `setup` to honour the declared player).
- **Machine:** Mac, headless, seed 42, 60 s window. These are **relative indicators, not device results** (ADR 0003). Before and after were measured in the same session.

## Spec workloads: baseline (unmodified main) vs hardened
| Workload | Defeats, base → new | Reactions | Tick p50 / p99 µs, base → new |
| --- | --- | --- | --- |
| horde300 | 1926 → 1926 | 0 | 105/253 → 104/254 |
| horde500 | 3119 → 3119 | 0 | 176/330 → 176/338 |
| concentrated300 | 1141 → 1141 | 0 | 112/147 → 111/142 |
| dense | 570 → 570 | 0 | 47/200 → 47/202 |
| dense_designed | 547 → 547 | 0 | 47/217 → 46/220 |
| overlap | 2266 → 2266 | 979 → 979 | 159/301 → 161/305 |
| concentrated_force | 1722 (**ran Fire/Water**, bug) → **9566 (Earth/Air, corrected)** | 35 → 0 | 116/131 → 127/195 |
| **horde500_fw** (new) | 3552 | 23 | 169/321 |
| **horde500_ea** (new) | 3458 | 0 | 170/325 |

- Defeats and reaction counts are identical for every workload whose definition didn't change.
- State hashes differ only because the new `capacity_blocked` counter is hashed.
- Progressive strikes in the 500 crowd cost about what the base-strike `horde500` does (p99 ~321–325 µs vs 338 µs).

## Stress cases (`magic_stress`, 20 s, outside the spec)
| Case | Tick p50 / p99 µs, base → new | Reactions | Truncated, base → new* | Dropped, base → new | Capacity blocked | Live seams |
| --- | --- | --- | --- | --- | --- | --- |
| dense_overlap (~252 fields, nearly all overlapping) | 534/1149 → 532/857 | 377 | 11 → 8329 | 114 → 212 | 0 | — |
| saturation (+ fault lines every 10 ticks) | 718/792 → 708/779 | 451 | 10 → 9494 | 49 → 0 | 0 | 37 |
| full_store (store full; heat patches at the pool) | 1008/1068 → 952/1132 | 60 → 24 | 0 | 0 | 0 → 2868 | — |
| carry_churn (Air turning ~120 bolts) | 41/49 → 41/47 | 0 | 0 | 0 | 0 | — |

\*`truncated` changed meaning: it was the number of truncation events and is now the number of candidates beyond the bound.

- **full_store:** on main, 60 "reactions" fired, many with no product (the Steam was silently lost). Now 24 complete reactions, and blocked ones wait.
- **Cost:** the all-pairs discovery around 250 fully overlapping fields is **0.5–1.1 ms per tick on the Mac, before and after**. It's a recorded profiling target (ADR 0011 amendment), not changed without device evidence. Shipped play reaches about 200 fields in `overlap`, which runs at p99 1.26 ms on the iPad.

## Device
**Not yet measured.** The quick run (`overlap`, `concentrated_force`, `horde500_fw`, `horde500_ea`) failed to launch because the iPad was locked, twice: build `933fe36` (run `20261130T135423Z-6D63D850`) and build `4474e28` (run `20261130T142154Z-7BD9C6CB`). The hardened build is installed. Rerun: `scripts/bench-ios.sh <udid> 240 quick`, about 2 minutes. That run is also the first device measurement of the real Earth/Air force-primitive crowd case.
