# M6.5a Spell Slots Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Control, Manipulate and Ultimate become swappable spell slots (Void, Water Sphere, Lightning by default), with per-spell cooldowns, held charge levels and a dev Spell book.

**Architecture:** Each actor's `ActionState` gets its own slot table, copied from the archetype at spawn; a new `EquipSpell` command rebinds one slot, so the change is deterministic and replayable. A new action key `charge` makes an action that lasts while its button is held and, on release, starts the level action reached; its cooldown starts at the cast. The spells themselves are pack data built from existing field features (`pull`, `leaves`, pierce `projectile`, `tags`), so no new reaction rules. Godot binds the pad, shows spell names and cooldowns, and adds the Spell book.

**Tech Stack:** Rust (`crates/game-core`, `crates/godot-bridge`), Godot 4.7 GDScript, pack JSON.

**Spec:** `docs/superpowers/specs/2026-12-19-spell-slots-design.md`

## Global Constraints

- Rust is authoritative for gameplay; Godot only presents and sends input.
- Same seed + same commands = same world: `EquipSpell` and the per-actor slot table enter the state hash.
- No spell uses the Ultimate meter; spell cooldowns come from data.
- An element swap never changes the equipped spells or their cooldowns.
- One spell in two slots shares one cooldown (cooldowns are per action id).
- No new reaction rules and no new fusion effects (owner: "no need to make new reaction for lightning").
- Numbers: Void range 360, radius 192, 174 ticks, collapse 40; Water Sphere Lv 1/2/3 at 0/90/180 ticks, ring 85/130/180 px, damage 20/35/55, cooldown 480; Lightning Lv 1/2/3 at 0/120/180, radius 110/160/210, damage 25/40/60, cooldown 480; Void cooldown 600; 40 % move speed while charging.
- Testing: targeted tests only, no `scripts/check.sh` (owner). `cargo test --no-fail-fast` for the core suite.
- Commits end with the session's Co-Authored-By and Claude-Session lines.

## Review Focus

1. Releasing during a charge on the very tick it started (tap): must cast Lv 1, never get stuck charging. (Task 2 test `tap_casts_level_1`.)
2. App pause/focus loss (`ClearInput`) during a charge: must cancel without casting and without a cooldown. (Task 2 test `clear_input_cancels_charge`.)
3. Equipping a spell into a slot while that slot's charge runs: the charge keeps going and casts its own spell; the next press uses the new spell. (Task 1 test `equip_mid_charge_keeps_running_charge`.)
4. Starting a new world (Restart, encounter, sandbox) must keep the player's chosen spells. (Task 5/6 Godot test `spells survive restart`.)
5. Old moves equipped from the book still follow the active element (Earth Fault appears for Earth). (Task 4 test `old_move_follows_element`.)

---

### Task 1: Per-actor slot table and `EquipSpell`

