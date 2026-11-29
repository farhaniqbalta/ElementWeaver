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
