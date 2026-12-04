# M6.1b heavies and dodges: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build FH01, WH01 and AH01 (heavies) and WD01, ED01 and AD01 (dodges) on generic, data-driven core capabilities.

**Architecture:** A held action freezes on its last active tick. Six optional pack fields add the capabilities:
- `channel` for steering, rehits and re-emission
- `outputs[].attach` for fields that follow the caster
- `movement.lunge_ease_in` / `lunge_ease_out` for eased lunges
- `movement.pass_through` for lunges that cross obstacles
- `movement.yields` for an action whose body slides around enemies instead of shoving them
- `phenomena[].flow_fields` for flow that moves mobile fields
- `phenomena[].max_per_owner` for a per-owner live limit

Everything defaults off. Existing data behaves identically.

**Tech Stack:** Rust `game-core` (serde pack, deterministic world), Godot 4.7 placeholder presentation.

**Spec:** [design](../specs/2026-12-04-m61b-heavies-dodges-design.md)

## Global Constraints

- Every new field is optional and defaults off; the existing pack and tests behave identically.
- Determinism: every new state (`ct`, attached ids) is in `state_hash`.
- Numbers come from the design table and are provisional; no other balance change.
- No shared dodge cooldown (OD-11). No channel time limit (OD-12).
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never merge.

## Review Focus

1. A held AD01 is invulnerable only in its initial window. Test: ride for 600 ticks.
2. A held WH01 never has more than ⌈30 ÷ 6⌉ = 5 live bolts. Test: hold for 3600 ticks.
3. An attached field ends with its instance (release, dodge cancel, death, element swap). One test each.
4. An ED01 leap across Stone Bastion lands clear and inside the arena. A leap into the arena edge stays in bounds.
5. `cyclone` and `crosswind` still do not move fields. A single-hit action's attacker hitstop is unchanged.
6. An AD01 ride into a crowd moves no enemy through collision (`yields`).

---

### Task 1: Held channel (freeze, steering, rehit)

**Files:** `crates/game-core/src/action.rs` (`Channel`, raw parsing, validation), `crates/game-core/src/world.rs` (step `t` advance, `update_actions` steering and rehit, hitstop "first" check, hash), `crates/game-core/tests/actions.rs`.

**Interfaces:**
- Produces:
  - `pub struct Channel { pub turn_deg: f32, pub rehit_every: u32, pub emit_every: u32 }`
  - `Action.channel: Option<Channel>`
  - `ActionInstance.ct: u32` (channel ticks elapsed)
  - `Action::channel_tick(&self) -> Option<u32>`: `windup + active - 1` when a channel is set.

- [ ] **Write the failing tests** in `tests/actions.rs`, using a test pack built with an action that has `channel`:
  - `held_channel_stays_active_until_release`: the phase stays Active for 100 ticks while held, then moves to Recovery within 1 tick after `SlotRelease`.
  - `channel_steers_toward_held_aim_at_turn_rate`: aim rotates at most `turn_deg` per tick toward a new `SlotAim`.
  - `channel_rehits_targets_every_n_ticks`: a dummy inside is damaged once per `rehit_every`.
  - `channel_attacker_hitstop_only_once`: attacker hitstop is applied on the first landed hit only.
  - `held_invulnerability_must_end_before_channel_tick`: pack validation error.
- [ ] Run `cargo test -p game-core --test actions channel`. Expected: they fail to compile or fail.
- [ ] **Implement:**
  - `t` does not advance when `cur.held && Some(cur.t) == def.channel_tick()`; `ct` increments instead.
  - Steering runs in phase A for actions in their active phase.
  - Rehit clears `c.hit` when `ct > 0 && ct % rehit_every == 0`.
  - "First hit" is keyed on `first_hit_tick.is_none()`.
  - Validation as in the spec.
  - `ct` is mixed into the hash.
- [ ] Run `cargo test -p game-core`. Expected: all pass.
- [ ] **Commit:** "Held channel actions: freeze, steering, rehit (M6.1b C1–C4)".

### Task 2: Re-emission and attached outputs

**Files:** `action.rs` (`Output.attach`, validation), `world.rs` (re-emission, attached ids, sync at the top of `update_fields` via `field.rs`, end on instance end, hash), `crates/game-core/tests/magic.rs`.

**Interfaces:**
- Consumes Task 1's `ct`.
- Produces:
  - `Output.attach: bool`
  - `ActionInstance.attached: Vec<(FieldId, f32 /*offset*/, f32 /*turn*/)>`

