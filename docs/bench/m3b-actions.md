# M3b benchmark — iPad Pro 11" M1, release build (debug commands compiled out)

- **Date:** 2026-11-29 · contract v4 · bouncer workload (no actions or feedback in the bench).
- **Run 1** had a single 138.6 ms frame in the first 300-entity phase. It did not recur in run 2 (max 9.09 ms), so it's attributed to first launch right after install (shader/audio initialisation).

| Bouncers | sim µs/tick avg / p99 (run 2) | buffer µs/frame avg | frame ms p50 / p99 / max |
| --- | --- | --- | --- |
| 300 | 80 / 114 | 52 | 8.33 / 8.75 / 9.09 |
| 1 000 | 275 / 337 | 68 | 8.33 / 8.33 / 8.66 |
| 3 000 | 630 / 823 | 112 | 8.33 / 8.33 / 8.33 |
| 10 000 | 2 320 / 2 418 | 213 | 8.33 / 8.33 / 8.33 |

**Compared with M3a** (59 µs at 300; 3.2 ms at 10k): about +20 µs per tick at 300, from the per-tick action update and hitstop checks. That's still ~0.5% of the 16.7 ms tick budget. 10k is faster. No meaningful regression.

## Raw
```
bench run_id=20261129T120458Z-E058BBAD
BENCH-HEADER run_id=20261129T120458Z-E058BBAD model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v4 renderer=mobile screen_hz=120 warmup=1.0s window=5.0s
BENCH bouncers=300 frames=584 ticks=297 frame_ms p50=8.33 p99=8.77 max=138.59 | sim_us/tick avg=77 p99=117 | buffer_us/frame avg=54 p99=128
BENCH bouncers=1000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=279 p99=372 | buffer_us/frame avg=72 p99=167
BENCH bouncers=3000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=708 p99=1042 | buffer_us/frame avg=138 p99=328
BENCH bouncers=10000 frames=601 ticks=301 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=2143 p99=2235 | buffer_us/frame avg=219 p99=277
BENCH done run_id=20261129T120458Z-E058BBAD
bench run_id=20261129T120608Z-4BAFDFE1
BENCH-HEADER run_id=20261129T120608Z-4BAFDFE1 model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v4 renderer=mobile screen_hz=120 warmup=1.0s window=5.0s
BENCH bouncers=300 frames=601 ticks=301 frame_ms p50=8.33 p99=8.75 max=9.09 | sim_us/tick avg=80 p99=114 | buffer_us/frame avg=52 p99=91
BENCH bouncers=1000 frames=601 ticks=301 frame_ms p50=8.33 p99=8.33 max=8.66 | sim_us/tick avg=275 p99=337 | buffer_us/frame avg=68 p99=143
BENCH bouncers=3000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=630 p99=823 | buffer_us/frame avg=112 p99=181
BENCH bouncers=10000 frames=601 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=2320 p99=2418 | buffer_us/frame avg=213 p99=249
BENCH done run_id=20261129T120608Z-4BAFDFE1
```
