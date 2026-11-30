# M5b benchmark

- **Date:** 2026-11-30 · **Branch:** `m5b-earth-air` · **Workload:** [spec v4](horde-workload.md) (adds `concentrated_force`), seed 42.
- **Device run: pending.** Three attempts on the reference iPad did not complete:
  - two installs failed on a dropped wireless connection ("connection reset by peer");
  - one launch was refused with the iPad locked;
  - one run started but did not finish within 15 minutes (most likely auto-lock or the app leaving the foreground, which pauses the benchmark).

  No M5b device numbers exist yet. Rerun with `scripts/bench-ios.sh <udid> 900 horde` with Auto-Lock off and the app kept in front (USB preferred).
- **Latest device evidence:** [bench/m5a](m5a.md) (M5a build). It covers all workloads except `concentrated_force`; Earth/Air content didn't exist then.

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
- **`concentrated_force`:** 300 packed enemies under Earth Fault, ground shock and Air Carry. Tick p99 137 µs (same as without force primitives); 1,539 defeats vs 1,141.
- **`overlap`:** p50 158 µs (M5a: 119), from the added motion, flow and pull passes and the mobile heat patches. Well inside the 4 ms budget.
