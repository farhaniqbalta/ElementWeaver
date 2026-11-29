# M11 — App shell
Scope:
- Menus and app flow.
- Settings and quality tiers (expanding the M7 stub).
- Audio bus and haptics hooks driven by semantic events.
- **Accessibility:**
  - left-handed and resizable touch controls;
  - element readability that doesn't rely on colour alone;
  - reduced screen shake;
  - haptics toggle.
- Crash and log capture.
- Prepares the production-renderer handoff: semantic event coverage audit, plus contract docs that are complete.

Exit:
- Every semantic event in the contract is mapped to a debug visual or sound.
- The settings persist.

iPad check: full playthrough on device.

## Design direction (addendum 002)
- **[A]** Onboarding and gradual mechanic discovery (introduce reactions and stealing in play, not in text walls).
- **[A]** Keep the accessibility requirements. Revisit touch customisation (layout and gesture settings from ADR 0007), feedback settings (`shake_scale` and others from ADR 0008) and combat readability.
- **[A]** Prepare the production-presentation handoff. **Combat-feel validation is not postponed to M11**: it happens at M3b, M5 and M6.5.
