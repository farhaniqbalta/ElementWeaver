# 0020 — M6.5 Earth VFX integration trial

[Design](../superpowers/specs/2026-12-02-earth-vfx-trial-design.md) · [plan](../superpowers/plans/2026-12-02-earth-vfx-trial.md) · [decision](../decisions/0013-m6.5-earth-vfx-trial.md) · [recording](0020-evidence/earth-in-game.mp4) · [provenance](../../godot/vfx/earth/PROVENANCE.md)

Question (owner): can the visual experiments be integrated, and easily? Scope cut mid-run (owner: "no need complete test for this, just simple experiment").

## Result

**Yes, it integrates, with moderate work.** Earth 05 strikes and Earth 06 Cataclysm play in the real game on a 3D layer, following live aim, cancels, hitstop and eruption points. No Rust, pack or snapshot change.

## Fire (added later the same day)

Owner picked Fire 08 (revision 2, finisher wall kept at full size; to adjust later). Fire Strikes 1-3, the finisher's wave and the heat patch (also the Control slot's) now play on the same layer. [Recording](0020-evidence/fire-in-game.mp4) · [provenance](../../godot/vfx/fire/PROVENANCE.md).

- **Different shape of integration:** Fire 08 redraws everything each tick from its own fixture sim. The game feeds an object shaped like that sim (`live_fire.gd`, about 110 lines) from events and snapshots; the flame code (`fire_cast.gd`, about 450 lines kept) is the spike's own, with the caster, targets, lights and its lab camera removed.
- **Dropped:** the floor glow (the lab lit its floor with lights; the layer has no lit floor, and a first approximation showed a visible rim), the caster's hands (flames start 14 px ahead of the actor), the dodge burst, heavy attack (no spike).
- **Cost to watch:** the spike rebuilds its flame meshes every tick ("shortcut" in its own comment); unmeasured on the iPad.
- Toolbar switch renamed `VFX: Off / On` (Earth and Fire together).

## What carried over

| Spike file | Outcome |
| --- | --- |
| `fx.gd`, `common.gdshaderinc`, licence | Unchanged |
| `puff`, `earth_cracks`, `flash` shaders; `boulder_parts.tscn`, `stone_spikes.tscn` | Only `res://` paths |
| `earth_rock`, `earth_spike` shaders | 5 lines added to each: cut off geometry below ground |
| Earth 05 `sequence.gd` → `seismic_beat.gd` | Rewritten (61 lines removed, 26 added): split into three beats, clocked by the game. Motion, cues and meshes kept |
| Earth 06 `cataclysm.gd` → `cataclysm_strike.gd` | Rewritten (23 removed, 15 added): one eruption, placed by the game |
| New game code | `earth_layer.gd` (224 lines), `composite.gdshader` (16), 36 changed lines in `main.gd` |

## Problems found

1. **The game renderer kept only 2 transparency levels** on a transparent 3D viewport, so dust faded in steps. A high-precision viewport fixed it (about 180–240 levels) but needed a colour-conversion shader. Its iPad cost is unmeasured.
2. **The lab floor hid buried rock.** The game layer has no floor.
3. **Spike scripts owned their clock and positions.** Both choreography scripts needed rewriting.
4. A cast's own field disappears on the tick of its last eruption, so cast origins are remembered from the spawn event.

## What did not carry over

- Caster poses (characters stay discs). The spikes have no sound.
- Viewing angle: Earth 05 and 06 were previewed turned 26° and 42°; the game looks straight on.
- Effects draw over character discs; warnings, health bars and hit outlines stay on top.
- Scripted rock motion steps at the 60 Hz game rate; particles keep moving during hitstop.
- Held heavy, Shock and Fault have no spike.

## For easier integration next time

- Keep each spike's assets in its own folder with relative paths.
- Make choreography driven from outside (`advance_to(tick)`), one scene per attack beat, no hard-coded eruption points.
- Do not rely on a floor to hide geometry.
- Preview in the Mobile renderer over a transparent viewport, with no camera yaw.

## Checks

- `scripts/check.sh` at `ad17c67`: exit 0 (568 Rust tests, all Godot suites, including the new `earth_vfx_test.gd`). It also reports a 3-object leak from `main_input_test`, present on `main` before this branch.
- Developer build installed on the iPad (`ad17c67`).
- **Unrun:** iPad and Mac performance benchmarks, first-play stutter measurement, independent branch review, look and feel on the device (owner).
