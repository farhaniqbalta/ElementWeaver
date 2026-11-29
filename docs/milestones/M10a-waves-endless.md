# M10a — Waves & endless mode
Scope:
- Encounter and wave definitions in pack data.
- Survival/endless scaling curve, which never exceeds the M7 live-resource caps.

Exit tests:
- the scaling curve is deterministic for a given seed;
- caps hold at extreme waves;
- validation of encounter references;
- replay hash.

iPad check: smoke test plus the horde benchmark re-run.

## Design direction (addendum 002)
- **[A]** Difficulty through encounter composition, pressure and tactics. Health scaling is a last resort, capped in data.
