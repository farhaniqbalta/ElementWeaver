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


## 2026-12-09: after the review fixes and the effect warm-up (contract v9)

- **Build:** `7b20656` (`m6.2-isometric` with the M6.2a warm-up) plus one line in `main.gd` that records the loading-screen time. Same iPad, over USB.
- **Runs:** [effects on](raw/iso-v9-vfx-on-20261208T134013Z-E510643B.txt) and [effects off](raw/iso-v9-vfx-off-20261208T134418Z-B7126668.txt) on a release build; [first casts](raw/iso-v9-firstcast-20261208T134851Z-31670212.txt) on a dev build (cheats on, for the dummies and the meter).

| Workload | VFX | frame p50 / p99 / max | > 8.33 | > 16.7 | tick p99 | ticks > 4 ms |
| --- | --- | --- | --- | --- | --- | --- |
| `horde500` | on | 8.33 / 9.09 / 50.68 | 125 | 1 | 1328 | 0 |
|  | off | 8.33 / 8.36 / 9.09 | 40 | 0 | 1334 | 0 |
| `heavy500_fire` | on | 20.38 / 25.04 / 25.69 | 992 | 786 | 1031 | 0 |
|  | off | 8.33 / 8.33 / 9.09 | 10 | 0 | 1073 | 0 |
| `heavy500_water` | on | 8.33 / 8.33 / 15.75 | 2 | 0 | 1135 | 0 |
|  | off | 8.33 / 12.96 / 22.75 | 105 | 4 | 1437 | 0 |
| `heavy500_air` | on | 16.67 / 21.50 / 25.09 | 1215 | 403 | 467 | 0 |
|  | off | 8.33 / 8.33 / 15.57 | 1 | 0 | 1188 | 0 |
| `dodge500_air` | on | 8.33 / 8.33 / 8.33 | 0 | 0 | 1057 | 0 |
|  | off | 8.33 / 8.33 / 15.92 | 17 | 0 | 1437 | 0 |
| `dodge500_earth` | on | 8.33 / 33.90 / 58.53 | 565 | 71 | 1480 | 0 |
|  | off | 8.33 / 8.33 / 9.64 | 10 | 0 | 2858 | 0 |
| `monument500` | on | 8.33 / 16.65 / 31.04 | 719 | 11 | 1321 | 0 |
|  | off | 8.33 / 8.33 / 10.45 | 9 | 0 | 2224 | 0 |

- **Effects on is essentially unchanged** from 2026-12-08: Dragon's Breath about 49 fps, Heaven's Breath about 60 fps, Seismic Leap spikes to 59 ms, Monument Drive p99 at 60 fps. Neither the review fixes nor the warm-up was meant to change this.
- **Single-run outliers, not explained:** `horde500` with effects on had one frame of 51 ms (14 ms before); `heavy500_water` with effects off had 4 frames over 16.7 ms (none before).

### First casts

Loading screen: 1.6 s on the first launch after installing the release build, 0.5 s on a later launch (the dev build's first-cast run).

Worst frame in ms after each press, first cast / repeat:

| | combo | heavy | control | manipulate | dodge | ultimate |
| --- | --- | --- | --- | --- | --- | --- |
| Fire | 25 / 20 | 24 / 22 | 25 / 24 | 27 / 27 | 28 / 28 | 42 / 33 |
| Water | 33 / 33 | 16 / 10 | 32 / 31 | 13 / 13 | 19 / 11 | 40 / 32 |
| Earth | 32 / 32 | 25 / 25 | 58 / 65 | 81 / 82 | 51 / 50 | 40 / 25 |
| Air | 33 / 25 | 48 / 48 | 57 / 57 | 18 / 18 | 49 / 48 | 25 / 50 |

- **No first-use stall showed:** the worst first cast was 81 ms (Earth manipulate), and it costs the same on the repeat. The Fire ultimate was 42 ms, then 33 ms.
- **Some moves hitch every time,** not only the first: Earth control and manipulate (58–82 ms), Air control (57 ms), Air and Earth dodge and Air heavy (about 50 ms).
- **Not a fresh install:** the app was installed over an earlier one, so its shader cache may already have held many shaders. A true first launch needs the app deleted first, which was not done.