- [ ] **Write the failing tests:**
  - `channel_reemits_outputs_along_current_aim`
  - `held_barrage_live_projectiles_stay_bounded`: 3600 ticks, at most 5 live.
  - `attached_field_follows_caster_and_aim`
  - `attached_field_ends_on_release` (gone within 1 tick of `SlotRelease`) / `_on_dodge_cancel` / `_on_death` / `_on_element_swap`
  - `attached_field_outlives_its_lifetime_while_held`
- [ ] Run them. Expected: they fail.
- [ ] **Implement:**
  - On channel ticks where `ct % emit_every == 0`, non-attached outputs fire again; attached outputs fire once.
  - Sync attached fields: position, angle, and `remaining = max(remaining, 2)`.
  - A field ends when no live owner instance in its active phase lists it.
- [ ] Run `cargo test -p game-core`. Expected: all pass. **Commit.**

### Task 3: Flow that moves fields, and the per-owner limit

**Files:** `phenomena.rs` (`flow_fields`, `max_per_owner`, validation), `field.rs` (flows loop, spawn limit), `tests/magic.rs`.

- [ ] **Write the failing tests:**
  - `flow_fields_moves_mobile_fields_not_projectiles_or_solids`
  - `cyclone_and_crosswind_still_leave_fields_alone`
  - `max_per_owner_ends_the_oldest`
- [ ] Run them. Expected: they fail.
- [ ] **Implement and verify:**
  - Flagged flows move `on_carry` fields (not projectiles, sources, or fields being drawn) by `dir * flow * DT`.
  - At spawn, the owner's oldest field of that definition ends while the count is ≥ `max_per_owner`.
  - Run `cargo test -p game-core`, then **commit**.

### Task 4: Eased and pass-through lunges

**Files:** `action.rs` (`Movement.lunge_ease_in`, `lunge_ease_out`, `pass_through`, `yields`, validation), `world.rs` (step velocity, push-out and collision skip, `SlotAim` lunge guard), `tests/actions.rs`.

- [ ] **Write the failing tests:**
  - `eased_lunge_ramps_up_and_down`
  - `pass_through_lunge_crosses_a_stone_bastion_and_lands_clear` (and the landing hit reaches an enemy just past the far face)
  - `yielding_body_never_moves_others`
  - `pass_through_lunge_stays_in_the_arena`
  - `pass_through_lunge_passes_enemies`
  - `slot_aim_never_steers_a_lunge`
- [ ] Run them. Expected: they fail.
- [ ] **Implement and verify:**
  - Ease factor: `min(1, (k+1)/in) * min(1, (n-k)/out)`.
  - Pass-through entities skip `push_out_of` in both passes and are skipped in `resolve_collisions` while they will still be lunging next tick (not on the last lunge tick). `keep_in_bounds` still applies.
  - A `yields` actor takes the whole collision correction; the other body takes none.
  - `SlotAim` does not re-aim while `lunging_at(t)`.
  - Run `cargo test -p game-core`, then **commit**.

### Task 5: Pack moves, presentation colours, contract

**Files:** `packs/gameplay/elemental/pack.json`, `godot/main.gd` (colours for `water_bolt`, `heaven_breath`, `ski_pool`), `docs/contracts/gameplay-pack-v4.md` (new fields), `tests/magic.rs`.

- [ ] **Write the failing move tests (shipped pack):**
  - `fire_heavy_burns_while_held_and_stops_on_release`
  - `water_heavy_fires_bolts_with_no_wet_aftermath`
  - `air_heavy_pushes_enemies_and_steam_but_not_spit_bolts`
  - `water_dodge_leaves_one_pool_at_the_destination`
  - `earth_dodge_lands_with_a_radial_hit_and_crosses_a_wall`
  - `air_dodge_rides_while_held_and_is_vulnerable_after_the_window`
  - `fire_dodge_is_unchanged`
- [ ] Run them. Expected: they fail.
- [ ] **Implement and verify:**
  - Pack values from the design table.
  - Colours.
  - Contract rows.
  - Run `scripts/check.sh`. Expected: exit 0. **Commit.**

### Task 6: Records

- [ ] Update the M6.1b reconciliation (status per move), [work/0023](../../work/0023-m6.1b-heavy-dodge-review.md), WORKLOG and the PR #18 body. **Commit and push.**
