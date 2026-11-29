# M10b — Upgrades, run state, economy and save

Build on the validated modes and [R8.1 survival direction](M10a-waves-endless.md). Prioritize knowledge and capability growth without mandatory grinding. **Experimental.** Investigate run-only behaviour-changing upgrades first. Compare meaningful geometry, action or interaction changes with capped numerical options. Start with a demonstrated behaviour using the smallest closed data-driven hook set and the existing stats resolver where appropriate. Test direct offers and a compact shop before committing economy scope. Permanent statistics, lateral unlocks, detailed rewards and shop structure remain open owner decisions.

## Core boundaries

- Core `RunState` owns carried loadout, upgrades and companion grants. Build levels from the run seed, level index and carried state. Presentation handles screens and submits commands.
- Preserve all-or-nothing transactions with validated references, currency and stack caps where purchases apply. Exercise the adopted companion shop-grant requirement through this core path. Companion upgrade trees remain deferred.
- Use versioned core save/restore with enough state for deterministic continuation, including RNG and run seed. Pause plus autosave when iOS backgrounds the app. Handle interrupted writes and unsupported formats without corrupting the last usable save.

## Exit evidence

- Test a scripted arena → offer or shop → arena run and deterministic replay. Match continuous and save/restore state hashes. Verify failed purchase atomicity, caps, companion grants, invalid references, incompatible formats and recovery after interrupted writes.
- On iPad, exercise offers/shop, background kill and resume, quick voluntary stop and a return to play. Re-run the horde benchmark. Document whether progression changes tactics and keeps fresh profiles capable and mode access immediate. [Gameplay gate policy](../decisions/0009-gameplay-quality-gates.md)
