# M6.5 · Earth VFX integration trial — design

Date: 2026-12-02. Status: **approved 2026-12-02** (shader note added while planning). Size: small (one new presentation layer, two effects).

## Intent

Owner: "I want to check if my visual experimentation is can be and easily integrated." Put the approved Earth spikes into the real game and report how easy that was.

## Goals

- Earth Strike beats 1–3 play [Earth 05](../../../../ElementWeaver-Visual-Experiment/docs/spikes/earth-05-seismic-combo.md) effects; the Earth ultimate plays [Earth 06](../../../../ElementWeaver-Visual-Experiment/docs/spikes/earth-06-cataclysm.md) Cataclysm.
- Effects follow the live game: aim, position, hitstop, cancels, eruption points.
- A switch, **off by default**. Off means today's game.
- A written report per spike: reused unchanged, path-only edits, rewritten (with reason), look compared with the lab video, speed cost, and advice for future spikes.

## Not in scope

- Gameplay, balance, pack data, core, snapshot contract.
- Held heavy, Shock, Fault, other elements, sound.
- Adopting a production visual style (still M11).
- Other M6.5 work: arena, enemy rebalancing, R11.1, discovery study.

## Approaches (owner picked A)

| | Approach | Trade-off |
| --- | --- | --- |
| **A** | Transparent 3D layer over the 2D game | Tests the actual spike assets. Effects always draw over character discs; extra render cost. |
| B | Record effects as 2D frames | Cheap playback; re-record per change, fixed size and angle, layering work. |
| C | Rebuild in 2D | Correct layering; loses the look and tests nothing about carrying spikes over. |

## Design

**Layer.** A `SubViewport` with its own 3D world and transparent background, drawn just above the character and field discs. Telegraphs, lunge lanes, health bars, orbs, hit outlines, HUD and buttons stay on top, so threats remain readable. An orthographic camera follows the 2D canvas transform every frame (including limits and shake). 64 game pixels = 1 unit. Camera pitch 54°; the picture is corrected so the 3D ground lines up with 2D hit areas. No lights: every copied material is unshaded. The lab floor hid buried rock, so the two rock shaders get a small edit that cuts off geometry below ground (found while planning).

**Switch.** Developer-build toolbar button `Earth VFX: Off / On`, plus a launch argument for captures and benchmarks. Not saved. Off creates no 3D nodes. Production builds don't show it. Restart, a new encounter and each benchmark window clear live effects.

**Strikes.** The spike's single timeline is split. Each `earth_strike_1/2/3` start creates only its own part:

| Beat | Parts | Spike ticks | Spike tick = |
| --- | --- | --- | --- |
| 1 | 3 flying rocks and the end burst | 7–13 | `action_tick` |
| 2 | 5 slabs and the eruption bursts | 21–41 | `action_tick + 13` |
| 3 | ring, rim stones and bursts | 34–66 | `action_tick + 25` |

While the action runs, the beat reads the actor's action tick, which the core holds during the attacker's hitstop. After the action ends, the beat continues on its own 60-per-second clock from the last tick it saw. It follows the actor until the active phase ends, then stays put. An action that ends before its active phase removes the beat; a later end or cancel lets the aftermath finish.

**Cataclysm.** Each `crater` field that appears spawns one stone-spikes cluster and fault seam at that field's position and angle. Column height still grows along the path, taken from the crater's distance along the aim from where the cast started (120–780 px). A counter would break when casts overlap or an eruption is skipped at the arena edge. The spike's ten hard-coded points and timer are dropped; the game decides where and when.

**Placeholders.** Debug hit shapes and field discs stay underneath, so mismatches are visible.

**Assets.** Copy only what the two spikes need into `godot/vfx/earth/`, with the CC0 license and a provenance file (source path and SHA-256 per file, because the spikes are uncommitted in the lab repo). The lab repo is not modified. The lab's caster and target stand-ins are left out, so the caster's martial poses do not carry over: characters stay discs.

## Order of work and stop points

1. Prove the layer: ground alignment (automated check, a few pixels) and the spike shaders under the game's Mobile renderer (screenshot). **If either fails, stop and report.**
2. Strikes, then Cataclysm.
3. Mac capture beside the lab videos, then iPad benchmark: `horde500_ea` (strikes) and `ult500_ea` (ultimates), effects off and on, each result header marked `earth_vfx=on|off`. The cost is a finding, with no pass mark.
4. Report and a short decision record: owner exception to "placeholder presentation" for this trial.

## Checks

- Headless Godot tests: ground alignment; each beat builds only its own parts, holds during hitstop, is removed or finishes correctly; a crater creates one cluster; a world reset clears effects; switch off creates nothing.
- `scripts/check.sh` passes. No Rust changes, so state hashes cannot change.

## Known differences from the lab

- Camera angle: Earth 05 was previewed turned 26° and pitched 50°; the game view cannot turn, so the rock is seen from a new angle.
- Renderer: Compatibility in the lab, Mobile in the game.
- Tall rock can hide enemy discs; their warnings stay on top.
- Particles keep moving during hitstop; only the scripted motion holds.

## Left to the builder

Node layout, how the picture correction is done, render resolution of the layer, file names.
