# Requirements addendum 001 — Companion

**Status:** adopted 2026-11-29 (owner). It extends [requirements.md](requirements.md) without replacing it. All §10 architecture rules apply.

## Mechanic
An optional companion fights hordes alongside the player. Solo play retains meaningful ordinary combat and discovery.

| Topic | Decision |
| --- | --- |
| How obtained | **Summoned** from a **pickup/drop** or granted through the **shop**. No new action slot; the five-slot baseline is unchanged. |
| Duration | Temporary. Lifetime rules come from data. |
| Control | **Fully autonomous** scripted AI. No player orders. |
| Element | Each companion has its **own fixed signature element** (data-defined). |
| Active count | **Data-defined cap** (default 1; broader rosters, counts and upgrades are deferred). |
| Defeat | Downed and recoverable in principle. Automatic recovery is the owner preference. Confirm recovery eligibility and its interaction with temporary expiry before implementing lifecycle. |

## Requirements
- Companion state, AI, lifetime, damage and credit are **core-owned** and deterministic under replay. The companion uses the same command and action path as the player. Presentation and input cannot summon, buff or control it.
- The AI is scripted game logic. **No runtime AI service** (requirements §1, offline).
- Companions sit on the player's team. Friendly fire defaults to off and is a data flag.
- **Team reactions:** player and companion effects use shared interactions, ownership and credit. The initial supporting-role candidate is a Water primer that preserves player-prepared effects. A future autonomous finisher policy remains deferred.
- Enemies choose deterministically between the player and companions, using a nearest-ally flow field and a retarget cooldown.
- Use a labelled team stand-in at M7 where appropriate and rerun the relevant sustained gate with real companion behaviour after M8.
- Readability: companion effects must stay distinguishable from the player's within large-effect fights.

## Architecture choices this forces into the MVP (now in the milestone plan)
1. Actions and loadouts are controller-agnostic per-actor components: commands carry `actor` (M3a).
2. Team/faction plus `owner`/`credited` on every effect and hit (M3a, M5).
3. Flow fields support multiple allied goals (M4).
4. M8 implements only the lifecycle states needed by the approved recovery and expiry policy.

## Deferred (owner decisions)
- Running versus paused summon clock during recovery, expiry precedence, recovery eligibility and any elapsed cap.
- Drop rates and shop pricing; companion roster and elements; upgrade tree (shared or separate).
