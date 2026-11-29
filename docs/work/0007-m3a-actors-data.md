# 0007 — M3a actors & data foundation

## Done
| Area | What |
| --- | --- |
| Pack loader (`pack.rs`) | serde/JSON, `schema_version` 1, `deny_unknown_fields`, error-collecting validation with paths, fingerprint. Schema: [gameplay-pack-v1](https://github.com/farhaniqbalta/ElementWeaver/blob/b534436be59da30ef42e49f1b2dc6c3fe332275b/docs/contracts/gameplay-pack-v1.md). Shipped pack: `packs/gameplay/elemental/pack.json`. |
| Stats (`stats.rs`) | `StatId` {max_health, max_speed, accel, radius}; `Modifier{stat, op Add/Mul, value, source}`. Deterministic resolver (adds before muls, insertion order, floor clamp, non-finite rejected). |
| Loadout (`loadout.rs`) | Stub: opaque `ElementId`s, capacity from the archetype, active index. |
| Entities | `Kind` enum removed. Entities now carry archetype, team, `Motion` (steered, ballistic, static), integer health, `Stats` and an optional loadout. `EntityId::NONE`. |
| Commands | `Command{tick, actor, kind}`. Kinds: Move, Spawn, Damage, AddModifier, RemoveModifiers, GrantElement. All validated in `World::apply`; hashed via `CommandKind::hash_into`. |
| World | No player singleton. `spawn_actor`/`spawn_random(archetype)`. `deal_damage(Hit)` applies the team filter and attribution, then `Died` and despawn. Static actors are immovable in collisions. The state hash adds the pack fingerprint, archetype, team, motion, health, resolved stats, modifiers and loadout. |
| Contract v2 | See [snapshot-v2](https://github.com/farhaniqbalta/ElementWeaver/blob/b534436be59da30ef42e49f1b2dc6c3fe332275b/docs/contracts/snapshot-v2.md): int stride 6 and event stride 8, with damaged and died events. |
| `testing.rs` | Test pack and helpers, independent of shipped balance. |
| Bridge | Embedded pack. The bridge spawns the player explicitly. `debug_*` commands, gated by `debug_commands`. `archetype_name`/`team_name`, `player_alive`. |
| Godot | Dummy and Pulse debug buttons (disabled unless debug commands are on); health bars for damaged entities; event stride 8. |
| Decisions | [ADR 0006](../decisions/0006-actors-teams-attribution.md) |

## Verified
- `scripts/check.sh` passes: 39 core unit tests, 4 replay tests, 2 bridge tests, and the Godot smoke test (now also covering debug-off-by-default, debug spawn, pulse kill and team filter).
- **Exit tests** (in `world.rs` / `pack.rs` / `stats.rs` / `loadout.rs`):

| Exit criterion | Test |
| --- | --- |
| two independent command-driven actors | `two_actors_driven_independently_by_commands` |
| team damage filter | `team_filter_blocks_friendly_damage_only`; `friendly_fire_flag_from_pack_data` |
| attribution recorded on hits | `attribution_recorded_and_death_despawns_after_event` |
| death emits an event and despawns | `attribution_recorded_and_death_despawns_after_event` |
| modifier stack order | `adds_before_muls_regardless_of_insertion_order` |
| validation rejects bad refs, bad values and unknown ids | `rejects_bad_refs_values_and_unknown_ids`; `rejects_unknown_fields_motion_and_version` |
| new archetype through data only | `new_archetype_through_data_only` |
| replay hash covers new state | `hash_covers_health_modifiers_and_loadout`, plus replay tests that include damage-death churn |

- Mac: sandbox screenshot shows the dummy's health bar after a pulse, with the player unharmed.
- **iPad check:** release build (debug commands off) installs and runs, contract v2, 120 Hz held. Bench run 20261129T104018Z-8D6879E4: 300 entities 57 µs/tick (p99 112), 10k 3.2 ms/tick. No regression vs M2 (59 µs).

## Notes
- The pack is embedded in the bridge (a marked shortcut). It moves to a runtime load when content tuning needs it.
- `query_radius` still allocates per call. Fix scheduled in M4.

**Review:** PR #4 review fixes are in [work/0008](0008-pr4-review-fixes.md).
