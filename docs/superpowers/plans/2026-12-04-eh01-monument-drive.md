# EH01 Monument Drive: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Earth's heavy drives a stone forward that hits each enemy once, throws them away from its centre line, and settles into a temporary wall where it stops.

**Architecture:** Three optional phenomenon fields, all default off:
- `drag`: a field's starting velocity decays, reusing the existing Carry drag rule.
- `projectile.impulse_spread_deg`: knockback angles outward by the target's offset along the field's long axis.
- `settle.into`: when a travelling field stops, the normal spawn path replaces it with another field.

The travelling field is never solid, so walls still never move.

**Tech Stack:** Rust `game-core` (serde pack, deterministic world), Godot 4.7 placeholder presentation.

**Spec:** [design](../specs/2026-12-04-eh01-monument-drive-design.md)

## Global Constraints

- Every new field is optional and defaults off; existing data behaves identically. The only existing pack values that change are those of `earth_strike_heavy`.
- Every new state is in `state_hash`. `Field.drag` is already hashed; settling adds no persistent state.
- Numbers are taken from the design table and are provisional.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never merge.

## Review Focus

1. A body inside the new wall after settling: a crowd, a corridor, the arena edge. Test: settle on a crowd and in a corridor; no body overlaps the wall.
2. The monument crossing a map collider or a Stone Bastion. Test: it stops at its last clear position, in front of each.
3. A wall that moves. Test: a settled wall keeps its position for its whole life.
4. Repeated casts: wall and field counts stay bounded. Stress: repeated EH01 into `horde500`, with replay.
5. Settling when it shouldn't. Test: a field consumed by a reaction or Manipulate does not settle.

---

### Task 1: `drag` and `impulse_spread_deg`

**Files:** `crates/game-core/src/phenomena.rs` (`PhenomenonDef.drag`, `Projectile.impulse_spread_deg`, raw parsing, validation); `src/field.rs` (spawn sets `f.drag = def.drag`; projectile hit direction); `crates/game-core/tests/monument.rs` (new).

**Interfaces:**
- Produces:
  - `PhenomenonDef.drag: f32` in [0, 20].
  - `Projectile.impulse_spread_deg: f32` in [0, 90].

- [ ] **Write the failing tests** in `tests/monument.rs`. Use a test-pack copy with a `slab` line projectile (260 × 80, pierce, impulse 500) and actors placed by hand:
  - `drag_slows_a_launched_field_to_rest`: launched at 1400 with drag 3.5, it stops (velocity 0) between 380 and 420 px from launch.
  - `spread_pushes_edge_targets_outward_and_centre_targets_forward`: targets at the centre and near each end; with spread 60 the end targets' push angles are about ±(60 × offset ÷ half-length) from the travel direction, and the centre target's push is straight.
  - `zero_spread_keeps_todays_push`: spread 0 gives the same velocities as before.
  - `drag_and_spread_are_validated`: drag 25 and spread 95 are rejected.
- [ ] Run `cargo test -p game-core --test monument`. Expected: fail (unknown fields).
- [ ] **Implement:**
  - Spawn copies `drag` into the field; a reaction transform keeps resetting it as today.
  - Hit direction: rotate `dir` by `spread × clamp(offset ÷ half_length, −1, 1)`, where `offset` is the target's offset along `Vec2::from_angle(f.angle)`. The sign makes the push point outward.
- [ ] Run `cargo test -p game-core`. Expected: all pass. **Commit:** "Field drag and outward impulse spread (EH01 C1)".

### Task 2: `settle`

**Files:** `src/phenomena.rs` (`settle: Option<Settle { into: PhenomenonId }>`, validation); `src/field.rs` (stop detection in the motion loop, settle on lifetime end and hit cap, placement via `spawn_field_oriented`); `tests/monument.rs`.

**Interfaces:**
- Consumes `drag` (Task 1).
- Produces `PhenomenonDef.settle: Option<Settle>`.

- [ ] **Write the failing tests:**
  - `a_field_settles_into_a_wall_where_it_comes_to_rest`: one wall at the rest position and angle, with the same owner; the slab is gone.
  - `settles_in_front_of_a_stone_bastion` and `settles_in_front_of_a_map_wall`: the wall does not overlap the obstacle, and the slab never crossed it.
  - `settles_at_the_arena_edge`, `settles_when_its_lifetime_ends`, `settles_when_its_hit_cap_is_spent`.
  - `a_consumed_field_does_not_settle`: a reaction consumes it, and no wall appears.
  - `a_settled_wall_never_moves`.
  - `settling_on_a_crowd_leaves_no_body_inside`: 20 enemies at the rest point.
  - `settling_into_a_full_field_store_leaves_no_wall`.
  - `settle_is_validated`: unknown `into`, `into` that settles, settling field not a projectile, settling field `solid` or `source`.
- [ ] Run them. Expected: fail.
- [ ] **Implement:**
  - **When it settles:** in the motion loop, a `settle` field settles when any of these happens:
    - it comes to rest (the existing rest threshold);
    - its next position would overlap a solid field or a map collider: it stays at its current position (last clear) instead of moving;
    - its position is clamped at the arena edge;
    - its lifetime ends;
    - its hit cap is spent.
  - **Map colliders:** collect the map colliders (`map_colliders()`) once per update. The overlap test samples the field's core segment (`Shape::core`) against `Collider::push_out` with the core radius.
  - **Replacing it:** collect the settling ids, end each with `consumed = false`, then `spawn_field_oriented(into, pos, angle, origin)` with the same origin.
  - Reaction or Manipulate consumption keeps calling `end_field` directly, and never settles.
- [ ] Run `cargo test -p game-core`. Expected: all pass. **Commit:** "Travelling fields settle into another field where they stop (EH01 C2)".

### Task 3: The move, presentation, contract, stress

**Files:** `packs/gameplay/elemental/pack.json`; `godot/main.gd` (colour for `monument`); `docs/contracts/gameplay-pack-v4.md`; `crates/game-core/tests/heavy_dodge.rs`; `crates/game-core/tests/heavy_dodge_stress.rs`; `crates/game-core/tests/magic.rs` (the old Earth row in `each_element_heavy_starts_and_hits_its_area`).

- [ ] **Write the failing shipped tests:**
  - `earth_heavy_drives_a_monument_and_leaves_a_wall`: hold Strike in Earth. A `monument` spawns; dummies on its path are each hit once for 30; a `monument_wall` stands ≈ 400 px ahead, its owner the player.
  - `earth_heavy_throws_rushers_aside`: rushers at the centre and at the ends; the end ones gain outward velocity.
  - `earth_heavy_stops_in_front_of_stone_bastion`.
  - `a_second_monument_replaces_the_first_wall`.
  - Add `Case::EarthMonument` to the stress test: a held Strike pressed and released every 60 ticks. Assert that monuments started, walls settled, at most one `monument_wall`, no body inside a wall at any check, and replay.
- [ ] Run them. Expected: fail.
- [ ] **Implement:**
  - Pack values from the design table (`earth_strike_heavy`, `monument`, `monument_wall`).
  - The Earth heavy-area test row is removed; the new tests cover the move.
  - Colour.
  - Contract rows for `drag`, `impulse_spread_deg` and `settle`.
- [ ] Run `scripts/check.sh`. Expected: exit 0. Run the stress test in release and record its line. **Commit.**

### Task 4: Records

- [ ] Update the reconciliation (EH01 built), [work/0023](../../work/0023-m6.1b-heavy-dodge-review.md) or a new work note, the WORKLOG and the design status. Push the branch and open a PR to `main`. **Do not merge.**
