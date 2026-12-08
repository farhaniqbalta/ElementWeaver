# Isometric view with element VFX: device benchmark

- **Runs:** the effects-on run is `20261208T085435Z-92741F08`. The effects-off run, with `--no-water-vfx --no-earth-vfx --no-air-vfx --no-fire-vfx`, is `20261208T085926Z-3B004D4F`. Both ran back to back on the reference iPad (iPad13,4, 120 Hz) with the same settings:
  - Build: a release build of `8adfa32`. Its code matches `e610f89` and the M6.2 PR (#29, then #27).
  - Versions: contract v8, workload spec v8.
  - Quick mode: damaged health bars only, a 3 s warm-up and a 20 s window, seed 42, HUD visible.
  - Raw results: [effects on](raw/iso-vfx-on-20261208T085435Z-92741F08.txt) and [effects off](raw/iso-vfx-off-20261208T085926Z-3B004D4F.txt).
- **Purpose:** this is the performance assessment for [ISO-D01](../design-decisions.md#iso-d01). It measures the cost of the isometric view and of the element effects against the [pre-VFX baseline](m6.1b-moves.md).
- **Coverage:** the move workloads drive the player's real moves, so their effects play during the window. These effects run:
  - Dragon's Breath, Raging Current and Heaven's Breath.
  - Whirling Sphere and Seismic Leap.
  - Monument Drive.

  Not covered: combos, Ultimates, Flame Jet, Water Ski, Rampart and Vent.

## Results

Frame times are in ms; 8.33 ms is the 120 Hz frame and 16.7 ms is 60 Hz. The two count columns are the number of frames over each limit in the 20 s window. Tick times are in µs.

| Workload | VFX | frame p50 / p99 / max | > 8.33 | > 16.7 | tick p99 | ticks > 4 ms |
| --- | --- | --- | --- | --- | --- | --- |
| `horde500` (no move) | on | 8.33 / 8.66 / 13.55 | 50 | 0 | 1334 | 0 |
| | off | 8.33 / 8.36 / 8.56 | 43 | 0 | 1331 | 0 |
| `heavy500_fire` (Dragon's Breath) | on | **20.37 / 25.05 / 28.78** | 991 | 811 | 1048 | 0 |
| | off | 8.33 / 8.33 / 9.96 | 9 | 0 | 1062 | 0 |
| `heavy500_water` (Raging Current) | on | 8.33 / 8.33 / 11.30 | 8 | 0 | 1126 | 0 |
| | off | 8.33 / 8.33 / 12.31 | 6 | 0 | 1418 | 0 |
| `heavy500_air` (Heaven's Breath) | on | **16.67 / 22.30 / 28.01** | 1195 | 475 | 473 | 0 |
| | off | 8.33 / 8.33 / 13.10 | 5 | 0 | 1173 | 0 |
| `dodge500_air` (Whirling Sphere) | on | 8.33 / 8.33 / 8.33 | 0 | 0 | 1130 | 0 |
| | off | 8.33 / 8.33 / 13.13 | 5 | 0 | 1425 | 0 |
| `dodge500_earth` (Seismic Leap) | on | 8.33 / **33.53 / 58.39** | 549 | 71 | 1577 | 0 |
| | off | 8.33 / 8.33 / 14.69 | 3 | 0 | 2762 | 0 |
| `monument500` (Monument Drive) | on | 8.33 / **16.66** / 31.27 | 842 | 11 | 1330 | 0 |
| | off | 8.33 / 8.33 / 15.48 | 2 | 0 | 2179 | 0 |

## Reading

- **The isometric view costs nothing measurable.** With effects off, every workload holds 120 Hz at p99 and no frame goes over 16.7 ms. That matches the top-down [baseline](m6.1b-moves.md); `horde500`'s tick p99 is 1.33 ms both times.
- **The game simulation is not the problem.** No tick goes over 4 ms and no tick is dropped in either run. The cost is in presentation: the effects' GDScript and their drawing.
- **Four effects miss 120 Hz on the device:**
  - **Dragon's Breath** is the worst. It runs at about 49 fps at p50, with 811 frames over 16.7 ms. This is the shared CPU flame system: particles are simulated each tick and drawn into a density SubViewport, then composited.
  - **Heaven's Breath** is locked near 60 fps.
  - **Seismic Leap** keeps a good median but has spikes up to 58 ms. They likely come from each leap's rock burst.
  - **Monument Drive** has a p99 at 60 fps, with 842 frames over 8.33 ms.
- **These hold 120 Hz:** Raging Current, Whirling Sphere and the horde with no move.
- **Tick times are lower in some effects-on runs** (Heaven's Breath, Seismic Leap). This is likely CPU clocking under the heavier frame load, not a change in the simulation.
- **Not measured:**
  - Whether each miss comes from the CPU (GDScript) or the GPU (fill). No profiler capture was taken.
  - Combos, Ultimates and the other uncovered effects.
  - Thermal state, a full sweep and the `off` and `all` health-bar modes.
