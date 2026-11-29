# M3a — Actors & data foundation — DONE (2026-11-29)
Lays the groundwork that every later milestone relies on (review finding: [reviews/2026-11-29](../reviews/2026-11-29-milestone-review.md)).

Scope:
- **Actors are controller-agnostic.**
  - Commands carry `actor: EntityId`.
  - Player touch input and AI controllers produce the same commands. No player singleton in the step logic.
- **Team/faction plus attribution.**
  - Every combatant has a team.
  - Effects and hits carry an `owner` and a `credited` entity.
  - Damage is filtered by team, with no friendly fire by default (data flag).
- Health, damage, death and despawn. A dummy target kind for tests.
- **Gameplay pack loader** (moved here from the elements milestone):
  - serde/JSON with `schema_version`;
  - validation framework (refs, ranges, unknown ids);
  - first schemas: actor archetypes and stats.
- **Stat/modifier resolver.** Stat = base value + an ordered modifier stack, deterministic. Every system reads stats through it, so upgrades (M10b) and companion buffs plug in without rework.
- **Stub loadout component.** An opaque `ElementId` list plus an active index, attachable to any actor.
- **Contract v2.** Adds team, health, owner, and hit/damage/death events. Documented and version bumped.
- **Debug commands** (dev only, via the command queue): spawn a dummy or actor, set a stat, grant a stub element.

Exit:
- Headless tests:
  - two independent actors driven by commands;
  - team damage filter;
  - attribution recorded on hits;
  - death emits an event and despawns;
  - modifier stack order;
  - pack validation rejects bad refs, bad values and unknown ids;
  - a new actor archetype added through data only;
  - replay hash covers the new state.

iPad check: install and launch smoke test (ADR 0003).
