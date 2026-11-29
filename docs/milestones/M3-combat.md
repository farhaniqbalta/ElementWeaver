# M3 — Combat & action system
Scope:
- Data-defined actions with phases (wind-up/active/recovery), cancel windows and an input buffer.
- Five configurable slots (Strike, Control, Manipulate, Dodge, Ultimate), not hardcoded.
- Combos, dodge, health/damage, cooldowns; the ultimate resource is a configurable candidate rule.
- An action's element binds at action start.
- First touch layout (5 actions + movement), playtested on iPad with the debug renderer.
Exit: tests for phase timing, buffering, cancels and combos; touch usability notes recorded.
iPad check: touch layout playtest (multitouch) on device + install smoke test (ADR 0003).
