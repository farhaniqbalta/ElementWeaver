# M8 — Companion
Requirements: [addendum 001](../requirements-addendum-001-companion.md). Builds on M3a (actor-agnostic commands, teams, attribution), M4 (nearest-ally flow field and targeting), M5 (team reactions and credit) and M7 (hazard costs).

Scope:
- **Companion archetype in pack data:**
  - fixed signature element;
  - stats through the modifier resolver;
  - an active cap from data (default 1).
- **Summon sources:** a pickup/drop and a shop grant, both through core-owned rules. No input or visual bypass.
- **Scripted, deterministic AI controller** (no runtime AI service):
  - target choice;
  - use of its own action slots;
  - following and leashing to the player;
  - hazard avoidance;
  - attempts at team-reaction setups.
- **Lifecycle:** summoned, then active, then ended. The downed/revive rules are **deferred** (the owner is discussing them separately). M8 implements a generic actor-state hook so whatever rule is chosen plugs in as data and logic, without reworking the contract.
- Contract update: companion state plus summon and end events.
- The companion counts in the M7 benchmark workload.

Exit:
- Tests:
  - AI is deterministic under replay;
  - cap enforced;
  - summon via drop and via shop grant;
  - team reaction credited per the M5 rule;
  - enemies retarget between player and companion deterministically.

iPad check: smoke test plus the horde benchmark with the companion active.

## Design direction (addendum 002)
- **[A]** Companions complement player agency and must not disrupt player-prepared elemental setups.
- **[P]** Data-defined combat personalities (primer, finisher, guardian, aggressor, controller) select AI behaviour weights. **The first companion is a simple primer**: it creates setups and doesn't detonate the player's.
- **[P]** Rule: a companion only detonates player-primed effects if its personality allows it (finisher), and never within a short grace window after the player primed.
- **[U]** Downed/revive rules (unchanged, owner discussion).
