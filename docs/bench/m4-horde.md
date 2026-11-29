# M4 horde benchmark — iPad Pro 11" M1, release build

- **Date:** 2026-11-29 · **Build:** branch `m4-horde-slice`. Runs 1–2 at `59aa342`; run 3 (health-bar modes) adds only the bench mode and the worst-case bar flag (commit after `7de4a90`). Production bridge production bridge (debug commands compiled out), contract v5.
- **Workload:** [spec v0](horde-workload.md), seed 42.
- **Device:** iPad13,4, iOS. Godot 4.7.2 Mobile renderer. Screen 120 Hz (ProMotion). Debug HUD label visible (`overlay=hud`).
- **Thermal:** not instrumented and not recorded. There were two consecutive ~4-minute runs, then the legacy sweep. These are early characterization results, not the [M7 sustained gate](../milestones/M7-hordes-full.md).

## Corrections to the v0 device metrics
The PR #7 engineering review and its follow-up found two measurement defects in the v0 device runs below (runs 1–3). The numbers are kept unchanged as **historical v0 measurements**:
1. **`sim_us/tick` is frame-averaged, not per tick.** It is the frame's total sim time divided by the ticks run that frame. Its p99 is a p99 over frames, so a slow tick sharing a frame with a fast one is averaged down. v1 records individual tick durations (`tick_us`) in the bridge.
2. **Horde frame statistics covered only the last ~5 s of each 20 s window.** `frame_ms` p50/p99/max and the over-16.7 ms counts were computed from the HUD's rolling 600-frame buffer, which holds 5 s at 120 Hz. The legacy bouncer sweep (5 s windows) was unaffected. v1 collects every frame of the window and also reports frames over 8.33 ms.

