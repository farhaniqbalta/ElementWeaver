# M3b — Actions, combos & touch — IMPLEMENTED (iPad playtest pending)
Scope:
- **Input semantics ADR before coding:**
  - press, release and hold (heavy Strike charge);
  - aim vector vs facing;
  - buffer window and phase durations, both in ticks;
  - movement and momentum during phases;
  - dodge invulnerability window.
- Data-defined actions (pack schema):
  - phases (wind-up, active, recovery);
  - cancel windows;
  - hitbox shapes per active phase;
  - data-defined displacement (lunge, dodge).
- Per-actor action state: current action, phase, input buffer, cooldowns, resource.
- Five configurable slots (Strike, Control, Manipulate, Dodge, Ultimate), not hardcoded. Control and Manipulate get placeholder effects until M5. The Ultimate uses a cooldown/meter rule with a gain hook (reaction gain arrives in M5).
- Combos and chains. The element binds at wind-up start, from the stub loadout.
- Contract v3: action phase and progress, cooldowns, resource, plus phase and combo events.
- First touch layout for five actions plus movement.
- Clear transient input (held buttons, joystick, input buffer) on app pause/resume, with a test (PR #1 review carry-forward).

Exit:
- Tests:
  - phase timing, buffering, cancels, combos;
  - dodge invulnerability;
  - cooldowns;
  - resource rule;
  - element bound at wind-up survives a stub swap;
  - replay determinism with action commands;
  - a new action added through data only.

iPad check (pass/fail):
- Five actions plus movement held at the same time with no dropped touches.
- Input-to-active-frame latency measured; this is the ADR 0004 revisit trigger.
