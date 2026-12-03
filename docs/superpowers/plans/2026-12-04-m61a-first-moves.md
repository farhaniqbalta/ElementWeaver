# M6.1a First Moves Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task by task. Checkboxes track work; implementation requires separate plan approval.

**Goal:** Make F03, F04, E04 and W04 playable with the owner-selected gameplay using existing core capabilities.

**Architecture:** Change the elemental gameplay pack and its focused integration tests. Existing simulation remains authoritative; Godot displays actual snapshot fields and must show the changed footprints. F03's mechanics remain unchanged. This is a placeholder gameplay pass, not production choreography or design lock.

**Tech Stack:** Rust game-core, JSON gameplay pack, Godot/GDScript, existing test and smoke infrastructure.

**Spec:** [M6.1a reconciliation](../../presentation/M6.1a-gameplay-reconciliation.md), [decisions M61-D05–D10](../../design-decisions.md#m61-d05).

## Global constraints

- No new Rust gameplay core capabilities, schema changes, dependencies, collision obstacles or Air Carry for F04/W04.
- Preserve F03's melee, wave and residue; preserve current timings, movement, cooldowns and cancels for all four.
- Pack numbers are initial playtest values, not validated balance. Normal field capacity, reactions and attribution apply.
- Do not claim design lock, iPad validation or M6.5 completion. Any implementation starts only after separate approval of this plan.

## Review focus

- Aim rotation: E04 flow goes to the caster's right for multiple aim directions; test actual velocities, not just angles (task 2).
- Saturated field store: refused spawns create no phantom visible field or damage (tasks 1–3).
- Reactions and ownership: F04/W04 interact through existing rules and preserve attribution (tasks 1 and 3).
- Friendly, static and heavy actors: flow affects eligible enemies, honors mass and leaves friends/static actors alone (task 2).
- Draw and Carry: W04 moves whole on Draw, F04 and W04 cannot be captured; permanent map pools retain their existing behavior (tasks 1 and 3).

## Files and test setup

- Modify `packs/gameplay/elemental/pack.json`: new `flame_rampart` and `stone_bastion` phenomena and control outputs; use existing `flood_water` for W04. Do not modify `heat_patch`, `wake`, `flood_water` or reaction definitions globally.
- Modify `crates/game-core/tests/magic.rs` or add focused tests using its existing world, command and field helpers. **Use the actual elemental pack**, not only `test_pack`: existing magic tests include separate fixture assumptions (three wakes and other historical values). Update only tests whose fixture or real-pack expectations actually changed; preserve coverage of generic primitives.
- Inspect `crates/godot-bridge/src/multimesh.rs` and `godot/main.gd` for field rendering; adjust only if the new definitions' authoritative shapes or disappearance are not correctly displayed. Keep existing snapshot contract.
- Update `docs/WORKLOG.md` and the reconciliation with implementation and test evidence after verification; do not mark creative validation complete.

## Task 1: F04 flame curtain

- [ ] Add actual-pack tests for `fire_patch`: after its existing windup it spawns one `flame_rampart` at the selected point (range 240), oriented across aim, 280 × 44; no control-generated `heat_patch`. Verify tick damage, Vent consumption/burst, no Carry, hot/wet steam and fault-line magma reactions, attribution, expiry and full-cap refusal.
- [ ] Run the new tests and confirm they fail because the current action spawns `heat_patch`.
- [ ] In the pack define `flame_rampart` as a stationary line 280 × 44, lifetime 420, tags `hot`, tick every 20 damage 3, `on_vent` damage 14/impulse 320/radius 100. Change only `fire_patch` output to it at `aim_point`, `turn_deg: 90`; preserve action timing and cancels.
- [ ] Run the new tests and confirm they pass. Check the line footprint and removal/transform through the Godot snapshot; fix placeholder rendering only if needed.

## Task 2: E04 stone wall

- [ ] Add actual-pack tests for `earth_shock`: assert no old radial damage/knockback, one wall at actor + aim × 150, 260 × 80, life 150, flow 240. Test multiple aim directions: right is the caster's right at commitment, including an enemy on each side and a heavier enemy. Check same-team and static actors, no obstacle/navigation change, projectiles pass, expiry, and full-cap refusal.
- [ ] Run the new tests and confirm they fail with the existing radial shock.
- [ ] Define `stone_bastion` as line 260 × 80, lifetime 150, tags `ground`, `flow: 240`; remove `earth_shock` hitbox and `on_hit`, add actor-offset 150 output oriented toward the caster's right. Determine `turn_deg` sign against actual coordinate convention with the velocity tests; do not assume screen orientation. Preserve action timing, movement, cooldown and cancels.
- [ ] Run the tests and confirm they pass. Check the snapshot renders the wall footprint and its disappearance.

## Task 3: W04 pool

- [ ] Add actual-pack tests for `water_surge`: one `flood_water` at the selected aim point, radius 90, lifetime 420, soaking on the existing cadence, instead of four wakes. Assert Draw moves that same field as a whole without spawning a replacement, Air Carry does not capture it, hot overlap transforms it to steam, fault-line overlap produces mud, attribution and expiry are correct, and full-cap refusal is visible as no field. Also verify existing permanent `pool` still spawns a wake on Draw.
- [ ] Run the tests and confirm they fail with the current four-wake output.
- [ ] Change `water_surge` output to one `flood_water` at `aim_point`, leaving its action properties and the shared `flood_water` definition unchanged. Its existing `meter: false` also remains unchanged; do not silently change Ultimate behavior.
- [ ] Run the tests and confirm they pass. Check the snapshot shows the actual pool, movement, transformation and expiry.

## Task 4: F03 regression and final verification

- [ ] Add or reuse an actual-pack regression showing the close melee hit and separate wave can both damage a close enemy, the travelling wave hits a given enemy at most once, and `heat_patch` remains available for existing interactions. Confirm F03 pack values are unchanged.
- [ ] Run `cargo test -p game-core`; expect all tests to pass. Resolve affected existing assertions without weakening generic primitive coverage.
- [ ] Run `cargo test --workspace` and the repository's documented Godot smoke test; record commands and results. Check the actual placeholder presentation for authoritative footprints and field absence on spawn refusal. If Godot or device access is unavailable, record the missing evidence rather than claiming a pass.
- [ ] Run `git diff --check`, review the diff and update worklog and reconciliation with exact implementation and test results. Record that continuous animation review, balance, M6.5 study and iPad performance remain outstanding; do not commit unless requested.
