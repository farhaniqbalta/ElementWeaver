# M2 benchmark — iPad Pro 11" 3rd gen (M1) vs Mac

- **Date:** 2026-11-29
- **Build:** release. **Workload:** bouncers with full M2 step, including grid rebuild ×2 and circle-collision resolution. Debug quads only.
- **Reproduce:** `scripts/bench-ios.sh <udid>` on the iPad; `Godot --path godot -- --bench` on the Mac.
- Values are averages per rendered frame. At 120 Hz that's about 0.5 tick per frame; at 60 Hz, 1 tick per frame.

| Bouncers | iPad sim | iPad buffer | iPad frame p50/p99 | Mac sim (60 Hz) | Mac buffer |
| --- | --- | --- | --- | --- | --- |
| 300 | 36 µs | 63 µs | 8.33 / 8.33 ms | 51 µs | 44 µs |
| 1 000 | 128 µs | 119 µs | 8.33 / 8.33 ms | 191 µs | 80 µs |
| 3 000 | 435 µs | 273 µs | 8.33 / 8.33 ms | 684 µs | 204 µs |
| 10 000 | 2 083 µs | 547 µs | 8.33 / 8.33 ms | 4 056 µs | 556 µs |

## Notes
- 120 Hz holds at every count. At 10k the arena is saturated (heavy overlap), which is a worst case for collision.
- Compared with M1, sim cost is about 9× higher at 300 because collisions are now included. It's still small against the 8.33 ms budget.
- Buffer time is mostly Godot's MultiMesh upload. The Rust-side per-frame Vec→Packed copy is gone (persistent PackedFloat32Array).
- Not measured: thermals, sustained runs, a realistic AI workload (M6).

## Raw (iPad)
```
BENCH iPad13,4 bouncers=300 frames=601 frame_p50=8.33ms frame_p99=8.33ms sim_avg=36us buffer_avg=63us
BENCH iPad13,4 bouncers=1000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=128us buffer_avg=119us
BENCH iPad13,4 bouncers=3000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=435us buffer_avg=273us
BENCH iPad13,4 bouncers=10000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=2083us buffer_avg=547us
BENCH done
```

## Revised methodology (2026-11-29, PR #1 review)
- Sim cost is now reported **per tick**, averaged only over frames that ran at least one tick. At 120 Hz, half the frames run no tick, so the per-frame averages above understate the cost of a tick by about 2×.
- p99 and max are added for frame, sim and buffer.
- Every result file starts with a header line: device, OS, Godot version, build type, contract, renderer, screen Hz, warmup and window.

| Bouncers | iPad sim µs/tick avg / p99 | iPad buffer µs/frame avg / p99 | Frame ms p50 / p99 / max |
| --- | --- | --- | --- |
| 300 | 59 / 97 | 52 / 77 | 8.33 / 8.42 / 9.09 |
| 1 000 | 268 / 383 | 117 / 149 | 8.33 / 8.37 / 8.42 |
| 3 000 | 918 / 1 395 | 277 / 426 | 8.33 / 8.33 / 8.33 |
| 10 000 | 4 112 / 4 734 | 550 / 581 | 8.33 / 8.33 / 8.33 |

Budget context: one tick must fit in 16.7 ms (60 Hz sim). At 300 entities, the p99 tick uses about 0.6% of that.

## Buffer reuse: A/B measurement (Mac, headless, 500 calls, best of 5)
Compares the persistent `PackedFloat32Array` against a fresh Vec plus `PackedFloat32Array::from` on every call (the M1 pattern):

| Entities | Reuse µs/call | Fresh µs/call | Saving |
| --- | --- | --- | --- |
| 300 | 1.2 | 1.5 | ~20% |
| 3 000 | 21.9 | 23.6 | ~7% |
| 10 000 | 107.8 | 115.7 | ~7% |

**Conclusion:** reuse removes one allocation and one copy per frame, but the saving is small. The bridge call is dominated by computing the transforms (sin/cos and interpolation per entity). The in-app "buffer" time (550 µs at 10k on the iPad) is mostly Godot's real MultiMesh upload, which a headless run doesn't measure. If M6 needs it, the next levers are skipping rotation for entities that don't rotate, and uploading only visible instances.

## Raw (iPad, revised)
```
BENCH-HEADER model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v1 renderer=mobile screen_hz=120 warmup=1.0s window=5.0s
BENCH bouncers=300 frames=601 ticks=301 frame_ms p50=8.33 p99=8.42 max=9.09 | sim_us/tick avg=59 p99=97 | buffer_us/frame avg=52 p99=77
BENCH bouncers=1000 frames=601 ticks=301 frame_ms p50=8.33 p99=8.37 max=8.42 | sim_us/tick avg=268 p99=383 | buffer_us/frame avg=117 p99=149
BENCH bouncers=3000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=918 p99=1395 | buffer_us/frame avg=277 p99=426
BENCH bouncers=10000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=4112 p99=4734 | buffer_us/frame avg=550 p99=581
BENCH done
```
