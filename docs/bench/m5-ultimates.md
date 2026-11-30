# M5 element Ultimates benchmark (2026-12-01)

- **Branch:** `m5-ultimates`. **Workload spec:** v7 (element Ultimates; adds `ult500_fw`, `ult500_ea`).
- **Machine:** Mac, headless, seed 42, 60 s window. **Relative indicators, not device results** (ADR 0003).

## Spec workloads
| Workload | Ultimates cast in window | live fields avg | reactions | tick p50 / p99 µs | defeats | defeats on v6 |
| --- | --- | --- | --- | --- | --- | --- |
| horde300 | 0 | 0 | 0 | 107 / 260 | 1926 | 1926 |
| horde500 | 0 | 0 | 0 | 181 / 343 | 3119 | 3119 |
| concentrated300 | 0 | 0 | 0 | 114 / 188 | 1141 | 1141 |
| dense | 0 | 0 | 0 | 48 / 207 | 570 | 570 |
| dense_designed | 0 | 0 | 0 | 47 / 223 | 547 | 547 |
| overlap | 0 | 199 | 979 | 176 / 323 | 2266 | 2266 |
| concentrated_force | 2 | 1 | 0 | 133 / 211 | 12243 | 9566 |
| horde500_fw | 1 | 11 | 20 | 174 / 335 | 3608 | 3552 |
| horde500_ea | 4 | 1 | 0 | 172 / 327 | 3444 | 3458 |
| **ult500_fw** | 10 | 25 | 36 | 182 / 335 | 4847 | new |
| **ult500_ea** | 13 | 3 | 0 | 179 / 332 | 3873 | new |

- **M4 workloads are identical** (the benchmark player has no element, so it casts the base Ultimate).
- The "Ultimates cast" column counts element Ultimates only (the base one isn't counted).
- Under meter policy A the older magic workloads cast element Ultimates rarely (0–4 per minute), as expected.
- `concentrated_force`, `horde500_fw` and `horde500_ea` have different content from v6: their device numbers in [m5-hardening](m5-hardening.md) predate the element Ultimates.

## Stress cases (`magic_stress`, 20 s; effective field cap 248)
| Case | fields avg | tick p50 / p99 µs | notes |
| --- | --- | --- | --- |
| dense_overlap | 244 | 583 / 1202 | truncated 7607, dropped 194 |
| saturation | 244 | 760 / 869 | 38 live seams |
| full_store | 246 | 1019 / 1191 | 2868 capacity-blocked, nothing lost |
| carry_churn | 119 | 44 / 54 | |
| **ult_full_store** | 247 | 1117 / 1209–2095 (two runs) | 10 sources cast into a full store; none lost |

## Device
Not measured yet.
