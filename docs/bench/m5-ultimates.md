# M5 element Ultimates benchmark (2026-12-01)

- **Branch:** `m5-ultimates`. **Workload spec:** v7 (element Ultimates; adds `ult500_fw`, `ult500_ea`).
- **Machine:** Mac, headless, seed 42, 60 s window. **Relative indicators, not device results** (ADR 0003).

## Spec workloads
Re-run for the PR #13 technical follow-up (includes the wall fix; the first table predated it, which changed `ult500_fw` defeats from 4847 to 4848). "Ultimates cast" counts element Ultimate actions in the 60 s window; "sources" and the peaks cover the whole run including the 600-tick warm-up, so sources can exceed casts.

| Workload | Ultimates cast | sources created | peak sources | peak fields | refused | capacity-blocked | reactions | tick p50 / p99 µs | defeats | defeats on v6 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| horde300 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 106 / 258 | 1926 | 1926 |
| horde500 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 178 / 337 | 3119 | 3119 |
| concentrated300 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 113 / 142 | 1141 | 1141 |
| dense | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 48 / 204 | 570 | 570 |
| dense_designed | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 46 / 220 | 547 | 547 |
| overlap | 0 | 0 | 0 | 208 | 0 | 0 | 979 | 175 / 322 | 2266 | 2266 |
| concentrated_force | 2 | 2 | 1 | 6 | 0 | 0 | 0 | 133 / 212 | 12243 | 9566 |
| horde500_fw | 1 | 1 | 1 | 33 | 0 | 0 | 20 | 173 / 333 | 3608 | 3552 |
| horde500_ea | 4 | 5 | 1 | 7 | 0 | 0 | 0 | 172 / 325 | 3444 | 3458 |
| **ult500_fw** | 10 | 12 | 2 | 48 | 0 | 0 | 36 | 180 / 330 | 4848 | new |
| **ult500_ea** | 13 | 15 | 2 | 9 | 0 | 0 | 0 | 178 / 332 | 3873 | new |

- **M4 workloads are identical** in defeats (the benchmark player has no element, so it casts the base Ultimate).
- Under meter policy A the older magic workloads cast element Ultimates rarely (0–4 per minute).
- **No spec workload reaches the field cap or refuses a spawn**, and none has more than 2 sources live. Saturation is covered by the test and stress case below.
- `workload::tests::magic_workloads_execute_their_elements_actions` asserts that each started Ultimate creates its source.
- `concentrated_force`, `horde500_fw` and `horde500_ea` have different content from v6: their device numbers in [m5-hardening](m5-hardening.md) predate the element Ultimates.

## Stress cases (`magic_stress`, 20 s; effective field cap 248)
| Case | fields avg | tick p50 / p99 µs | notes |
| --- | --- | --- | --- |
| dense_overlap | 244 | 583 / 1202 | truncated 7607, dropped 194 |
| saturation | 244 | 760 / 869 | 38 live seams |
| full_store | 246 | 1019 / 1191 | 2868 capacity-blocked, nothing lost |
| carry_churn | 119 | 44 / 54 | |
| **ult_full_store** | 247 | 1117 / 1209–2095 (two runs) | 10 casts, 10 sources (none lost), peak 2 sources, peak 250 fields, 136 children refused and counted |

## Device
- **Run:** `20261130T175605Z-EBA48F04`, reference iPad (iPad13,4), release build of `d1e7ae5`, contract v7, quick mode (health bars: damaged), 3 s warm-up + 20 s window, seed 42. Raw: [raw/m5-ultimates-20261130T175605Z-EBA48F04.txt](raw/m5-ultimates-20261130T175605Z-EBA48F04.txt).

| Workload | live | frame p50 / p99 / max (ms) | frames > 16.7 ms | tick p50 / p99 / max (µs) | ticks > 4 ms | dropped | feedback p99 (µs) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| overlap | 200 | 8.33 / 8.33 / 8.33 | 0 | 692 / 1320 / 1351 | 0 | 0 | 1683 |
| concentrated_force | 297 | 8.33 / 8.33 / 9.09 | 0 | 397 / 612 / 806 | 0 | 0 | 2234 |
| horde500_fw | 500 | 8.33 / 8.33 / 13.94 | 0 | 569 / 1314 / 1368 | 0 | 0 | 1729 |
| horde500_ea | 500 | 8.33 / 8.33 / 13.96 | 0 | 669 / 1295 / 1358 | 0 | 0 | 1850 |
| **ult500_fw** | 500 | 8.33 / 8.33 / 14.72 | 0 | 577 / 1302 / 1352 | 0 | 0 | 1787 |
| **ult500_ea** | 500 | 8.33 / 8.33 / 9.09 | 0 | 663 / 1292 / 1328 | 0 | 0 | 1845 |

**Result:** every workload holds 120 Hz, with no frame over 16.7 ms, no tick over 4 ms and no dropped ticks. Tick p99 ≤ 1.32 ms.

**Limits:**
- Health bars "damaged" only; the five M4 workloads were not rerun (their definitions and headless results are unchanged).
- The Ultimate workloads cast one caster's two Ultimates in turn (every 6 s). All four at once, and `magic_stress` (including a full store), are headless only.
- Memory and thermal behaviour were not observed. No M7 sustained or production claim.


### What the device run exercised
The quick run does not record casts. These counts come from the headless runner over the same window (`horde_bench <workload> 20 180`: 3 s warm-up, 20 s), which runs the same deterministic workload code; they are **not device measurements**.

| Workload | Ultimates cast in the window | sources over the run | peak sources | peak fields |
| --- | --- | --- | --- | --- |
| overlap | **0** | 0 | 0 | 208 |
| concentrated_force | **0** | 0 | 0 | 1 |
| horde500_fw | **0** | 0 | 0 | 12 |
| horde500_ea | 2 | 2 | 1 | 7 |
| ult500_fw | 3 | 4 | 2 | 29 |
| ult500_ea | 4 | 5 | 2 | 8 |

So on the device, element Ultimates were exercised by `horde500_ea`, `ult500_fw` and `ult500_ea` only, with at most 2 sources live and no refusals. Four simultaneous Ultimates and a saturated store have **not** run on the device.

### Does later code need a new device run?
No. After the benchmarked build (`d1e7ae5`) the changes are documentation, tests, benchmark instrumentation, code comments, one extra preview key in the bridge dictionary and the drag-preview drawing (not used in benchmark runs). Headless state hashes of all six device workloads are **identical** between `d1e7ae5` and the current code.
