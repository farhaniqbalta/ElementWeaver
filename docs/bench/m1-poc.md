# M1 PoC benchmark — iPad Pro 11" 3rd gen (M1, iPad13,4)

- **Date:** 2026-11-29
- **Build:** Godot 4.7.2 release export, gdext 0.5.6, Rust 1.100 release.
- **Workload:** trivial bouncing movers. No collisions, AI or VFX. Placeholder 8×8 quads in one MultiMesh.
- **Method:** each phase runs 1 s warmup + 5 s. `sim` = time to step all movers per frame; `buffer` = time to fetch the transform buffer and assign `MultiMesh.buffer`.
- **Reproduce:** this sweep runs automatically at launch (`godot/main.gd`). Pull the results with `xcrun devicectl device copy from --domain-type appDataContainer --domain-identifier dev.elementweaver.poc --source Documents/bench.txt`.

| Movers | Rust sim | GDScript sim | Rust buffer | GDScript buffer | Frame p50 / p99 |
| --- | --- | --- | --- | --- | --- |
| 300 | 4 µs | 271 µs | 42 µs | 34 µs | 8.33 / 8.33 ms |
| 1 000 | 11 µs | 747 µs | 90 µs | 58 µs | 8.33 / 8.33 ms |
| 3 000 | 28 µs | 1 554 µs | 186 µs | 101 µs | 8.33 / 8.33 ms |
| 10 000 | 80 µs | 2 788 µs | 463 µs | 143 µs | 8.33 / 8.33 ms |

## Findings
- The app holds 120 Hz (8.33 ms) in every phase without any ProMotion configuration.
- The Rust sim is about 35–70× faster than equivalent GDScript, which confirms GDScript is unsuitable for horde simulation.
- The buffer path is now the bigger Rust cost. `transform_buffer()` copies `Vec<f32>` into a new `PackedFloat32Array` every frame, while GDScript reuses its packed array. Fix in M2: keep a persistent `PackedFloat32Array` in the bridge, and write into it.
- Not measured: sustained thermals, GPU, memory, and a realistic workload. Those are M6.

## Raw
```
BENCH iPad13,4 rust movers=300 frames=601 frame_p50=8.33ms frame_p99=8.33ms sim_avg=4us buffer_avg=42us
BENCH iPad13,4 gdscript movers=300 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=271us buffer_avg=34us
BENCH iPad13,4 rust movers=1000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=11us buffer_avg=90us
BENCH iPad13,4 gdscript movers=1000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=747us buffer_avg=58us
BENCH iPad13,4 rust movers=3000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=28us buffer_avg=186us
BENCH iPad13,4 gdscript movers=3000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=1554us buffer_avg=101us
BENCH iPad13,4 rust movers=10000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=80us buffer_avg=463us
BENCH iPad13,4 gdscript movers=10000 frames=600 frame_p50=8.33ms frame_p99=8.33ms sim_avg=2788us buffer_avg=143us
BENCH done
```