The v1 device rerun is listed under [v1 results](#v1-results-pr-7-review-corrections). Mac headless results are not affected: `horde_bench` always timed individual ticks over the whole window.

## v0 results (run 2; run 1 matches within a few µs, raw logs below)
| Workload | Health bars | Live avg | Frame ms p50 / p99 / max | > 16.7 ms | Sim µs/tick avg / p99 | Buffer µs avg | Snapshot µs avg | Feedback µs avg / p99 | Events/frame max | Nav rebuilds (µs avg / max) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| horde300 | on | 300 | 8.33 / 8.33 / 8.33 | 0 | 366 / 946 | 41 | 18 | 755 / 1760 | 330 | 200 (245 / 353)¹ |
| horde300 | off | 300 | 8.33 / 9.09 / 11.29 | 0 | 362 / 949 | 41 | 19 | 751 / 1780 | 330 | |
| horde500 | on | 500 | 8.33 / 9.09 / 12.07 | 0 | 608 / 1218 | 42 | 27 | 991 / 2262 | 471 | 206 (267 / 337)¹ |
| horde500 | off | 500 | 8.33 / 8.33 / 8.33 | 0 | 611 / 1225 | 42 | 26 | 989 / 2264 | 471 | |
| concentrated300 | on | 300 | 8.33 / 8.33 / 8.33 | 0 | 337 / 577 | 44 | 19 | 713 / 2149 | 408 | 69 (226 / 329)¹ |
| concentrated300 | off | 300 | 8.33 / 8.33 / 8.33 | 0 | 337 / 586 | 44 | 19 | 709 / 2129 | 408 | |
| dense (designed) | on | 86 | 8.33 / 9.09 / 9.09 | 0 | 153 / 605 | 32 | 12 | 360 / 1025 | 93 | 187 (227 / 342)¹ |
| dense (designed) | off | 86 | 8.33 / 9.09 / 9.09 | 0 | 155 / 631 | 32 | 12 | 363 / 1052 | 93 | |

¹ From run 1. Rebuild counts and costs per window are identical between the bars-on and bars-off phases, because the workload is deterministic.

## v0 findings (historical; see corrections above)
- **120 Hz held in every workload, including 500 enemies with defeat bursts of up to 471 events in one frame.** No frame exceeded the 16.7 ms (60 Hz) budget across three runs. The worst single frame was 15.45 ms (run 1, dense); otherwise the maximum was ≤ 14.1 ms.
- **Sim:** p99 0.95 ms at 300 and 1.22 ms at 500, within the M7 sim tick budget of 4 ms. p99 spikes coincide with flow-field rebuilds (~0.25 ms each on device, two movement classes) and same-tick mass defeats.
- **Presentation:** `feedback.gd` (GDScript) is the largest per-frame CPU cost: ~0.75 ms average at 300 and ~1.0 ms at 500, p99 up to 2.3 ms. It is the first optimization target if production presentation adds load. Bridge buffer capture (~40 µs) and snapshot reads (~20–27 µs) are small.
- **Health bars** (run 3, with a worst-case mode added: one bar for **every** actor):

  | Workload | Feedback µs avg: damaged-only / off / every actor | Frames over 16.7 ms |
  | --- | --- | --- |
  | horde300 | 785 / 771 / 963 | 0 |
  | horde500 | 1024 / 1017 / 1240 | 0 |
  | concentrated300 | 744 / 732 / 926 | 0 |
  | dense | 382 / 372 / 442 | 0 |

  The default damaged-only rule costs nothing measurable, because the fragile swarm dies in one hit. The worst case, bars on every actor, adds ~0.19 ms per frame at 300 and ~0.22 ms at 500 (snapshot reads plus the GDScript loop and draws), and 120 Hz still holds. **Bars stay in the benchmark.** Their cost is bounded by that worst case.
- **Concentrated crowd:** 300 swarm around a stationary player stays below 0.6 ms sim p99, with two collision passes.
- **Historical bouncer sweep** (same build, raw below): 114 µs/tick at 300 (M3b: 80), 1.3 ms at 3,000 (0.63) and 3.7 ms at 10,000 (2.3). The increase comes from the second collision relaxation pass added in M4 ([ADR 0010](../decisions/0010-horde-ai-navigation.md)). 120 Hz still held at every size.

## Headless simulation (Mac, relative only)
Apple M1 MacBook Pro, `cargo run --release -p game-core --example horde_bench -- all 60`. State hashes matched across repeated runs.
```
horde_bench spec=v0 seed=42 warmup=600 ticks window=60s (sim only)
horde300         live avg=299 min=190 | tick_us p50=87 p99=295 max=1312 | nav rebuilds=444 (7.4/s) avg=88us max=453us | events/tick avg=2.3 max=330 | deaths=1926 | near60 max=33 enclosure max=8/8 | hash=fe86b4af02d54d87
horde500         live avg=499 min=236 | tick_us p50=158 p99=417 max=1748 | nav rebuilds=638 (10.6/s) avg=82us max=253us | events/tick avg=3.6 max=792 | deaths=3128 | near60 max=52 enclosure max=8/8 | hash=05716d4804fdc2ed
concentrated300  live avg=300 min=171 | tick_us p50=92 p99=188 max=463 | nav rebuilds=33 (0.6/s) avg=82us max=6907us | events/tick avg=1.4 max=387 | deaths=1141 | near60 max=33 enclosure max=5/8 | hash=262e98bb8b0d3934
dense            live avg=69 min=0 | tick_us p50=29 p99=239 max=561 | nav rebuilds=565 (9.4/s) avg=86us max=280us | events/tick avg=0.8 max=129 | deaths=570 | near60 max=29 enclosure max=8/8 | hash=8b91b4e4f6fd952a
```

## Raw device logs
Runs 1 and 2: bars on and off. Run 3: damaged-only, off and every actor. Then the legacy bouncer sweep.
```
bench run_id=20261129T153834Z-EDC0A348
BENCH-HEADER run_id=20261129T153834Z-EDC0A348 mode=horde model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v5 renderer=mobile screen_hz=120 warmup=3.0s window=20.0s seed=42 overlay=hud
BENCH workload=horde300 health_bars=true frames=2401 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=363 p99=956 | buffer_us avg=39 p99=95 | snapshot_us avg=18 p99=29 | feedback_us avg=764 p99=1779 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=245 max_us=353
BENCH workload=horde300 health_bars=false frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=366 p99=950 | buffer_us avg=40 p99=98 | snapshot_us avg=18 p99=30 | feedback_us avg=762 p99=1795 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=242 max_us=338
BENCH workload=horde500 health_bars=true frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=9.09 max=11.78 over16.7=0 | sim_us/tick avg=609 p99=1216 | buffer_us avg=42 p99=105 | snapshot_us avg=26 p99=40 | feedback_us avg=994 p99=2309 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=267 max_us=337
BENCH workload=horde500 health_bars=false frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=606 p99=1222 | buffer_us avg=43 p99=107 | snapshot_us avg=26 p99=39 | feedback_us avg=992 p99=2283 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=266 max_us=342
BENCH workload=concentrated300 health_bars=true frames=2399 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=14.08 over16.7=0 | sim_us/tick avg=341 p99=593 | buffer_us avg=43 p99=94 | snapshot_us avg=19 p99=33 | feedback_us avg=710 p99=2153 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=226 max_us=329
BENCH workload=concentrated300 health_bars=false frames=2401 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=347 p99=598 | buffer_us avg=46 p99=125 | snapshot_us avg=22 p99=44 | feedback_us avg=722 p99=2174 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=223 max_us=330
BENCH workload=dense health_bars=true frames=2400 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=8.33 max=15.45 over16.7=0 | sim_us/tick avg=173 p99=654 | buffer_us avg=36 p99=87 | snapshot_us avg=14 p99=32 | feedback_us avg=365 p99=1036 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=227 max_us=342
BENCH workload=dense health_bars=false frames=2400 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=176 p99=717 | buffer_us avg=36 p99=89 | snapshot_us avg=14 p99=31 | feedback_us avg=364 p99=1056 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=237 max_us=400
BENCH done run_id=20261129T153834Z-EDC0A348
bench run_id=20261129T154327Z-CB3F9262
BENCH-HEADER run_id=20261129T154327Z-CB3F9262 mode=horde model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v5 renderer=mobile screen_hz=120 warmup=3.0s window=20.0s seed=42 overlay=hud
BENCH workload=horde300 health_bars=true frames=2401 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=366 p99=946 | buffer_us avg=41 p99=102 | snapshot_us avg=18 p99=29 | feedback_us avg=755 p99=1760 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=243 max_us=383
BENCH workload=horde300 health_bars=false frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=9.09 max=11.29 over16.7=0 | sim_us/tick avg=362 p99=949 | buffer_us avg=41 p99=101 | snapshot_us avg=19 p99=30 | feedback_us avg=751 p99=1780 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=240 max_us=350
BENCH workload=horde500 health_bars=true frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=9.09 max=12.07 over16.7=0 | sim_us/tick avg=608 p99=1218 | buffer_us avg=42 p99=105 | snapshot_us avg=27 p99=40 | feedback_us avg=991 p99=2262 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=261 max_us=328
BENCH workload=horde500 health_bars=false frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=611 p99=1225 | buffer_us avg=42 p99=104 | snapshot_us avg=26 p99=38 | feedback_us avg=989 p99=2264 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=267 max_us=317
BENCH workload=concentrated300 health_bars=true frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=337 p99=577 | buffer_us avg=44 p99=91 | snapshot_us avg=19 p99=30 | feedback_us avg=713 p99=2149 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=220 max_us=316
BENCH workload=concentrated300 health_bars=false frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=337 p99=586 | buffer_us avg=44 p99=93 | snapshot_us avg=19 p99=30 | feedback_us avg=709 p99=2129 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=221 max_us=351
BENCH workload=dense health_bars=true frames=2399 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=9.09 max=9.09 over16.7=0 | sim_us/tick avg=153 p99=605 | buffer_us avg=32 p99=85 | snapshot_us avg=12 p99=22 | feedback_us avg=360 p99=1025 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=221 max_us=341
BENCH workload=dense health_bars=false frames=2400 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=9.09 max=9.09 over16.7=0 | sim_us/tick avg=155 p99=631 | buffer_us avg=32 p99=84 | snapshot_us avg=12 p99=21 | feedback_us avg=363 p99=1052 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=224 max_us=314
BENCH done run_id=20261129T154327Z-CB3F9262
bench run_id=20261129T155751Z-A8AFD6BB
BENCH-HEADER run_id=20261129T155751Z-A8AFD6BB mode=horde model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v5 renderer=mobile screen_hz=120 warmup=3.0s window=20.0s seed=42 overlay=hud
BENCH workload=horde300 health_bars=damaged frames=2401 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=369 p99=951 | buffer_us avg=40 p99=99 | snapshot_us avg=19 p99=31 | feedback_us avg=785 p99=1785 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=245 max_us=344
BENCH workload=horde300 health_bars=off frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.44 max=12.77 over16.7=0 | sim_us/tick avg=367 p99=951 | buffer_us avg=40 p99=99 | snapshot_us avg=19 p99=30 | feedback_us avg=771 p99=1812 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=239 max_us=347
BENCH workload=horde300 health_bars=all frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=384 p99=967 | buffer_us avg=31 p99=77 | snapshot_us avg=17 p99=29 | feedback_us avg=963 p99=1877 | events/frame avg=1.0 max=330 | nav rebuilds=200 avg_us=261 max_us=343
BENCH workload=horde500 health_bars=damaged frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=613 p99=1227 | buffer_us avg=42 p99=102 | snapshot_us avg=27 p99=40 | feedback_us avg=1024 p99=2265 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=265 max_us=324
BENCH workload=horde500 health_bars=off frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=612 p99=1220 | buffer_us avg=42 p99=107 | snapshot_us avg=27 p99=38 | feedback_us avg=1017 p99=2263 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=266 max_us=331
BENCH workload=horde500 health_bars=all frames=2400 ticks=1201 live_avg=500 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=584 p99=1218 | buffer_us avg=35 p99=75 | snapshot_us avg=24 p99=40 | feedback_us avg=1240 p99=2392 | events/frame avg=1.6 max=471 | nav rebuilds=206 avg_us=260 max_us=320
BENCH workload=concentrated300 health_bars=damaged frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=9.09 max=9.09 over16.7=0 | sim_us/tick avg=347 p99=610 | buffer_us avg=42 p99=89 | snapshot_us avg=19 p99=32 | feedback_us avg=744 p99=2177 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=233 max_us=322
BENCH workload=concentrated300 health_bars=off frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=347 p99=638 | buffer_us avg=42 p99=91 | snapshot_us avg=19 p99=30 | feedback_us avg=732 p99=2164 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=228 max_us=342
BENCH workload=concentrated300 health_bars=all frames=2400 ticks=1201 live_avg=300 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=365 p99=685 | buffer_us avg=32 p99=81 | snapshot_us avg=17 p99=30 | feedback_us avg=926 p99=2295 | events/frame avg=1.4 max=408 | nav rebuilds=69 avg_us=253 max_us=334
BENCH workload=dense health_bars=damaged frames=2400 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=152 p99=653 | buffer_us avg=32 p99=85 | snapshot_us avg=12 p99=21 | feedback_us avg=382 p99=1069 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=223 max_us=353
BENCH workload=dense health_bars=off frames=2400 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=8.33 max=8.33 over16.7=0 | sim_us/tick avg=151 p99=616 | buffer_us avg=32 p99=83 | snapshot_us avg=12 p99=22 | feedback_us avg=372 p99=1073 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=221 max_us=329
BENCH workload=dense health_bars=all frames=2400 ticks=1201 live_avg=86 | frame_ms p50=8.33 p99=8.33 max=13.66 over16.7=0 | sim_us/tick avg=149 p99=598 | buffer_us avg=31 p99=82 | snapshot_us avg=12 p99=20 | feedback_us avg=442 p99=1110 | events/frame avg=0.4 max=93 | nav rebuilds=187 avg_us=214 max_us=360
BENCH done run_id=20261129T155751Z-A8AFD6BB
bench run_id=20261129T154807Z-44D2A784
BENCH-HEADER run_id=20261129T154807Z-44D2A784 mode=legacy model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v5 renderer=mobile screen_hz=120 warmup=1.0s window=5.0s seed=42 overlay=hud
BENCH bouncers=300 frames=601 ticks=301 frame_ms p50=8.33 p99=8.44 max=9.09 | sim_us/tick avg=114 p99=129 | buffer_us/frame avg=58 p99=82
BENCH bouncers=1000 frames=601 ticks=301 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=432 p99=632 | buffer_us/frame avg=94 p99=165
BENCH bouncers=3000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=1336 p99=1441 | buffer_us/frame avg=138 p99=162
BENCH bouncers=10000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=3700 p99=3757 | buffer_us/frame avg=242 p99=259
BENCH done run_id=20261129T154807Z-44D2A784
```

## v1 results (PR #7 review corrections)

### Headless simulation (Mac, relative only), spec v1, after the corrections
```
horde_bench spec=v0 seed=42 warmup=600 ticks window=60s (sim only)
horde300         live avg=299 min=190 | tick_us p50=100 p99=258 max=285 | nav rebuilds=444 (7.4/s) avg=76us max=342us | events/tick avg=2.3 max=330 | deaths=1926 | near60 max=33 enclosure max=8/8 | hash=09e3441dd8aa9ddd
horde500         live avg=499 min=310 | tick_us p50=174 p99=392 max=1389 | nav rebuilds=640 (10.7/s) avg=79us max=411us | events/tick avg=3.6 max=570 | deaths=3119 | near60 max=52 enclosure max=8/8 | hash=a0d7ac2a958aa68c
concentrated300  live avg=300 min=171 | tick_us p50=105 p99=179 max=258 | nav rebuilds=33 (0.6/s) avg=73us max=200us | events/tick avg=1.4 max=387 | deaths=1141 | near60 max=33 enclosure max=5/8 | hash=5c1ea99154fb0f85
dense            live avg=69 min=0 | tick_us p50=40 p99=200 max=294 | nav rebuilds=565 (9.4/s) avg=72us max=145us | events/tick avg=0.8 max=129 | deaths=570 | near60 max=29 enclosure max=8/8 | hash=f45a1d7d988d2e42
```

Compared with the v0 headless run above (same machine, same workloads):

| Workload | tick µs p50 v0 → v1 | p99 v0 → v1 | max v0 → v1 |
| --- | --- | --- | --- |
| horde300 | 87 → 100 | 295 → 258 | 1312 → 285 |
| horde500 | 158 → 174 | 417 → 392 | 1748 → 1389 |
| concentrated300 | 92 → 105 | 188 → 179 | 463 → 258 |
| dense | 29 → 40 | 239 → 200 | 561 → 294 |

- **p50 rose ~10–15 µs per tick.** The clear-path segment test (P1.2) now runs for in-range enemies too, and admission bookkeeping is slightly larger. p99 and max did not regress; the lower maxima are within Mac scheduling noise.
- **Defeat counts are essentially unchanged.** State hashes changed, as expected from the behaviour corrections.
- **Not material** against the 4 ms sim tick budget.

### Device (reference iPad)
**Pending.** The corrected build installed, but the launch was refused because the iPad was locked ("Unable to launch … because the device was not, or could not be, unlocked"). No v1 device numbers have been produced. Rerun: `scripts/bench-ios.sh <udid> 420 horde`, with the iPad unlocked.
