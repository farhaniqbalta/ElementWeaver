# E04 Blocking Wall Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make E04 Stone Bastion a wall that blocks enemies, the player and projectile fields while it lives.

**Architecture:** A phenomenon gains `solid: bool`. Live solid fields are added to the world's active colliders as a new `Collider::Capsule`, so the existing body push-out, navigation, AI clear-path checks and spawn placement see the wall. The navigation cache key `obstacle_epoch` changes when the set of solid fields changes. Spawning a solid field moves touching bodies to the far side from its owner. A projectile field touching a solid field stops and ends.

**Tech Stack:** Rust `game-core`, JSON gameplay pack (schema v4), existing Godot smoke tests.

**Spec:** [E04 blocking wall design](../specs/2026-12-04-e04-blocking-wall-design.md) · decision [M61-D11](../../design-decisions.md#m61-d11).

## Global Constraints

- Branch `m6.1a-first-gameplay-pass` (PR #17). Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Pack `schema_version` stays 4; `solid` is optional, default `false`.
- `stone_bastion`: line length 260, width 80, lifetime 150, tags `["ground"]`, `"solid": true`, **no `flow`**. `earth_shock` output, timings, cooldown and cancels unchanged.
- No snapshot contract change. No new dependencies. Deterministic: iterate fields in store order.
- Map JSON may not use `capsule`.
- `scripts/check.sh` must pass before the worklog marks the work done (ADR 0001).

## Review Focus

- Wall expires while an enemy is pathing around it: navigation must stop treating those cells as blocked (Task 2 test `stone_bastion_expiry_clears_navigation`).
- Field cap full: the cast creates no wall and no collider (Task 2 test `full_field_store_makes_no_wall`).
- Wall rises on the player's own position is impossible at offset 150, but on an enemy exactly on the axis: it must end on the far side, not stay inside (Task 3 test covers an enemy on the axis).
- Player's own fire wave cast through the wall ends at it (Task 4 test).
- Two overlapping walls: bodies must not tunnel or jitter through (covered by push-out over all colliders; Task 2 test casts twice).

---

### Task 1: Capsule collider

**Files:**
- Modify: `crates/game-core/src/map.rs` (enum `Collider`, `push_out`, `blocks_segment`, `valid`, tests)

**Interfaces:**
- Produces: `Collider::Capsule { a: [f32; 2], b: [f32; 2], radius: f32 }`; existing `push_out`, `overlaps`, `blocks_segment` support it. `valid` returns `false` for it (map JSON cannot use it).

- [ ] **Step 1: Write the failing tests** in `map.rs` `mod tests`:

```rust
#[test]
fn capsule_pushes_out_and_blocks_segments() {
    let c = Collider::Capsule { a: [100.0, 100.0], b: [300.0, 100.0], radius: 40.0 };
    // Below the axis, overlapping by 10: pushed straight down.
    let d = c.push_out(Vec2::new(200.0, 130.0), 20.0).unwrap();
    assert!((d.x).abs() < 1e-4 && (d.y - 30.0).abs() < 1e-4);
    // Past the rounded tip: pushed along the axis.
    let d = c.push_out(Vec2::new(330.0, 100.0), 20.0).unwrap();
    assert!((d.x - 30.0).abs() < 1e-4);
    assert!(c.push_out(Vec2::new(200.0, 170.0), 20.0).is_none());
    // Centre exactly on the axis: leaves on the +normal side (fixed, deterministic).
    let d = c.push_out(Vec2::new(200.0, 100.0), 10.0).unwrap();
    assert!(d.y > 0.0 && (d.length() - 50.0).abs() < 1e-4);
    assert!(c.blocks_segment(Vec2::new(200.0, 0.0), Vec2::new(200.0, 200.0), 5.0));
    assert!(!c.blocks_segment(Vec2::new(0.0, 200.0), Vec2::new(400.0, 200.0), 5.0));
    assert!(!c.valid(2400.0, 1600.0), "maps cannot author capsules");
}
```

- [ ] **Step 2:** Run `cargo test -p game-core --lib capsule_pushes_out` — FAIL (no variant).
- [ ] **Step 3: Implement.** Use `crate::phenomena::dist_point_segment` / `dist_segment_segment`. `push_out`: nearest point `q` on segment `ab`; if `|p - q| >= radius + r` → `None`; else push along `(p - q)` normalized by `radius + r - dist`; when `dist < 1e-6`, use the +normal `(-dir.y, dir.x)` of `b - a`. `blocks_segment`: `dist_segment_segment(a, b, p0, p1) < radius + r`. Keep `#[serde(...)]` as is (variant name `capsule`), and `valid` → `false`.
- [ ] **Step 4:** Run the test — PASS. Run `cargo test -p game-core` — all pass.
- [ ] **Step 5: Commit** `core: capsule collider`.

### Task 2: Solid fields block bodies and navigation

**Files:**
- Modify: `crates/game-core/src/phenomena.rs` (`PhenomenonDef.solid`, `RawPhenomenon.solid`, validation)
- Modify: `crates/game-core/src/action.rs` (output validation)
- Modify: `crates/game-core/src/world.rs` (`active_colliders`, solid-set signature in `step`)
- Modify: `crates/game-core/src/brain.rs`, `crates/game-core/src/spawner.rs` (callers)
- Modify: `packs/gameplay/elemental/pack.json` (`stone_bastion`)
- Test: `crates/game-core/tests/magic.rs` (replace `m61_stone_bastion_pushes_to_cast_right`), `crates/game-core/src/phenomena.rs` or `pack.rs` validation test

**Interfaces:**
- Consumes: `Collider::Capsule` (Task 1).
- Produces: `PhenomenonDef { pub solid: bool, .. }`; `World::active_colliders(&self) -> Vec<Collider>` (map colliders that are enabled, then one capsule per live solid field in field-store order: `a/b = pos ∓ from_angle(angle) * length/2`, `radius = width/2`). A private `solid_signature: u64` on `World` (not hashed: derived) updated each `step` after `react()`; when it changes, `obstacle_epoch += 1`.

- [ ] **Step 1: Write the failing tests** in `magic.rs` (shipped pack, helpers `shipped_strike_world`, `spawn`, `press`, `steps`, `fields_named`):
  - `stone_bastion_blocks_enemies_and_the_player`: earth caster at `start`, aim `(1, 0)`; after 12 ticks the wall stands at `start + (150, 0)`, angle π/2. Spawn a `swarm` at `start + (260, 0)`; its AI walks it west toward the player. For 60 ticks, assert `swarm.pos.x >= start.x + 150 + 40 + swarm_radius - 0.5` whenever `|swarm.pos.y - start.y| < 130` (it never enters the wall). Then submit `CommandKind::Move { x: 1.0, y: 0.0 }` for the player for 60 ticks: assert `player.pos.x <= start.x + 150 - 40 - 14 + 0.5`. Cast a second wall at the same aim after cooldown and repeat the swarm assertion (overlapping walls).
  - `stone_bastion_is_solid_without_flow`: `def = w.pack().phenomenon_def(stone_bastion)`; assert `def.solid` and `def.flow == 0.0`.
  - `stone_bastion_expiry_clears_navigation`: after the cast and one more tick, `w.flow_field(enemy_team, 0)` (`World::flow_field` from `brain.rs:103`; nav class 0 = `small`) has `!walkable(cell_of(wall_pos))`. After the wall's remaining lifetime plus 2 ticks, `walkable(cell_of(wall_pos))` is true.
  - `full_field_store_makes_no_wall`: fill with `crosswind` to `field_cap(false)`, cast; assert `fields_named(&w, "stone_bastion").is_empty()` and the flow field cell at `start + (150, 0)` stays walkable.
  - `solid_rejects_moving_consequences` (pack validation): a pack variant where a phenomenon has `"solid": true` plus `on_carry`, and one where an action output launches a solid phenomenon with `"speed": 100`, both fail `Pack::from_json` with a message containing `solid`.
  - Delete `m61_stone_bastion_pushes_to_cast_right` (flow is gone).
- [ ] **Step 2:** Run `cargo test -p game-core --test magic stone_bastion` — FAIL.
- [ ] **Step 3: Implement.** `solid` parsed with `#[serde(default)]`; validation errors `"{at}: solid may not have on_draw, on_carry or projectile"` and, in `action.rs` output checks, `"{at}: outputs[{oi}]: solid phenomenon cannot be launched (speed > 0)"`. Change `active_colliders` to return `Vec<Collider>`; update its four callers (they currently `.copied().collect()`). Signature: fold `(f.serial)` of live solid fields with the same mixer style as `state_hash`; compute in `step` right after `self.react()`. Pack: `stone_bastion` gets `"solid": true`, loses `"flow": 240`.
- [ ] **Step 4:** Run the tests — PASS. Run `cargo test -p game-core` — all pass (fix only assertions that depended on E04 flow).
- [ ] **Step 5: Commit** `core: solid fields block bodies and navigation (E04 wall)`.

### Task 3: Wall rises on bodies → far side from the caster

**Files:**
- Modify: `crates/game-core/src/field.rs` (`spawn_field_oriented`)
- Test: `crates/game-core/tests/magic.rs`

**Interfaces:**
- Consumes: `PhenomenonDef.solid` (Task 2).
- Produces: no new API. After inserting a solid field, every non-static entity except `origin.owner` that `def.shape.touches(pos, angle, e.pos, e.radius())` is moved to `axis_point + far * (width/2 + e.radius() + 0.01)`, where `axis_point` is `e.pos` projected onto the segment (clamped), and `far = -shape.away(pos, angle, owner_pos)` (owner alive) else `shape.away(pos, angle, e.pos)`. Velocity unchanged.

- [ ] **Step 1: Write the failing test** `stone_bastion_rises_and_moves_enemies_to_the_far_side`: earth caster at `start`, aim `(1, 0)`; swarms at `start + (150, 0)` (on the axis), `start + (130, 30)` (caster side) and `start + (170, -50)` (far side). Hold them still (they are spawned this tick; step only the 12 cast ticks). Assert all three have `pos.x > start.x + 150 + 40` after the wall appears.
- [ ] **Step 2:** Run — FAIL (the caster-side one is pushed toward the caster by nearest-side push-out).
- [ ] **Step 3: Implement** as in Interfaces. Skip `Motion::Static`. Collect positions first, then mutate (borrow order).
- [ ] **Step 4:** Run — PASS; `cargo test -p game-core` — all pass.
- [ ] **Step 5: Commit** `core: a rising wall moves bodies to the far side from its caster`.

### Task 4: Projectile fields stop at solid fields

**Files:**
- Modify: `crates/game-core/src/field.rs` (`update_fields`, near the `walled` check)
- Test: `crates/game-core/tests/magic.rs`

**Interfaces:**
- Consumes: `PhenomenonDef.solid`.
- Produces: no new API. Before the movement loop, collect `(pos, angle, shape)` of live solid fields. After a field with `def.projectile.is_some()` moves, if its shape overlaps any of them: `vel = ZERO` and `remaining = remaining.min(2)` (same rule as the arena-edge `walled` case: this tick's hits still land, then it ends).

- [ ] **Step 1: Write the failing tests:**
  - `spit_bolt_stops_at_stone_bastion`: earth player at `start`, cast aim `(1, 0)`, 12 ticks. Spawn a `spitter` at `start + (330, 0)`, `press(s, "strike", (-1, 0))`. Step 90 ticks. Assert the player's HP is unchanged and no `spit_bolt` field exists with `pos.x < start.x + 150 - 40`.
  - `own_fire_wave_stops_at_stone_bastion`: fire+earth loadout (`shipped_loadout_world(&["earth", "fire"], &[])`): cast the wall aim `(1, 0)`, select fire, run the strike chain to the finisher (`chain_to_finisher`), aim `(1, 0)`. Assert no `fire_wave` is ever seen with `pos.x > start.x + 150 + 40 + 40`, and a dummy at `start + (300, 0)` is not damaged by the wave.
- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3: Implement** as in Interfaces.
- [ ] **Step 4:** Run — PASS; `cargo test -p game-core` — all pass.
- [ ] **Step 5: Commit** `core: projectiles stop at solid fields`.

### Task 5: Docs, full check and benchmark record

**Files:**
- Modify: `docs/contracts/gameplay-pack-v4.md` (one line: phenomenon `solid`, its validation, map `capsule` not allowed)
- Modify: `docs/presentation/M6.1a-gameplay-reconciliation.md` (E04 section: blocking wall per M61-D11, no flow; Follow-through test list)
- Modify: `docs/WORKLOG.md` (one line, links)
- Create: `docs/work/0022-m6.1a-first-pass.md` (work record for the PR #17 pass, incl. E04 wall, check results, workloads whose state hash changed vs `main`)

- [ ] **Step 1:** Run `scripts/check.sh` — expect exit 0, `SMOKE OK`, `FEEDBACK OK`, `PAD OK`, `MAIN INPUT OK`, `MAIN SCENE OK`.
- [ ] **Step 2:** Compare 1800-tick, seed-7 workload state hashes on `main` and `HEAD` (same method as the PR #17 review); list changed workloads in the work record as the iPad quick-mode re-run set.
- [ ] **Step 3:** Write the docs above; `git diff --check`.
- [ ] **Step 4: Commit** `docs: E04 blocking wall record`. Do not push or merge without the owner.
