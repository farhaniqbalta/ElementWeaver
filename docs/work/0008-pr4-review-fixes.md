# 0008 — PR #4 (M3a) review fixes

## Required fixes
| # | Review item | Resolution | Regression test(s) |
| --- | --- | --- | --- |
| 1 | Reject damage commands from dead or stale actors; committed hits keep captured team and attribution | `CommandKind::Damage` requires a live actor and captures its team into the `Hit`. `deal_damage` never looks up the owner. | `damage_command_from_dead_or_absent_actor_is_rejected`, `committed_hit_keeps_captured_team_after_owner_dies` (the owner's slot is reused by an enemy) |
| 2 | Finite, bounded stats; validated modifier transactions | Per-stat `[min, max]`, enforced at pack load (base) and at resolve (clamp). Each resolve step saturates at ±1e30, so inf and NaN are impossible even after removals. `Stats::add` returns `Result`; non-finite values, Add with \|v\| > 1e6, or Mul outside 0–100 are rejected with no state change. | `invalid_modifiers_rejected_without_state_change`, `extreme_stacks_stay_finite_and_bounded`, `removal_cannot_unmask_overflow`, `invalid_modifier_command_leaves_state_unchanged`, plus the pack radius 9999 rejection |
| 3 | Every radius mutation maintains the broad-phase bound | Add and Remove both go through `after_stats_change`, which raises `max_radius`. | `modifier_removal_restoring_radius_keeps_broad_phase_bound` (shrink ×0.1, then +100, then remove the shrink: radius 114 > old bound) |
| 4 | Compile-time debug restriction, keeping instrumented optimised builds | The bridge's `debug_*` functions are in a `#[cfg(feature = "debug-commands")]` secondary impl block, and the runtime `debug_commands` flag is gone. `build-bridge.sh` / `build-ios.sh` take `--dev` (still a release-optimised build). `check.sh` lints and tests both feature sets and runs the smoke test in production mode (methods must not exist) and in dev mode. | Smoke `--mode=production`, verified to fail against a dev build |
| 5 | Zero-damage and overkill semantics | Zero or negative damage is a no-op with no event. `Damaged.amount` is the health actually removed (overkill capped), and health is never below 0. Documented in [snapshot-v2](https://github.com/farhaniqbalta/ElementWeaver/blob/b534436be59da30ef42e49f1b2dc6c3fe332275b/docs/contracts/snapshot-v2.md) and ADR 0006. | `zero_damage_is_a_noop_without_event`, `overkill_reports_health_actually_removed` |

Each regression test in items 1, 3 and 5 was **mutation-checked**: with its fix reverted, the test fails.

## Additional improvements
- **Pack immutability:** `Pack` fields are private, with getters; only `from_json` constructs one.
- **Hash delimiters:** length prefixes for pending commands, entities, modifiers and loadout elements. *There's no regression test:* in the current hash layout no two same-type variable-length collections are adjacent, so I couldn't construct a collision. A candidate test passed even without the delimiter and was dropped. The prefixes are defensive for future fields.
- **Debug return values:** documented as submission acceptance, not execution (code docs plus the contract).
- **Health-bar overlay overhead:** added to M4 as a profiling item.

## Verified
- `scripts/check.sh` passes: 48 core unit tests, 4 replay tests and 2 bridge tests, each under both feature sets; clippy with `-D warnings` on both; Godot smoke tests in production and dev modes.
- **iPad benchmark repeated** with the production build (debug commands compiled out):

| Bouncers | sim µs/tick avg / p99 | buffer µs/frame avg | frame ms p50 / p99 |
| --- | --- | --- | --- |
| 300 | 59 / 97 | 50 | 8.33 / 9.09 |
| 1 000 | 242 / 347 | 109 | 8.33 / 8.36 |
| 3 000 | 754 / 985 | 227 | 8.33 / 8.33 |
| 10 000 | 3 163 / 3 445 | 391 | 8.33 / 8.33 |

There's no regression compared with M3a before review (57 µs at 300) or M2 (59 µs).

<details><summary>Raw</summary>

```
bench run_id=20261129T105331Z-991E0F3C
BENCH-HEADER run_id=20261129T105331Z-991E0F3C model=iPad13,4 os=iOS godot=4.7.2-stable (official) build=release contract=v2 renderer=mobile screen_hz=120 warmup=1.0s window=5.0s
BENCH bouncers=300 frames=599 ticks=301 frame_ms p50=8.33 p99=9.09 max=10.11 | sim_us/tick avg=59 p99=97 | buffer_us/frame avg=50 p99=72
BENCH bouncers=1000 frames=601 ticks=301 frame_ms p50=8.33 p99=8.36 max=8.45 | sim_us/tick avg=242 p99=347 | buffer_us/frame avg=109 p99=149
BENCH bouncers=3000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=754 p99=985 | buffer_us/frame avg=227 p99=350
BENCH bouncers=10000 frames=600 ticks=300 frame_ms p50=8.33 p99=8.33 max=8.33 | sim_us/tick avg=3163 p99=3445 | buffer_us/frame avg=391 p99=461
BENCH done run_id=20261129T105331Z-991E0F3C
```
</details>
