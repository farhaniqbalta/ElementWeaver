# 0009 — M3b actions, combos & touch

## Done
| Area | What |
| --- | --- |
| Decisions | [ADR 0007](../decisions/0007-input-action-semantics.md): ticks everywhere; fire-on-press with hold upgrade; per-action movement policy; **hybrid aim** (tap = contextual auto-aim, manual = override with narrow assist), following "assist execution, not decisions". All feel values live in data or settings and are provisional until the iPad playtest. |
| Pack v2 (`action.rs`, `pack.rs`) | Data-defined slots (≤ 32, not hardcoded) and actions: phases, hitbox (circle/arc), movement (speed_mul plus lunge), cancel windows, combo_next/window, hold, invulnerability, cooldown, meter cost. Input, aim and meter rules. Full validation. Schema: [gameplay-pack-v2](../contracts/gameplay-pack-v2.md). |
| Runtime (`world.rs`) | Per-actor `ActionState` (current instance, 1-press buffer, held mask, cooldowns, combo, meter). Phased update: A) finish, hold upgrade, buffer; B) aim (auto/assist); C) start; D) hitbox targets; E) hits through `deal_damage`. The element binds at wind-up. Dodge invulnerability is applied in `deal_damage`. The meter gains from credited damage. Movement policy and lunge apply during the action, and facing stays on the aim. |
| Commands | `SlotPress{slot, aim}`, `SlotRelease`, `ClearInput`. Validated; actor-agnostic, so the ally/AI path is identical. |
| Contract v3 | Ints stride 11 (action, phase, tick, element, meter), floats stride 10 (aim), events `action_started`/`action_ended`. See [snapshot-v3](https://github.com/farhaniqbalta/ElementWeaver/blob/5144b30b3bf86cdfd1fd8f72a20d2a8df5c0c425/docs/contracts/snapshot-v3.md). |
| Bridge | Slot submit API, `submit_clear_input`; `set_paused` also clears input. UI queries: slot/action names, hitbox geometry, cooldowns, meter. |
| Godot | `action_pad.gd`: TouchScreenButtons (multitouch), a large Strike button plus a 4-button arc, cooldown dimming, ultimate meter ring. Keys J/K/L/Space/U. Hitbox debug overlay. Local input cleared on pause/focus loss. On-screen **touch counter** and **press→active latency** (also written to `user://latency.txt`). |

## Verified
- `scripts/check.sh` passes: 54 core unit, 16 action, 4 replay and 2 bridge tests, under both feature sets; production and dev smoke tests (contract v3, slot press → `action_started`, phase visible in snapshot, invalid slot ignored, pause clears input).
- **Exit tests** (`tests/actions.rs` unless noted):

| Exit criterion | Test |
| --- | --- |
| phase timing | `phases_follow_data_and_hit_only_once_on_active_ticks` |
| buffering | `buffered_press_fires_when_cancel_window_opens`, `buffer_expires_and_disallowed_cancels_never_fire` |
| cancels | `dodge_cancels_strike_inside_window` |
| combos | `combo_continues_in_window_and_restarts_outside` |
| hold upgrade | `holding_upgrades_to_heavy_and_release_prevents_it` |
| dodge invulnerability | `dodge_invulnerability_window` |
| cooldowns | `cooldown_blocks_until_ready` |
| resource rule | `ultimate_requires_full_meter_gained_from_credited_damage` |
| element bound at wind-up survives swap | `element_binds_at_windup_and_survives_swap` (`world.rs`; needs private access for the stub swap) |
| replay determinism with action commands | `recorded_log_replays_tick_for_tick` (random presses, releases, aims and clears; >20 actions started) |
| new action through data only | `new_action_through_data_only` |
| clear transient input (PR #1 carry-forward) | `clear_input_drops_buffer_and_hold`, plus the smoke test pause path |
| aim | `auto_aim_prefers_enemy_in_facing_cone`, `auto_aim_falls_back_to_nearest_then_facing`, `manual_aim_is_assisted_only_inside_assist_cone` |
| actor-agnostic | `ally_uses_same_commands_as_player` |

- **Mac:**
  - screenshot shows the auto-aimed strike hitting a dummy, the meter filling, and the pad laid out without overlap;
  - synthetic multitouch test: 5 buttons plus a joystick finger pressed together register all 5 slots and 6 touches; a touch just outside a button presses nothing.

## iPad check: DONE (see work/0011 and playtests/M3b-2026-11-29)
The device was unreachable (locked) when tried. Still to do:
1. Production build plus the benchmark (regression).
2. A `--dev` build with the **owner's playtest**: hold all 5 buttons plus the joystick (expect `touches 6`), and tap Strike about 20 times near a dummy so `user://latency.txt` gets samples. This is the ADR 0004 revisit trigger.

## Notes
- No drag-to-aim gesture yet; it's a marked shortcut in `action_pad.gd`. The core already supports manual aim with assist.
- Control and Manipulate are placeholder actions until fields exist (M5).