**Files:**
- Modify: `crates/game-core/src/action.rs` (`ActionState`: new `pub slots: Vec<Option<ActionId>>`)
- Modify: `crates/game-core/src/entity.rs:98` (fill `slots` from `def.slots` at spawn)
- Modify: `crates/game-core/src/command.rs` (`CommandKind::EquipSpell { slot: SlotId, action: ActionId }`, hash tag 15)
- Modify: `crates/game-core/src/world.rs` (every `arch.slots` / `archetype.slots` / `a.slots` read for an actor's own presses → `st.slots`; `apply` handles `EquipSpell`; state hash mixes `slots`)
- Test: `crates/game-core/tests/spells.rs` (new)

**Interfaces:**
- Produces: `CommandKind::EquipSpell { slot, action }` — ignored unless `slot` is one of the pack's `control`, `manipulate`, `ultimate` slots and `action` < action count (so nothing can rebind strike/ranged and confuse the simple rule). Sets `st.slots[slot] = Some(action)` and clears `st.combo` if it was on that slot; never touches `current`, `cooldowns` or the loadout.
- Produces: `World::slot_variant(actor, slot)` and `slot_cooldown` read `st.slots` (unchanged signatures).

- [ ] **Step 1: Write the failing tests** in `tests/spells.rs`, using the real pack (same loader as `tests/ranged.rs`) and the player:
  - `equip_binds_a_slot`: submit `EquipSpell { control, water_surge }`; after one tick `slot_variant(player, control) == water_surge`.
  - `invalid_equip_is_ignored`: slot 99, the `ranged` slot, and action 9999 leave `slot_variant` unchanged.
  - `element_swap_keeps_spells`: equip `earth_fault` into `ultimate`, `CycleElement`, still `earth_fault`.
  - `same_action_in_two_slots_shares_cooldown`: equip `earth_fault` into `control` and `ultimate`, press `control`; after it starts, `slot_cooldown(ultimate) > 0`.
  - `equip_changes_the_state_hash`: two worlds, one gets `EquipSpell`; hashes differ after the tick; a replay of the same commands gives equal hashes.
  - `equip_mid_charge_keeps_running_charge` — written in Task 2 (needs `charge`).
- [ ] **Step 2:** `cargo test -p game-core --test spells` → FAIL (no `EquipSpell`).
- [ ] **Step 3: Implement.** `EquipSpell` in `CommandKind` (+ `mix(15); mix(slot); mix(action)`), `ActionState.slots`, reads switched to `st.slots`, hash mixes `slots.len()` and each entry. `SimpleRule` lookups (`r.far`, `r.slot`) also read `st.slots`.
- [ ] **Step 4:** `cargo test -p game-core --test spells` → PASS; `cargo test -p game-core --no-fail-fast` → all green (no behaviour change for existing tests).
- [ ] **Step 5: Commit** `M6.5a: per-actor slot table and EquipSpell command`.

### Task 2: Charge actions, and Water Sphere

**Files:**
- Modify: `crates/game-core/src/action.rs` (parse/validate `charge`), `crates/game-core/src/world.rs` (charge life cycle)
- Modify: `packs/gameplay/elemental/pack.json` (actions `water_sphere`, `water_sphere_1..3`; phenomena `water_sphere_fly_1..3`, `water_sphere_ring_1..3`)
- Test: `crates/game-core/tests/spells.rs`

**Interfaces:**
- Pack: `"charge": {"levels": [{"at": 0, "into": "water_sphere_1"}, {"at": 90, "into": "water_sphere_2"}, {"at": 180, "into": "water_sphere_3"}]}`. Validation: 1–4 levels, `at` strictly increasing and first `at` = 0, each `into` an existing action without its own `charge`; a charge action has no `outputs`, `manipulate`, `hold`, `combo_next`, `meter_cost` or `variants`.
- Produces: `ActionDef.charge: Option<Charge>`, `Charge { levels: Vec<(u32, ActionId)> }`.
- Behaviour (world.rs step A):
  - A charge action never ends by time; `cur.t` keeps counting.
  - When `!cur.held`: push a `StartRequest` for the last level with `at <= cur.t` (`base` = that level, `raw_aim` = `cur.steer`, `continuity` = `cur.target`) and `set_ready_at(cur.action, tick + def.cooldown)` (the charge action's own `cooldown`; `Charge` has no cooldown field).
  - In step C, an action with `charge` does not set its own cooldown at start.
  - `SlotAim` on a charging slot sets `cur.steer` (as for channels).
  - A dodge can always cancel a charge (code rule, not a `cancels` window); no cooldown then.
  - `ClearInput` ends a running charge as interrupted (no cast, no cooldown).
- Data (water sphere):
  - `water_sphere`: windup 1, active 1, recovery 1, `movement.speed_mul` 0.4, cooldown 480, `charge` as above.
  - `water_sphere_N`: windup 6, active 1, recovery 14, `speed_mul` 0.4, `aim: "point"`, `point_range` 360, outputs `[{"spawn": "water_sphere_fly_N", "at": "aim_point"}]`, cancels into dodge from 7.
  - `water_sphere_fly_N`: circle 12, lifetime 36, `leaves: water_sphere_ring_N`.
  - `water_sphere_ring_N`: circle 85/130/180, lifetime 4, `projectile: {damage 20/35/55, impulse 360/460/560, pierce: true, max_hits: 64}`, `leaves: wet_ground`.

- [ ] **Step 1: Write the failing tests** (equip `water_sphere` into `control` first; a dummy-free swarm target at the aim point):
  - `tap_casts_level_1`: press and release on the same tick; within 3 ticks an `ActionStarted` for `water_sphere_1`.
  - `hold_90_casts_level_2` / `hold_180_casts_level_3`: release after 90 / 180 ticks → `water_sphere_2` / `water_sphere_3`.
  - `charge_never_ends_while_held`: held 1000 ticks → current action still `water_sphere`.
  - `cooldown_starts_at_cast`: `slot_cooldown(control) == 0` while charging; `> 400` right after the cast.
  - `dodge_cancels_charge_without_cooldown`: press control, 30 ticks, press dodge → `ActionStarted dodge`, `slot_cooldown(control) == 0`, no `water_sphere_1` started.
  - `clear_input_cancels_charge`: press, 30 ticks, `ClearInput` → no cast, cooldown 0.
  - `charging_moves_at_40_percent`: hold control with move intent right for 120 ticks; speed over ticks 60–120 is 0.4 × max speed (±5 %), i.e. past the charge action's `total()`.
  - `sphere_ring_hits_and_leaves_wet_ground`: swarm 150 px ahead, manual aim at it with full reach; after 60 ticks swarm health ≤ 48 − 20 and a `wet_ground` field exists.
  - `equip_mid_charge_keeps_running_charge` (Task 1's): charging `water_sphere` on control, `EquipSpell { control, earth_fault }`, release → `water_sphere_1` casts; next press starts `earth_fault`.
- [ ] **Step 2:** `cargo test -p game-core --test spells` → the new tests FAIL (unknown key `charge`).
- [ ] **Step 3: Implement** parsing/validation, the life cycle above, and the pack data.
- [ ] **Step 4:** `cargo test -p game-core --test spells` → PASS; `cargo test -p game-core --no-fail-fast` green (pack validation tests included).
- [ ] **Step 5: Commit** `M6.5a: charge actions; Water Sphere spell`.

### Task 3: Void and Lightning

**Files:**
- Modify: `packs/gameplay/elemental/pack.json`
- Test: `crates/game-core/tests/spells.rs`

**Interfaces (data only):**
- `void`: windup 10, active 1, recovery 14, `speed_mul` 0.4, cooldown 600, `aim: "point"`, `point_range` 360, outputs `[{"spawn": "void", "at": "aim_point"}]`, cancels into dodge from 11. Not a charge.
- `void` phenomenon: circle 192, lifetime 174, `pull` 260, `leaves: void_collapse`. (`pull` already drags movable `on_carry` fields: heat patches, wakes, steam.)
- `void_collapse`: circle 192, lifetime 2, `projectile: {damage 40, impulse 700, pierce: true, max_hits: 64}`.
- `lightning`: charge like water_sphere, levels at 0/120/180 into `lightning_1..3`, cooldown 480, `speed_mul` 0.4.
- `lightning_N`: windup 4, active 1, recovery 12, `aim: "point"`, `point_range` 420, outputs `[{"spawn": "lightning_fly_N", "at": "aim_point"}]`, cancels into dodge from 5.
- `lightning_fly_N`: circle 10, lifetime 10, `leaves: lightning_strike_N`.
- `lightning_strike_N`: circle 110/160/210, lifetime 2, `projectile: {damage 25/40/60, impulse 400/520/900, pierce: true, max_hits: 64}`, `leaves: scorch_N`.
- `scorch_N`: circle 110/160/210, lifetime 120, tags `["hot"]`.

- [ ] **Step 1: Write the failing tests:**
  - `void_pulls_then_collapses`: swarm 150 px from the void point; at tick +100 it is nearer the point than at the start; by +200 its health is 48 − 40.
  - `void_drags_a_heat_patch`: spawn `heat_patch` 120 px from the void point with `World::spawn_field(def, pos, origin)` (as `tests/magic.rs:307`); 60 ticks later it is nearer.
  - `lightning_tap_hits_the_target`: swarm 200 px ahead, tap lightning → within 30 ticks swarm health ≤ 48 − 25 and a `scorch_1` field exists.
  - `lightning_on_wet_ground_makes_steam`: cast water sphere at a point, then lightning at the same point → a `steam` field appears.
  - `lightning_on_a_fault_line_makes_magma`: `set_loadout(player, [earth, fire])` at setup (the player starts fire/water), equip `manipulate_placeholder` into manipulate, Fault at a point, lightning at it → a `magma_seam` field appears.
- [ ] **Step 2:** run → FAIL (unknown actions).
- [ ] **Step 3:** add the data. If a stationary pierce projectile does not hit, fix in `field.rs` with this test as the proof (ledger a ruling).
- [ ] **Step 4:** `cargo test -p game-core --test spells` → PASS.
- [ ] **Step 5: Commit** `M6.5a: Void and Lightning spells`.

### Task 4: Default loadout, old moves for the existing tests

**Files:**
- Modify: `packs/gameplay/elemental/pack.json` (player `slots`: `control: "void"`, `manipulate: "water_sphere"`, `ultimate: "lightning"`)
- Modify: `crates/game-core/src/testing.rs` (`pub fn equip_old_moves(world: &mut World, actor: EntityId)`: EquipSpell control→`control_placeholder`, manipulate→`manipulate_placeholder`, ultimate→`ultimate`, applied immediately)
- Modify: `crates/game-core/src/workload.rs` (~447–507): the bench workloads equip the old moves for their player at setup, so bench numbers stay comparable and no press is left charging forever. Do not just update expected numbers.
- Modify: `godot/main.gd:1145` dev routine (Bench/Hold moves): it presses control/manipulate/ultimate — equip old moves for it, or drop those moves from it; ledger which.
- Modify: the real-pack tests that press control/manipulate/ultimate on the player (`actions.rs`, `channel.rs`, `hardening.rs`, `horde.rs`, `loadout.rs`, `magic.rs`, `monument.rs`, `ultimates.rs`, others found by the suite): one `equip_old_moves` line in their setup.
- Test: `crates/game-core/tests/spells.rs`

- [ ] **Step 1: Failing tests:** `default_loadout_is_void_sphere_lightning` (fresh player: `slot_variant` of control/manipulate/ultimate = void/water_sphere/lightning); `old_move_follows_element` (`set_loadout(player, [earth, fire])`, then `equip_old_moves` → manipulate variant `earth_fault`).
- [ ] **Step 2:** run → FAIL.
- [ ] **Step 3:** pack change + helper; run `cargo test -p game-core --no-fail-fast`, add `equip_old_moves` to every test that now fails because it expected an old move. After the workload fix, a stress/bench test should not change numbers; if one does, find why before touching its expectation.
- [ ] **Step 4:** `cargo test -p game-core --no-fail-fast` → all green.
- [ ] **Step 5: Commit** `M6.5a: default spells Void, Water Sphere, Lightning; old moves behind equip`.

### Task 5: Bridge

**Files:**
- Modify: `crates/godot-bridge/src/lib.rs`

**Interfaces:**
- Produces: `#[func] fn set_player_spell(&mut self, slot: i64, action: GString) -> bool` — unknown slot or action name → false. Stores `(slot, action)` in `player_spells` (replacing that slot's entry) and submits `EquipSpell` for the player now.
- `spawn_player` re-submits every stored `player_spells` entry, so a new world keeps the choice.
- Labels: existing `action_name(player_slot_action(slot))`.
- Produces: `#[func] fn player_slot_charges(&self, slot: i64) -> bool` — the player's bound action for `slot` has `charge`.

- [ ] **Step 1–4:** implement; `cargo build -p godot-bridge` (release lib as `scripts/build-*` uses) → OK. Its behaviour is proved by Task 6's Godot test.
- [ ] **Step 5: Commit** `M6.5a: bridge set_player_spell`.

### Task 6: Pad, Spell book, styles, Godot tests

**Files:**
- Modify: `godot/action_pad.gd` (gesture of control/manipulate/ultimate follows the equipped action, refreshed each frame from main: `"hold"` for a charge spell — press on touch-down, `slot_aimed` while dragging, release on touch-up — and `"release"` for the rest (Void, old moves: drag to aim, fire on lift, as today); `var labels: PackedStringArray` drawn instead of the slot name when set; remaining seconds `ceil(ticks/60)` under the label when on cooldown; meter arc removed)
- Modify: `godot/main.gd`:
  - `const SPELL_BOOK := [["void", "Void"], ["water_sphere", "Water Sphere"], ["lightning", "Lightning"]]`, `const OLD_MOVES := [["control_placeholder", "Old Control"], ["manipulate_placeholder", "Old Manipulate"]]`;
  - "Spell book" button in `dev_box` toggles `spell_book: PanelContainer` (rows: name + buttons 1/2/3, the equipped one pressed; a label "Old moves (for revision)" before OLD_MOVES);
  - `_equip(slot_index: int, action: String)` → `sim.set_player_spell(...)`, saves setting `"spells"` (comma list of three names), refreshes the book; `_ready` restores the saved list before the first world;
  - pad labels each frame from `sim.action_name(sim.player_slot_action(i))`, pretty-named through the two tables (fallback: capitalised action name, so old moves show "Fire Patch");
  - field styles for `void` (kind 5, pale violet), `void_collapse`, `water_sphere_*` (blue, kind 6), `lightning_*` (yellow, kind 6), `scorch_*` (hot falls through to orange).
- Modify: Godot tests that use control/manipulate/ultimate as element moves (`fusion_main_test`, `fire_main_test`, `water_main_test`, `earth_main_test`, `air_main_test`, `vfx_lifecycle_test`, `hero_pose_test`, `smoke`, `pad_test`, captures as needed): equip old moves at setup with `sim.set_player_spell`.
- Test: `godot/tests/spell_book_test.gd` (new)

- [ ] **Step 1: Failing test** `spell_book_test.gd` (main scene, dev tools on):
  - default labels are "Void", "Water Sphere", "Lightning";
  - pressing book row Lightning button 1 → `sim.action_name(sim.player_slot_action(control)) == "lightning"`, setting `"spells"` saved;
  - after Restart the control slot is still lightning ("spells survive restart");
  - with Lightning on control, a pad touch held 130 ticks then lifted starts `lightning_2` (charge works through the pad);
  - Void moved to slot 3: a pad drag then lift on the ultimate button casts `void` with manual aim, i.e. Void still aims by drag in any slot;
  - the test saves the `"spells"` setting it found and restores it at the end (as `dev_tools_test` does for `"dev_tools"`), erasing it at the start so defaults are tested.
  Prints `SPELL BOOK OK`.
- [ ] **Step 2:** run headless → FAIL.
- [ ] **Step 3:** implement pad and main changes; update the old-move Godot tests.
- [ ] **Step 4:** run `spell_book_test`, `pad_test`, `dev_tools_test`, `main_input_test`, `smoke`, `fusion_main_test`, `fire/water/earth/air_main_test` → OK.
- [ ] **Step 5: Commit** `M6.5a: Spell book, spell buttons, pad charge`.

### Task 7: Record, iPad, PR

- [ ] Work doc `docs/work/0044-m6.5a-spell-slots.md` (what changed, numbers, rulings) and one WORKLOG line.
- [ ] `scripts/build-ios.sh 00008103-0005083E3A23001E`, launch.
- [ ] Push `m6.5` and `m6.5a`; open PR `m6.5a` → `m6.5`.
- [ ] Commit `M6.5a: work record`.
