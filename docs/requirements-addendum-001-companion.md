# Requirements addendum 001 — Companion

**Status:** adopted 2026-11-29 (owner). It extends [requirements.md](requirements.md) without replacing it. All §10 architecture rules apply.

## Mechanic
A companion character fights hordes alongside the player.

| Topic | Decision |
| --- | --- |
| How obtained | **Summoned** from a **pickup/drop** or granted through the **shop**. No new action slot; the five-slot baseline is unchanged. |
| Duration | Temporary. Lifetime rules come from data. |
| Control | **Fully autonomous** scripted AI. No player orders. |
| Element | Each companion has its **own fixed signature element** (data-defined). |
| Active count | **Data-defined cap** (default 1; upgrades may raise it). |
| Defeat | Downed and revivable in principle. **Exact rules deferred.** The owner is discussing them separately (timer interaction, revive method). |

## Requirements
- Companion state, AI, lifetime, damage and credit are **core-owned** and deterministic under replay. The companion uses the same command and action path as the player. Presentation and input cannot summon, buff or control it.
- The AI is scripted game logic. **No runtime AI service** (requirements §1, offline).
- Companions sit on the player's team. Friendly fire defaults to off and is a data flag.
- **Team reactions:** player and companion effects can prime and detonate each other. The credit rule is defined in M5: the product goes to its detonator and keeps a contributor list.
- Enemies choose deterministically between the player and companions, using a nearest-ally flow field and a retarget cooldown.
- Companions count in the horde benchmark workload and must not break the 300-enemy target.
- Readability: companion effects must stay distinguishable from the player's within large-effect fights.

## Architecture choices this forces into the MVP (now in the milestone plan)
1. Actions and loadouts are controller-agnostic per-actor components: commands carry `actor` (M3a).
2. Team/faction plus `owner`/`credited` on every effect and hit (M3a, M5).
3. Flow fields support multiple allied goals (M4).
4. Actors get a generic state hook (active, downed, ended) so the deferred defeat rule plugs in without reworking the contract (M8).

## Deferred (owner decisions)
- Downed/revive rule and its interaction with the summon lifetime.
- Drop rates and shop pricing; companion roster and elements; upgrade tree (shared or separate).
