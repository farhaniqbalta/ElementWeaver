# 0011 — M3b closure review

| Item | Resolution | Tests |
| --- | --- | --- |
| 1 Manual aim overrides | `aim_assist_strength` defaults to **0**; point manual is never assisted; enemy manual assist stays configurable | `manual_aim_overrides_assist_by_default` |
| 2 No redirection against intent | Tap intent = move direction, else facing; targets only inside that cone; no "nearest anywhere" fallback; combo continuity bounded by the cone | `tap_never_redirects_outside_player_intent`, `tap_intent_follows_movement_direction`, `combo_target_dropped_when_outside_intent` (the last two mutation-checked) |
| 3 Fast-action manual aim | Documented limitation and deferral (ADR 0007): intent aiming for light strikes; drag works for heavy, buffered and release-fire skills; no added latency | — |
| 4 Fluidity during the iPad playtest | Playtest record prepared; only obvious fixes allowed | [playtests/M3b-2026-11-29](../playtests/M3b-2026-11-29.md) |
| 5 Provisional balancing | All values stay data/settings; listed in ADR 0007 | — |
| 6 Research questions | Recorded in ADR 0007 "Unresolved design questions" | — |

**Verified:** `scripts/check.sh` passes: 54 core unit, 27 action, 4 replay and 2 bridge tests, under both feature sets; production and dev smoke tests.

## iPad session (2026-11-29)
- **Production benchmark:** 120 Hz held; 300 entities at 80 µs/tick. A one-off 138 ms first-launch hitch didn't recur. See [bench/m3b](../bench/m3b-actions.md).
- **Latency:** n=196, p50 56.9 ms, roughly equal to Strike's 4-tick windup. The ADR 0004 trigger isn't hit.
- **Touches:** owner reported no issues; the synthetic test registered 6 touches.
- **Gameplay gate:** owner pass ("all good I guess"); no corrections needed. See [playtests/M3b-2026-11-29](../playtests/M3b-2026-11-29.md).

## Remaining limitations
- Light Strike can't be drag-re-aimed (too fast); it's aimed by intent instead.
- No "evaded/immune" feedback event.
- No enemy stagger or hit-reaction animations (they need enemy behaviour).
- The feedback layer loops over every entity per frame. Fine at 300; it must be bounded before horde-scale work.
- The element switch is a prototype (`SelectElement`, no rules).
- All feel values are provisional.
