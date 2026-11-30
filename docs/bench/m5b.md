# M5b benchmark

- **Date:** 2026-11-30 · **Branch:** `m5b-earth-air` · **Workload:** [spec v4](horde-workload.md) (adds `concentrated_force`), seed 42.
- **Device run:** `20261130T062301Z-8190B3BB`, reference iPad (iPad13,4), release build, contract v7, workload spec v5. It includes the R51-C01 strikes: progressive Fire/Water/Earth/Air strikes, finishers and piercing waves (in `overlap` and `concentrated_force`). Raw results: [raw/m5b-20261130T062301Z-8190B3BB.txt](raw/m5b-20261130T062301Z-8190B3BB.txt).
  - The script's 900 s launch timeout ended before it pulled the results. The file was pulled separately and carries this run's id and its completion line.
  - Earlier attempts failed on connection, lock and auto-lock.

## Device (health bars: damaged; the off/all modes are within noise)
| Workload | live | frame p50 / p99 / max (ms) | frames > 16.7 ms | tick p50 / p99 / max (µs) | ticks > 4 ms | dropped |
| --- | --- | --- | --- | --- | --- | --- |
| horde300 | 300 | 8.33 / 8.36 / 8.64 | 0 | 381 / 1036 / 1081 | 0 | 0 |
| horde500 | 500 | 8.33 / 8.33 / 10.80 | 0 | 691 / 1313 / 1357 | 0 | 0 |
| concentrated300 | 300 | 8.33 / 8.33 / 12.36 | 0 | 345 / 642 / 841 | 0 | 0 |
| dense | 86 | 8.33 / 8.33 / 9.09 | 0 | 149 / 641 / 874 | 0 | 0 |
| dense_designed | 125 | 8.33 / 8.33 / 10.94 | 0 | 233 / 956 / 1135 | 0 | 0 |
| **overlap** (~200 fields) | 200 | 8.33 / 8.33 / 12.49 | 0 | 647 / 1260 / 1291 | 0 | 0 |
| **concentrated_force** | 301 | 8.33 / 8.33 / 9.09 | 0 | 468 / 767 / 796 | 0 | 0 |

**Result:**
- Every workload in every health-bar mode holds **120 Hz**: no frame over 16.7 ms, no tick over 4 ms, no dropped ticks. Worst frame 15.57 ms (`overlap`, all bars).
- Tick p99 ≤ 1.31 ms, the same ceiling as M5a.
- ~~The concentrated-crowd case with the real force primitives meets the M5 exit measurement requirement.~~ **Withdrawn:** `concentrated_force` ran Fire/Water here (see the correction below). The Earth/Air force-primitive case is not yet measured on the device.
- **Not measured:** the biggest new strike shapes inside the 500 crowd (the M4 workloads use base strikes by design). The analysis says the cost is negligible.

## Headless simulation (Mac, relative only, spec v4)
```
horde_bench spec=v4 seed=42 warmup=600 ticks window=60s (sim only)
horde300         live avg=299 min=190 fields avg=0 reactions=0 | tick_us p50=105 p99=254 max=290 | nav rebuilds=444 (7.4/s) avg=73us max=233us | events/tick avg=2.3 max=330 | deaths=1926 | near60 max=33 enclosure max=8/8 | hash=0c7f4daf738a3966
horde500         live avg=499 min=310 fields avg=0 reactions=0 | tick_us p50=176 p99=330 max=381 | nav rebuilds=640 (10.7/s) avg=73us max=115us | events/tick avg=3.6 max=570 | deaths=3119 | near60 max=52 enclosure max=8/8 | hash=c4b542c6cdaf8ffd
concentrated300  live avg=300 min=171 fields avg=0 reactions=0 | tick_us p50=112 p99=137 max=199 | nav rebuilds=33 (0.6/s) avg=71us max=80us | events/tick avg=1.4 max=387 | deaths=1141 | near60 max=33 enclosure max=5/8 | hash=3134b2b22edf1459
dense            live avg=69 min=0 fields avg=0 reactions=0 | tick_us p50=47 p99=201 max=218 | nav rebuilds=565 (9.4/s) avg=71us max=93us | events/tick avg=0.8 max=129 | deaths=570 | near60 max=29 enclosure max=8/8 | hash=c7bfb6f5c12cd9d4
dense_designed   live avg=71 min=2 fields avg=0 reactions=0 | tick_us p50=48 p99=216 max=277 | nav rebuilds=642 (10.7/s) avg=71us max=99us | events/tick avg=0.7 max=405 | deaths=547 | near60 max=44 enclosure max=8/8 | hash=52647a0f53c435d8
overlap          live avg=199 min=179 fields avg=199 reactions=989 | tick_us p50=158 p99=305 max=331 | nav rebuilds=417 (6.9/s) avg=73us max=81us | events/tick avg=5.6 max=67 | deaths=2228 | near60 max=10 enclosure max=4/8 | hash=7f88e4805dd765cd
concentrated_force live avg=300 min=190 fields avg=0 reactions=0 | tick_us p50=112 p99=137 max=199 | nav rebuilds=28 (0.5/s) avg=71us max=82us | events/tick avg=1.8 max=330 | deaths=1539 | near60 max=29 enclosure max=5/8 | hash=85bdc8762becda01
```
- The M4 workloads reproduce identical defeats, live counts and nav rebuilds.
- **`concentrated_force`** (*actually Fire/Water; see the correction below*): tick p99 137 µs (same as without force primitives); 1,539 defeats vs 1,141.
- **`overlap`:** p50 158 µs (M5a: 119), from the added motion, flow and pull passes and the mobile heat patches. Well inside the 4 ms budget.

## Correction (2026-11-30, M5 hardening)
`workload::setup` ignored `Workload::player` and used `bench_mage` (Fire/Water) for every magic workload. So **`concentrated_force` in this report ran Fire/Water, not the intended Earth/Air force primitives.**
- The device row above is a valid Fire/Water concentrated-crowd measurement, but **not** the Earth/Air force-primitive case.
- The step 14a statement that zeroing Earth/Air strike damage didn't change `concentrated_force` is explained by this bug.
- Fixed in [bench/m5-hardening](m5-hardening.md) (spec v6), which also gives the corrected numbers.
