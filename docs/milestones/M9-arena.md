# M9 — Arena and environmental systems

Expand the narrow environmental interaction already proven in M5–M6.5. Use authored open arenas, readable escape lanes and tactical positioning with varied source placement and clear affordances. Select new sources, hazards, limited destructibles and regional variation from observed gameplay value. Environments should invite discovery without becoming compulsory for ordinary combat. Dark, mysterious post-collapse atmosphere and specific region treatments are candidates.

Reuse the validated gameplay pack, shared spatial interaction rules, existing field/force/reaction primitives and bounded emit-on-destroy rules where appropriate. Integrate enemy-projectile redirection using M5's primitive. Full terrain destruction and procedural arena generation are deferred.

**Unresolved.** Mechanical darkness and illumination-dependent targeting or AI require a dedicated owner decision, evidence of a useful tactical choice and an ADR before implementation. If selected, specify deterministic targeting, detection, state, replay and readable essential cues. Atmospheric lighting may be evaluated through presentation independently.

## Exit evidence

- Verify validated data and source addition through data alone, deterministic source and hazard behaviour, bounded propagation and replay.
- Test selected container emission once per destruction, source interaction, redirection credit and team, and flow invalidation for any selected topology changes. Add visibility tests only if an approved gameplay visibility policy enters scope.
- Assess source affordances, threat and escape-route clarity with overlapping effects, including readability in the 300-enemy device workload. Smoke-test and rerun the horde benchmark on the reference iPad.
