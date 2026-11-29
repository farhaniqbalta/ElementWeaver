# M10a — Free combat sandbox and endless survival

Depends on [M6.5 validation](M6.5-vertical-slice.md). Run [R8.1 Survival Power Escalation](../research/followups/R08.1-survival-power-escalation.md) after that validation and obtain approval of the proposed experience and escalation direction before finalizing survival design.

## Free combat sandbox

First-class mode with immediate access to satisfying combat, reusing M6.5 setup and reset paths. Candidate controls include ready presets, supported element selection, encounter setup, pressure selection, quick reset and clear arena. Use validated core mode commands with explicit eligibility. Development spawn/grant commands remain compile-time debug tools. [ADR 0006](../decisions/0006-actors-teams-attribution.md)

## Endless survival

Support flexible sessions, recovery opportunities and voluntary continuation or stopping. R8.1 compares growth in capabilities and behaviour-changing upgrades, advanced magical interactions, sustained stretches of overwhelming power, varied encounters and optional higher challenge under bounded pressure. Avoid automatic scaling that cancels gains. Curve values, run structures and upgrade distribution remain open.

Keep encounters and waves data-defined, with bounded scheduling, retries, live resources and deterministic wave closure even when spawns are blocked. Make continuation and endings clear. Keep mode access independent of prior runs and rewards.

## Exit evidence

- Validate encounter references and replay wave progression, blocked spawns, encounter closure and resource caps across extreme waves and repeated runs. Test interruption and rerun the horde benchmark on the reference iPad.
- Observe repeatable sandbox experimentation, setup friction, voluntary survival continuation and stopping, meaningful tactical variation and fatigue. Establish baseline mode quality with equivalent capability and advancement incentives disabled before comparing progression treatments. [Gameplay gate policy](../decisions/0009-gameplay-quality-gates.md)
