# Animation timing (generated)

> **Superseded by M6.4d (2026-12-11):** the rig and its clips are gone and the pack is back to its pre-M6.4a timing; `scripts/retune_timing.py` and `scripts/anim_timing.json` were removed. The hero's poses follow whatever the pack says (`godot/character/hero_pose.gd`). Kept as the M6.4a record. See [work/0040](../../work/0040-m6.4d-hero.md).

Source: `scripts/anim_timing.json`; apply with `python3 scripts/retune_timing.py` (`--check` verifies the pack). W/A/R = windup/active/recovery ticks at 60 Hz. Rule: windup = contact, active unchanged, recovery = total − contact − active.

| action | old W/A/R | new W/A/R | total |
|---|---|---|---|
| fire_strike_1 | 4/4/10 | 12/4/26 | 42 |
| fire_strike_2 | 4/5/10 | 17/5/38 | 60 |
| fire_strike_3 | 6/4/16 | 20/4/38 | 62 |
| fire_patch | 6/2/10 | 16/2/32 | 50 |
| fire_vent | 5/2/10 | 18/2/20 | 40 |
| ult_fire | 20/2/12 | 60/2/48 | 110 |
| fire_strike_heavy | 8/8/12 | 14/8/30 | 52 |
| dodge | 0/0/16 | 0/0/30 | 30 |
| water_strike_1 | 4/4/10 | 22/4/36 | 62 |
| water_strike_2 | 4/5/10 | 18/5/29 | 52 |
| water_strike_3 | 6/4/16 | 14/4/32 | 50 |
| water_surge | 6/2/10 | 34/2/26 | 62 |
| water_draw | 6/2/12 | 24/2/46 | 72 |
| ult_water | 24/2/12 | 50/2/62 | 114 |
| water_strike_heavy | 10/1/12 | 10/1/32 | 43 |
| water_dodge | 0/10/10 | 0/10/24 | 34 |
| earth_strike_1 | 7/6/12 | 20/6/26 | 52 |
| earth_strike_2 | 9/5/12 | 19/5/46 | 70 |
| earth_strike_3 | 9/5/18 | 22/5/43 | 70 |
| earth_shock | 10/2/14 | 28/2/56 | 86 |
| earth_fault | 12/2/16 | 22/2/48 | 72 |
| ult_earth | 22/2/14 | 36/2/60 | 98 |
| earth_strike_heavy | 12/1/14 | 32/1/39 | 72 |
| earth_dodge | 18/2/9 | 18/2/30 | 50 |
| air_strike_1 | 3/4/9 | 17/4/35 | 56 |
| air_strike_2 | 3/5/9 | 20/5/35 | 60 |
| air_strike_3 | 5/4/14 | 22/4/40 | 66 |
| air_crosswind | 5/2/10 | 34/2/24 | 60 |
| air_carry | 4/2/10 | 28/2/34 | 64 |
| ult_air | 18/2/12 | 52/2/46 | 100 |
| air_strike_heavy | 8/6/12 | 22/6/30 | 58 |
| air_dodge | 0/10/6 | 0/10/24 | 34 |
