# M5 Element Ultimates Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the shared Ultimate with four element Ultimates (advancing fire front, 12 s rainstorm, sequential eruptions, cyclone) that react with existing magic and do not refill their own meter.

**Architecture:** Each element variant of `ultimate` spawns one "source" field through ordinary action outputs. A few definition-driven field primitives (emitter, per-definition pierce limit, output turn, swirl, projectile turning, no-meter, source rules) do the rest. Pack data describes all content; the core stays element-agnostic.

**Tech Stack:** Rust `game-core` (deterministic 60 Hz), gdext `godot-bridge`, GDScript presentation, Godot 4.7.2.

**Spec:** `docs/superpowers/specs/2026-12-01-m5-ultimates-design.md` (approved 2026-12-01 with the five builder calls). Read both.

## Global Constraints
- Branch `m5-ultimates`. No M6 work. No merge; the owner merges.
- Every new pack field defaults to today's behaviour. Test pack keeps `reserved_phenomena` 0; shipped pack uses **8**.
- No new runtime state beyond what is already hashed; no RNG in new primitives.
- Base action `ultimate` stays unchanged; M4 workload definitions and defeats unchanged.
- Snapshot contract stays **v7**. Pack stays schema v4 (additions documented).
- No production grant path (ADR 0006 item 5): benchmark meter top-up is crate-private in `workload`.
- All numbers are provisional. No gameplay, production or M7 claim.
- Edit with asserted replacements (never an unchecked text replace). Stage explicit paths (`research/` is the owner's untracked folder).
- `scripts/check.sh` must pass before each commit that touches code or packs.
- Commit trailer: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.

## Review Focus
1. The caster dies or swaps element mid-Ultimate: the effect persists with its element, team and credit; no crash. (Task 7)
2. A cast aimed at the arena edge: emitter positions outside the arena are skipped, nothing piles up on the wall. (Task 5)
3. Recasting while your own source is alive: the old one ends, its children persist, meter is spent once. (Task 4)
4. Casting with the field store full of ordinary fields: the source still spawns. (Task 4)
5. Pressing Ultimate during another action's recovery, or clearing input during wind-up: meter is spent exactly once, only when the cast starts. (Task 7)

## File map
| File | Responsibility |
| --- | --- |
| `crates/game-core/src/phenomena.rs` | `Emit`, `EmitBurst`, new definition fields, per-definition validation |
| `crates/game-core/src/action.rs` | `Output.turn`, variant meter-cost validation |
| `crates/game-core/src/pack.rs` | Rule `reserved_phenomena`; cross-definition source/emit validation |
| `crates/game-core/src/field.rs` | Effective cap, source replacement, emitter, swirl, turning, per-definition pierce limit |
| `crates/game-core/src/{world,reaction,manipulate}.rs` | `Hit.meter`, `radial_effect(.., meter)`, capacity preflight, source guard |
| `crates/game-core/src/workload.rs`, `examples/{horde_bench,magic_stress}.rs` | Spec v7 workloads and stress case |
| `crates/game-core/tests/ultimates.rs` (new) | All Ultimate tests |
| `packs/gameplay/elemental/pack.json` | Content |
| `crates/godot-bridge/src/lib.rs`, `godot/{main,feedback}.gd`, `godot/field.gdshader`, `godot/tests/*.gd` | Variant preview, placeholder presentation |

---

### Task 1: Record the approved direction (U0)

**Files:** Modify `docs/design-decisions.md`, `docs/game-design.md`, `docs/requirements.md`, `docs/milestones/M5-elements-reactions.md`, `docs/milestones/M5-implementation-plan.md`, `docs/decisions/0006-actors-teams-attribution.md`, `docs/decisions/0011-phenomena-reactions-manipulate.md`, `docs/research/followups/R11.1-magical-spectacle.md`, `docs/playtests/M5-exit-identity-protocol.md`, `docs/WORKLOG.md`.

**Interfaces:** Produces decision ID `R51-C02` (anchor `r51-c02`) used by later docs.

- [ ] **Step 1:** Add `R51-C02` to the decision register after the R51-C01 block. Separate **approved** (brief §16 list, meter policy A, approach 1, five builder calls) from **provisional** (brief §16 list) and **not built yet**.
- [ ] **Step 2:** One short linked paragraph each in game design, requirements (action slots), the M5 spec (note M5 stays open for this refinement) and the M5 plan (point to this plan).
- [ ] **Step 3:** Amendments, dated, status "approved, implementation pending": ADR 0006 item 3 (`credited` still gets kill credit; meter is suppressed for hits dealt by `meter: false` phenomena); ADR 0011 items 27–31 (emitter, pierce limit and turn, swirl and turning, source rules with effective cap in the capacity preflight, meter flag), copied from spec §5.
- [ ] **Step 4:** R11.1 gets spec §8 requirements; the identity protocol gets the brief's U4 owner questions and the five sequences of spec §9.
- [ ] **Step 5:** Worklog line; commit `docs: record R51-C02 element Ultimates direction`.

### Task 2: A variant cannot change the meter cost

**Files:** Modify `crates/game-core/src/action.rs` (after variants are resolved in `build_actions`); Test `crates/game-core/tests/ultimates.rs` (create).

**Interfaces:** Produces test helper `pack_with(edit) -> Result<Arc<Pack>, game_core::PackError>` used by every later test.

- [ ] **Step 1: Write the failing test**

```rust
use game_core::testing::TEST_PACK_JSON;
use game_core::Pack;
use serde_json::{json, Value};
use std::sync::Arc;

fn pack_with(edit: impl FnOnce(&mut Value)) -> Result<Arc<Pack>, game_core::PackError> {
    let mut v: Value = serde_json::from_str(TEST_PACK_JSON).unwrap();
    edit(&mut v);
    Pack::from_json(&v.to_string()).map(Arc::new)
}
fn push(v: &mut Value, key: &str, item: Value) {
    v[key].as_array_mut().unwrap().push(item);
}
fn action<'a>(v: &'a mut Value, id: &str) -> &'a mut Value {
    v["actions"].as_array_mut().unwrap().iter_mut().find(|a| a["id"] == id).unwrap()
}

#[test]
fn variant_with_a_different_meter_cost_is_rejected() {
    let err = pack_with(|v| {
        push(v, "actions", json!({ "id": "free_ult", "windup": 2, "active": 2, "recovery": 2 }));
        action(v, "ultimate")["variants"] = json!({ "fire": "free_ult" });
    })
    .unwrap_err();
    assert!(format!("{err:?}").contains("meter_cost must match"), "{err:?}");
}
```

- [ ] **Step 2:** `cargo test -p game-core --test ultimates` → FAIL (`unwrap_err` on `Ok`).
- [ ] **Step 3:** In `build_actions`, after all actions are built, for every `(element, variant)` require `actions[variant].meter_cost == base.meter_cost`; error `"{at}: variant {name:?}: meter_cost must match the base action"`.
- [ ] **Step 4:** Test passes; shipped and test packs still load (`cargo test -p game-core`).
- [ ] **Step 5:** Commit `core: element variants must keep the base meter cost`.

### Task 3: Damage that gives no meter

**Files:** Modify `world.rs` (`Hit`, `deal_damage`, hitbox and other `Hit` sites), `phenomena.rs`, `field.rs`, `manipulate.rs`, `reaction.rs`, tests that build `Hit` literals (`snapshot.rs`, `tests/actions.rs`, `world.rs` tests).

**Interfaces:** Produces `Hit { .., pub meter: bool }`; `PhenomenonDef.meter: bool` (pack `meter`, default `true`); `World::radial_effect(pos, radius, damage, impulse, status, origin, meter: bool)`.

- [ ] **Step 1: Failing tests** in `ultimates.rs`. Add phenomena `quiet_patch` (= heat_patch shape/tick/on_vent with `"meter": false`) via `pack_with`; world helpers `world(pack)`, `owner(&mut w)`, `put`, `meter(&w, p) -> f32` (copy the shape of `tests/hardening.rs`).
  - `no_meter_phenomenon_damage_gives_no_meter`: quiet_patch on a `dummy`, 60 steps → dummy lost health, `meter == 0.0`.
  - `vent_burst_on_a_no_meter_patch_still_charges`: fire caster Vents the quiet_patch next to a dummy → `meter > 0.0`.
  - `rupture_across_a_no_meter_patch_still_charges`: earth caster Faults through quiet_patch hitting a dummy → `meter >= 6.0`.
  - `no_meter_phenomenon_may_not_apply_a_damaging_status`: `"meter": false` with `tick.status: "burning"` → error contains `may not apply a damaging status`.
- [ ] **Step 2:** Run → FAIL to compile / load (`meter` unknown field).
- [ ] **Step 3:** Add the fields. `deal_damage` adds meter only when `hit.meter`. Field tick and projectile hits pass `def.meter`; status damage, action hitboxes, rupture, reaction and manipulate bursts pass `true`.
- [ ] **Step 4:** All tests pass.
- [ ] **Step 5:** Commit `core: phenomena can deal damage without charging the meter`.

### Task 4: Source fields and reserved capacity

**Files:** Modify `phenomena.rs`, `pack.rs`, `field.rs` (`spawn_field_oriented`), `reaction.rs` (`best_rule` guard, preflight), `examples/magic_stress.rs`, `tests/magic.rs` (`finisher_still_lands_its_close_hit…` fills to the effective cap).

**Interfaces:** Produces `PhenomenonDef.source: bool`; `Rules.reserved_phenomena: u32` (default 0); `World::field_cap(source: bool) -> usize` (`max_phenomena`, minus `reserved_phenomena` for non-sources).

- [ ] **Step 1: Failing tests.** Test phenomenon `well_source`: `{"shape":{"circle":{"radius":60}},"lifetime":300,"source":true}`.
  - `only_sources_may_use_reserved_slots`: max 4, reserved 2 → two `crosswind` spawn, third returns `None`; two different owners' `well_source` both spawn.
  - `recasting_replaces_your_own_source_only`: same owner twice → 1 live (the new id); another owner's stays.
  - `a_source_spawns_when_ordinary_fields_fill_the_store` (Review Focus 4).
  - `reaction_preflight_uses_the_effective_cap`: max 5, reserved 2, pool + heat + 1 filler → no Steam, `reaction_capacity_blocked() > 0`.
  - `rules_cannot_end_a_source`: rule pinned `{"def":"well_source"}` with `consume` on it → source survives overlap.
  - `source_validation`: errors for source with `tags`, with `on_carry`, with `permanent`; for `reserved_phenomena >= max_phenomena`; for a source named as `spawn_field`, `transform.into`, `on_vent.residue`, `on_draw.spawn` or `rupture.spawn` (message contains `source`).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** In `spawn_field_oriented`: if source and `origin.owner != NONE`, `end_field` any live field with the same `def` and `owner` (`consumed=false`) before the cap check; refuse when `len >= field_cap(source)`. Preflight free = `field_cap(false) + freed − len` (saturating). Guard in `best_rule`: treat `source` like `permanent`. Cross-definition checks go in one function `validate_sources(..)` in `pack.rs`, run after phenomena, rules and actions are built.
  `magic_stress`: fill loops use the effective cap (`dense_overlap` target = effective cap − 4).
- [ ] **Step 4:** All tests pass; `cargo run --release -p game-core --example magic_stress -- all 2` finishes.
- [ ] **Step 5:** Commit `core: Ultimate source fields, reserved slots, one per owner`.

### Task 5: Repeating emitter

**Files:** Modify `phenomena.rs`, `pack.rs` (`validate_sources`), `field.rs` (`update_fields`).

**Interfaces:** Produces

```rust
pub struct EmitBurst { pub radius: f32, pub damage: i32, pub impulse: f32 }
pub struct Emit {
    pub every: u32, pub start: u32, pub count: u32,
    pub at: Vec<Vec2>,              // field frame, x along the field's angle
    pub spawn: Option<PhenomenonId>,
    pub turn: f32,                  // radians; pack key `turn_deg`
    pub burst: Option<EmitBurst>,
}
// PhenomenonDef.emit: Vec<Emit>  (<= 4)
```

- [ ] **Step 1: Failing tests.** Test phenomenon `dripper`: source, lifetime 100, `emit: [{every: 20, count: 2, at: [[40,0],[0,40],[-40,0]], spawn: "quiet_patch"}]`.
  - `emitter_schedule_and_positions`: spawn with angle `FRAC_PI_2` at (500,500). After steps 1, 21, 41 the new children are at rotated entries (0,1), (2,0), (1,2) — e.g. entry `[40,0]` → (500,540) within 0.01. Total after 100 steps: 10 children (emissions at ages 1,21,41,61,81).
  - `final_tick_can_emit`: `start 100` → exactly one emission.
  - `burst_hits_non_team_with_mass_and_no_meter`: source `meter:false`, burst `{radius 80, damage 7, impulse 300}`: dummy of the other team loses 7, bulwark's speed after the burst tick is in 80…105 (300/3, less one tick of steering), owner's ally untouched, meter 0.
  - `emissions_outside_the_arena_are_skipped` (Review Focus 2): dripper at (990,500) angle 0 → no child at x > 1000 or clamped onto x = 1000.
  - `full_store_skips_children_and_counts_them`.
  - `emit_validation`: rejects neither spawn nor burst; empty or > 32 `at`; `every 0`; child with its own `emit` or `source`; `ceil(child.lifetime/every)*count > 64` (message contains `emit:`).
  - `emitter_replays_identically` (two runs, same `state_hash`).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** In `update_fields`, right after `f.age += 1`, for each rule with `age >= start && (age - start) % every == 0`: `k = (age-start)/every`; positions `at[(k*count + i) % len]`, rotated by `f.angle`; skip outside `[0,w]×[0,h]`. Collect, then apply after expiry removal: `spawn_field_oriented(child, pos, f.angle + turn, origin)` then `radial_effect(pos, .., origin, def.meter)`; origin = the field's owner/team/credited/lineage.
- [ ] **Step 4:** Tests pass.
- [ ] **Step 5:** Commit `core: repeating field emitter`.

### Task 6: Wide travelling front

**Files:** Modify `action.rs` (`Output`, `RawOutput`), `world.rs` (output spawning), `phenomena.rs` (`Projectile.max_hits`), `field.rs`.

**Interfaces:** Produces `Output.turn: f32` (radians, pack `turn_deg`, default 0); `Projectile.max_hits: u32` (default `MAX_PIERCE_HITS` = 16, valid 1–1024).

- [ ] **Step 1: Failing tests.**
  - `output_turn_orients_the_field_but_not_its_velocity`: action output `{spawn: line phenomenon, speed 100, turn_deg: 90}` cast along +x → angle ≈ π/2, velocity (100, 0).
  - `max_hits_limits_a_piercing_wave`: pierce wave `max_hits 20`, 25 dummies in its path → exactly 20 damaged, wave ended.
  - `max_hits_out_of_range_is_rejected` (0 and 2000).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement; replace the constant in the projectile loop with `pr.max_hits`. **Step 4:** Pass (existing 16-hit test unchanged).
- [ ] **Step 5:** Commit `core: oriented outputs and per-definition pierce limit`.

### Task 7: Infernal Tide and Torrential Dominion (U1)

**Files:** Modify `packs/gameplay/elemental/pack.json`; Test `ultimates.rs` (shipped-pack section).

**Interfaces:** Consumes Tasks 2–6. Produces actions `ult_fire`, `ult_water`; test helpers `shipped(elements, targets) -> (World, EntityId, Vec<EntityId>)` (graybox, player at start, `set_loadout`) and `charge(&mut w, p)` (deals 100 damage to temporary dummies with `Hit{meter: true}`, then despawns them).

- [ ] **Step 1: Failing tests** (shipped pack):
  - `infernal_tide_advances_and_hits_a_long_line_once`: dummies at +150, +500, +900 along aim and one at 400 px to the side → three lose ≥ 60 on the front's arrival in that order, side one untouched; front hit each once (check `Damaged` events with amount 60).
  - `infernal_tide_leaves_24_ember_patches`.
  - `infernal_tide_turns_every_wake_in_its_path_into_steam`: wakes at x = 160, 300, 440, 580, 720, 860 and y ∈ {−200, −90, 0, 90, 200} relative to the start, placed for the caster; after 240 steps the number of steam reactions equals the number of wakes (30).
  - `torrential_dominion_rains_for_12_seconds_with_bounded_water`: aim point; over 720 steps `rain_pool` ≤ 6 and `flood_water` ≤ 3 at all times, ≥ 1 rain pool between steps 100 and 720; storm gone at step ~760; water still present after it, gone by 1200.
  - `consuming_the_storms_water_does_not_end_the_storm` and `storm_fire_steam_vent_sequence` (Vent on the Steam yields a burst).
  - `ultimates_do_not_refill_the_meter`: for fire and water, 100 swarm + 4 bulwarks, run 1200 steps → `meter == 0.0`.
  - `ultimate_keeps_its_element_and_credit_after_swap_and_death` (Review Focus 1).
  - `meter_is_spent_once_and_only_when_the_cast_starts` (Review Focus 5): press during strike recovery → one drop of 100; `ClearInput` during wind-up still produces the source; no dodge before tick 21.
- [ ] **Step 2:** Run → FAIL (`ult_fire` missing).
- [ ] **Step 3:** Add to the pack: `"reserved_phenomena": 8` in rules; on `ultimate` `"variants": {"fire":"ult_fire","water":"ult_water"}`; and:

```json
{ "id": "ult_fire", "windup": 20, "active": 2, "recovery": 12, "meter_cost": 100,
  "movement": { "speed_mul": 0.3 }, "cancels": [ { "from": 21, "to": 33, "into": ["dodge"] } ],
  "outputs": [ { "spawn": "inferno_front", "at": "actor", "offset": 80, "speed": 360, "turn_deg": 90 } ] }
{ "id": "ult_water", "windup": 24, "active": 2, "recovery": 12, "meter_cost": 100,
  "movement": { "speed_mul": 0.3 }, "cancels": [ { "from": 25, "to": 37, "into": ["dodge"] } ],
  "aim": "point", "point_range": 360, "outputs": [ { "spawn": "torrent", "at": "aim_point" } ] }

{ "id": "inferno_front", "shape": { "line": { "length": 520, "width": 70 } }, "lifetime": 150,
  "source": true, "meter": false,
  "projectile": { "damage": 60, "impulse": 260, "pierce": true, "max_hits": 600 },
  "emit": [ { "every": 20, "start": 10, "count": 3, "at": [[-170,0],[0,0],[170,0]], "spawn": "ember_patch" } ] }
{ "id": "ember_patch", "shape": { "circle": { "radius": 75 } }, "lifetime": 240, "tags": ["hot","mobile"],
  "meter": false, "tick": { "every": 20, "damage": 3 },
  "on_vent": { "damage": 14, "impulse": 320, "radius": 100 }, "on_carry": { "speed": 300, "drag": 1.6 } }
{ "id": "torrent", "shape": { "circle": { "radius": 300 } }, "lifetime": 720, "source": true, "meter": false,
  "tick": { "every": 30, "damage": 4, "status": "soaked", "status_ticks": 40 },
  "emit": [
    { "every": 45, "at": [[170,0],[85,147],[-85,147],[-170,0],[-85,-147],[85,-147]], "spawn": "rain_pool" },
    { "every": 180, "start": 180, "at": [[0,0],[-150,120],[150,-120]], "spawn": "flood_water" } ] }
{ "id": "rain_pool", "shape": { "circle": { "radius": 70 } }, "lifetime": 270, "tags": ["wet","mobile"],
  "meter": false, "tick": { "every": 10, "status": "soaked", "status_ticks": 40 },
  "on_draw": { "speed": 260, "push": 240 }, "on_carry": { "speed": 460, "drag": 2.4, "push": 320 } }
{ "id": "flood_water", "shape": { "circle": { "radius": 90 } }, "lifetime": 420, "tags": ["wet"],
  "meter": false, "tick": { "every": 10, "status": "soaked", "status_ticks": 40 },
  "on_draw": { "speed": 200, "push": 60 } }
```

If the Steam test shows an uncovered wake, adjust emitter data only (never tag the front), and update spec §6.
- [ ] **Step 4:** Tests pass; `scripts/check.sh` passes.
- [ ] **Step 5:** Mutation checks: `meter: false` removed from `torrent` fails the meter test; `source` removed from `inferno_front` fails a test. Restore. Commit `content: Infernal Tide and Torrential Dominion`.

### Task 8: Swirl

**Files:** Modify `phenomena.rs`, `field.rs`.

**Interfaces:** Produces `PhenomenonDef.swirl: f32` (0–5000, default 0).

- [ ] **Step 1: Failing tests:** source `whirl` `{radius 200, swirl 200}` at (500,500). After 1 step (steering runs after fields, so allow its change) a swarm at (600,500) has velocity.y ≥ 180 (tangent `(-r.y, r.x)`); a bulwark at (400,500) has velocity.y in −70…−50 (mass 3); an ally and a `dummy` (static) don't move; a `wake` inside is not moved by swirl; `swirl` 6000 rejected.
- [ ] **Step 2:** FAIL. **Step 3:** Same pattern as the flow loop: ensure the velocity component along the tangent is at least `swirl / mass`; skip `r ≈ 0`. **Step 4:** Pass. **Step 5:** Commit `core: swirl force`.

### Task 9: Turning hostile projectiles

**Files:** Modify `phenomena.rs`, `field.rs`.

**Interfaces:** Produces `PhenomenonDef.turns_projectiles: bool` (default false).

- [ ] **Step 1: Failing tests:** source `turner` `{radius 150, turns_projectiles: true}` owned by the player.
  - `hostile_bolt_changes_sides_once`: enemy `spit_bolt` moving into it → next step `owner_team` = player's, `credited` = player, speed unchanged (≤ limit), velocity ⟂ the radius; over 30 more steps its velocity direction is never rewritten again.
  - `turned_bolt_charges_the_meter_when_it_hits` (builder call 2).
  - `own_team_projectiles_and_sources_are_not_turned`.
  - `turned_wave_keeps_its_hit_history`.
- [ ] **Step 2:** FAIL. **Step 3:** After motion and before the projectile hit stage: for each projectile field (not a source) with `owner_team != turner.owner_team` whose position is inside the turner's shape: set `owner_team`, `credited`, push contributor (bounded), `draw = None`, `vel = tangent × min(speed, max_untunnelled_speed)`. **Step 4:** Pass. **Step 5:** Commit `core: sources can turn hostile projectiles`.

### Task 10: Cataclysm and Tempest (U2)

**Files:** Modify `pack.json`; Test `ultimates.rs`.

- [ ] **Step 1: Failing tests** (shipped):
  - `cataclysm_erupts_ten_times_in_sequence`: dummies at +120 and +780 → first hit before tick 30 after the cast's active start, last one ≥ 150 ticks later; each takes 45 per eruption covering it; `fault_line` live ≤ 3.
  - `cataclysm_displaces_light_bodies_more_than_heavy` (swarm-radius body vs bulwark speed after a burst ≥ 2×).
  - `cataclysm_over_embers_makes_magma_seam_and_over_water_makes_mud`; the pool survives.
  - `tempest_gathers_spins_and_damages_for_ten_seconds`: bodies end closer to the centre with tangential speed; 4 damage per 20 ticks; gone after ~600 ticks.
  - `tempest_gathers_mobile_fields_so_they_react` (wake + heat patch → Steam at the centre) and `tempest_turns_a_spit_bolt`.
  - extend `ultimates_do_not_refill_the_meter` to earth and air.
- [ ] **Step 2:** FAIL. **Step 3:** Add variants `earth`, `air` to `ultimate` and:

```json
{ "id": "ult_earth", "windup": 22, "active": 2, "recovery": 14, "meter_cost": 100,
  "movement": { "speed_mul": 0.2 }, "cancels": [ { "from": 23, "to": 37, "into": ["dodge"] } ],
  "outputs": [ { "spawn": "cataclysm", "at": "actor" } ] }
{ "id": "ult_air", "windup": 18, "active": 2, "recovery": 12, "meter_cost": 100,
  "movement": { "speed_mul": 0.5 }, "cancels": [ { "from": 19, "to": 31, "into": ["dodge"] } ],
  "aim": "point", "point_range": 360, "outputs": [ { "spawn": "tempest", "at": "aim_point" } ] }

{ "id": "cataclysm", "shape": { "circle": { "radius": 30 } }, "lifetime": 180, "source": true, "meter": false,
  "emit": [
    { "every": 18, "at": [[120,0],[220,-110],[220,110],[340,0],[440,-150],[440,150],[560,0],[660,-120],[660,120],[780,0]],
      "spawn": "fault_line", "turn_deg": 90, "burst": { "radius": 130, "damage": 45, "impulse": 520 } },
    { "every": 18, "at": [[120,0],[220,-110],[220,110],[340,0],[440,-150],[440,150],[560,0],[660,-120],[660,120],[780,0]],
      "spawn": "crater" } ] }
{ "id": "crater", "shape": { "circle": { "radius": 130 } }, "lifetime": 20 }
{ "id": "tempest", "shape": { "circle": { "radius": 260 } }, "lifetime": 600, "source": true, "meter": false,
  "pull": 220, "swirl": 260, "turns_projectiles": true, "tick": { "every": 20, "damage": 4 } }
```

- [ ] **Step 4:** Tests and `scripts/check.sh` pass. **Step 5:** Commit `content: Cataclysm and Tempest`.

### Task 11: Preview and placeholder presentation

**Files:** Modify `crates/godot-bridge/src/lib.rs`, `godot/main.gd`, `godot/feedback.gd`, `godot/field.gdshader`, `godot/tests/smoke.gd`, `godot/tests/feedback_test.gd`, `docs/work/0016-m5b-earth-air.md`.

**Interfaces:** Produces: `player_slot_action(slot)` returns the **variant** for the active element (`Action::variant_for`); `action_hitbox(a)` adds `ultimate: bool` (meter_cost > 0) and, for the first output, `preview_radius` (circle) or `preview_length`, `preview_width`, `preview_offset`.

- [ ] **Step 1: Failing smoke assertions:** with `set_player_elements(["water"])`, `action_hitbox(player_slot_action(ultimate)).preview_radius == 300` and `.aim_mode == "point"`; with `["earth"]`, `player_slot_action(strike)` names an action whose `offset_to` is 220.
- [ ] **Step 2:** Run `scripts/check.sh` → smoke FAIL.
- [ ] **Step 3:** Implement the two bridge changes. `feedback.gd::_draw_targeting` draws the preview circle at the aimed spot, or the front's line across the aim. `_set_field_styles`: by name `torrent` → blue, kind 4; `tempest` → pale, kind 5; `inferno_front`, `ember_patch` → orange hot; `rain_pool`, `flood_water` → wet; `cataclysm`, `crater` → ground. Shader: kind 4 falling streaks plus ripple rings, kind 5 rotating arcs (both low alpha so enemies stay readable; ground branch must stay `kind > 2.5 && kind < 3.5`). One low-pitched cue on the player's `action_started` when `ultimate` (existing voice pool).
- [ ] **Step 4:** `scripts/check.sh` passes; open the main scene on the Mac and cast all four once (screenshot or note what was seen).
- [ ] **Step 5:** Mark the work/0016 correction fixed; commit `presentation: element Ultimate previews and placeholders`.

### Task 12: Integration and benchmarks (U3)

**Files:** Modify `workload.rs`, `examples/horde_bench.rs`, `examples/magic_stress.rs`, `godot/main.gd` (`HORDE_WORKLOADS`, `QUICK_WORKLOADS`), `scripts/bench-ios.sh`; Test `ultimates.rs`.

**Interfaces:** Produces spec **v7**; `Workload.top_up_meter: bool`; workloads `ult500_fw`, `ult500_ea` (500 crowd, `bench_mage` / `bench_earth`, top-up every 360 ticks at phase 29, inside `maintain`, setting `ActionState.meter` on the player found by archetype); `horde_bench` prints `ults=N`.

- [ ] **Step 1: Failing tests:** `all_four_overlap_without_errors_and_replay`; `two_ultimates_meter_report` (water then fire, prints meter after the lifetime; asserts it is finite and ≤ 100); `saturated_store_keeps_reactions_whole`; workload test: `ult500_*` each start both of their elements' Ultimates within 900 ticks (extend `magic_workloads_execute_their_elements_actions`); `check.sh` still shows no production grant path.
- [ ] **Step 2:** FAIL. **Step 3:** Implement; add `magic_stress` case `ult_full_store` (store at effective cap, cast every 120 ticks). `QUICK_WORKLOADS` = `overlap`, `concentrated_force`, `horde500_fw`, `horde500_ea`, `ult500_fw`, `ult500_ea`.
- [ ] **Step 4:** `scripts/check.sh`; `horde_bench -- all 60` (M4 defeats must equal 1926 / 3119 / 1141 / 570 / 547) and `magic_stress -- all 20`.
- [ ] **Step 5:** Commit `bench: spec v7 Ultimate workloads and stress case`.

### Task 13: Records, device run and review (U3 → U4)

**Files:** Create `docs/work/0018-m5-ultimates.md`, `docs/bench/m5-ultimates.md`; modify contracts (`gameplay-pack-v4.md`), ADR amendments (status "implemented"), spec status, `docs/WORKLOG.md`.

- [ ] **Step 1:** Write records with the brief's §18 handover headings; include the measured two-Ultimate meter figure, casts per workload, and every deviation from the spec.
- [ ] **Step 2:** `superpowers:verification-before-completion`, then `superpowers:requesting-code-review` for the whole branch; fix findings.
- [ ] **Step 3:** Device: `scripts/build-ios.sh <udid>` then `scripts/bench-ios.sh <udid> 300 quick` (iPad unlocked; ask the owner). Record or state "not measured".
- [ ] **Step 4:** Open the PR (base `main`, not merged); it names the earlier M6-answers commit.
- [ ] **Step 5:** Install the `--dev` build for the owner's U4 review; record it under `docs/playtests/` per ADR 0009. Stop. No M6.
