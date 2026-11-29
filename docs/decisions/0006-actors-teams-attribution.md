# 0006 — Controller-agnostic actors, teams and hit attribution

**Decisions:**
1. **No special actor in the core.** Archetypes (player, enemies, the future companion) are pack data. Movement comes from a small set of core `Motion` primitives. Touch input and AI both submit `Command{tick, actor, kind}`. The bridge only remembers which actor touch input drives.
2. **Teams from data.** Damage between same-team actors is ignored unless `rules.friendly_fire` is set.
3. **Every hit carries `owner`, `owner_team` and `credited`.** `owner_team` is captured when the hit is created, so the filter still works if the owner died before the hit lands. `credited` receives kill and meter credit. It equals `owner` for direct hits; reactions and redirection (M5) may credit the detonator or redirector.
4. **Health is an integer;** stats are f32 through the modifier resolver. Death emits `Died` (with credit) and then despawns.
5. **Dev cheats are core commands** (replayable). The bridge gates them behind `debug_commands`, which is enabled only in debug builds or with `--debug-commands`, so release builds have no grant path (requirements rule 9).

**Why:** the review (ADR 0005) found the M2 core hardcoded to "the player". The companion (addendum 001), AI enemies (M4) and credit for team reactions (M5) all need these foundations before combat (M3b) builds on them.
