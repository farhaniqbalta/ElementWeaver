# M10b — Economy, upgrades, run state & save
Scope:
- **Core `RunState` above `World`.** Each level builds its `World` from the run seed, the level index and carried state (loadout, upgrades, companion grants). GDScript only switches screens.
- Shop and implant/upgrade definitions, applied as stat modifiers (M3a resolver). Companion upgrades and shop grants.
- Purchases are all-or-nothing, with currency and stack caps.
- **Save/restore:** serde for core state, including RNG and the run seed. iOS app-paused triggers pause plus an autosave.
- **Decision required:** run-only upgrades vs meta-progression (requirements §9). Default if undecided: run-only.

Exit tests:
- a scripted headless arena → shop → arena run, checked by replay hash;
- save, restore and continue gives the same hash as an uninterrupted run;
- purchase atomicity and caps;
- validation of bad upgrade references.

iPad check:
- Shop touch playtest.
- Background kill and restore.

## Design direction (addendum 002)
- **[A]** Prioritise meaningful build diversity: numeric, behaviour-changing and elemental-synergy upgrades.
- **[P]** **Bounded behaviour hooks:** a small fixed set of data-driven upgrade effects beyond stat modifiers. Examples: on-hit apply status, extra hitbox, action variant swap, reaction modifier. No scripting language.
- **[A]** Run-only progression first. **[U]** Meta progression needs owner approval.

**Gameplay gate: replayability** (ADR 0009).
