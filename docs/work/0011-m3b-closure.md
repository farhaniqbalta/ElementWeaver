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
