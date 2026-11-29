# Requirements addendum 002 — Game design direction

**Status:** proposed for owner and designer approval (2026-11-29). It extends [requirements.md](requirements.md) and [addendum 001](requirements-addendum-001-companion.md). All §10 architecture rules stay in force. **M4 does not start until this direction is approved.**

Tags: **[A]** agreed by owner/designer · **[P]** proposed design (needs approval) · **[T]** tunable (data/settings, validated on the iPad) · **[U]** unresolved owner decision.

## 1. Identity
- **[A]** Element Weaver is a **combat game with roguelite progression**, not a roguelite that relies on progression to make combat interesting.
- **[A]** **Engine-first must not mean gameplay-feel-last.** Every milestone that adds a mechanic also makes it feel good enough to judge with placeholder assets.
- **[A]** Signature mechanic: **elemental improvisation**, combining element stealing, persistent elemental effects, dynamic reactions and mid-combo loadout changes. Players should feel they invent combinations rather than execute recipes.

## 2. Experience pillars [A]
1. Fast, responsive, fluid combat.
2. Distinct elemental identities and fighting styles.
3. Creative, emergent elemental interactions.
4. Element stealing and seamless mid-combo swapping.
5. Satisfying physical, visual and audio feedback.
6. Large hordes as both spectacle and tactical challenge.
7. Accessible touch controls with a high mastery ceiling.

## 3. Cross-cutting rules
- **[A]** Assist the player's execution, not their decisions (aim, ADR 0007).
- **[A]** Gameplay-affecting feedback (hitstop, knockback, displacement) is core-owned and deterministic. Everything else is presentation (ADR 0008).
- **[A]** Difficulty comes from encounter composition, pressure and tactics, **not mainly from enemy count or health scaling**.
- **[A]** Qualitative gameplay gates complement the automated tests and performance gates; they never replace them (ADR 0009).
- **[A]** Run-only progression first. **[U]** Permanent/meta progression needs owner approval.
- **[A]** New primitives only when a concrete gameplay need justifies them. No speculative frameworks.

## 4. Direction per milestone
Details live in each milestone file; this is the summary.

| Milestone | Direction |
| --- | --- |
| M3b | Hybrid aim, gesture rules, combat-feedback foundation, touch ergonomics, combat-feel gate. Implemented in PR #5. |
| M4 Horde slice | An **enjoyable encounter**, not just scale. **[P]** Enemy archetypes as data. Start with the smallest representative set. Stress workload is kept separate from encounter design. |
| M5 Reactions | Each element has a mechanical identity. Reactions serve different tactical purposes, are readable, and none is universally superior. The property-driven resolver and overrides are unchanged. |
| M6 Loadout | Frictionless stealing and switching under combat pressure. No intrusive inventory. Combo continuity and committed effects preserved. |
| **M6.5 Vertical slice** (new) | One arena, four elements, a few archetypes, escalating encounters. Validates whether the signature loop is fun **before** expanding systems. |
| M7 Full hordes | Keeps the device performance gate, and adds encounter variety and pacing. |
| M8 Companion | Complements player agency and doesn't disrupt player-prepared setups. **[P]** Data-defined personalities; a primer first. **[U]** Downed/revive rules. |
| M9 Arena | Environmental sources as combat opportunities; readable during large fights. |
| M10 Progression | Build diversity: numeric, behaviour-changing and elemental-synergy upgrades. **[P]** Bounded behaviour hooks rather than only stat modifiers. |
| M11 App | Onboarding and gradual mechanic discovery, accessibility, touch customisation, feedback settings, production-presentation handoff. Combat-feel validation is **not** postponed to this milestone. |

## 5. Tunable parameters [T]
Aim/assist angles and strengths, gesture thresholds, button layout, hitstop and knockback values, telegraph and feedback intensity, combo windows, encounter pacing. All are data or settings, and none are final until physical-iPad playtests.

## 6. Open owner decisions [U]
- Companion downed/revive rules (from addendum 001).
- Meta-progression.
- Which enemy archetypes form the M4 and M6.5 sets: proposal in the M4 milestone.
- Final values for every [T] item after playtests.
