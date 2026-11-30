# 0006 — Controller-agnostic actors, teams and hit attribution

**Decisions:**
1. **No special actor in the core.** Archetypes (player, enemies, the future companion) are pack data. Movement comes from a small set of core `Motion` primitives. Touch input and AI both submit `Command{tick, actor, kind}`. The bridge only remembers which actor touch input drives.
2. **Teams from data.** Damage between same-team actors is ignored unless `rules.friendly_fire` is set.
3. **Every hit carries `owner`, `owner_team` and `credited`.** `owner_team` is captured when the hit is created, so the filter still works if the owner died before the hit lands. `credited` receives kill and meter credit. It equals `owner` for direct hits; reactions and redirection (M5) may credit the detonator or redirector.
4. **Health is an integer;** stats are f32 through the modifier resolver, always finite and bounded. Death emits `Died` (with credit) and then despawns.
   - Zero or negative damage is a no-op with no event.
   - `Damaged.amount` is the health actually removed (overkill is capped), and health never goes below 0.
   - Direct damage commands require a live actor. Committed hits carry their own captured team and attribution, independent of the owner's lifetime.
5. **Dev cheats are core commands** (replayable). They're restricted **at compile time**: the bridge's `debug_*` functions exist only with the `debug-commands` Cargo feature (`--dev` builds, still optimised for device testing). Production builds have no grant path (requirements rule 9), and `check.sh` verifies this. *(Revised after the PR #4 review; it was originally a runtime flag.)*

**Why:** the review (ADR 0005) found the M2 core hardcoded to "the player". The companion (addendum 001), AI enemies (M4) and credit for team reactions (M5) all need these foundations before combat (M3b) builds on them.

## Amendment 2026-12-01 (approved, implementation pending): hits that give no meter
Amends item 3 for [R51-C02](../design-decisions.md#r51-c02). `credited` keeps receiving kill and damage credit. **Meter gain is suppressed** for hits dealt by a phenomenon marked `meter: false` (an Ultimate's source and the phenomena it creates). The flag follows the thing dealing the hit, not what it touches: a Manipulate burst or rupture on such a phenomenon still charges.
