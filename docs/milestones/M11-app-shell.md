# M11 — App shell and production presentation

## Scope

- Menus, mode selection, settings and quality tiers, accessible onboarding through play, and save/resume integration. Explain controls and affordances while preserving hidden interaction rules. Bring forward usability fixes needed for valid earlier playtests.
- Input configuration including left-handed and resizable controls and gesture/layout settings. Use non-colour cues, reduced-motion and reduced-shake controls, audio and visual intensity preferences, and haptics toggle where supported. Provide equivalent visual or audio cues on hardware without native haptics. Drive presentation audio and haptics from semantic events.
- Crash and log capture. Audit semantic event coverage and document the renderer-independent contract. Keep gameplay unchanged across presentation tiers and preserve aim, escape and threat cues.
- **Unresolved.** Choose production art and renderer with matched representative samples of horde combat and magic on the reference device. Compare readability, comfort, animation and asset iteration costs, memory, frame tails, batching and overdraw. Select one production path and keep audio and visual packs independently replaceable. Use earlier placeholder presentation and [R11.1](../research/followups/R11.1-magical-spectacle.md) findings as inputs.

## Exit evidence

- Verify persistent settings, usable settings and input configurations, mode entry and save/resume. Map every semantic event to an appropriate presentation cue and preserve meaningful cues with decoration reduced. Complete a full physical iPad playthrough.
- Re-run M4 characterization and repeat the [M7 sustained reference-device gate](M7-hordes-full.md) with selected production presentation, representative combat and the companion effects appropriate to the workload. Record what was measured before claiming production performance.
