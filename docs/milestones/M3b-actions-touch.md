# M3b — Actions, combos & touch — IMPLEMENTED (iPad check pending)
Revised for the game-design review: aim modes, gesture rules, combat feedback, touch ergonomics and a gameplay gate. Rules: [ADR 0007](../decisions/0007-input-action-semantics.md). Feedback ownership: [ADR 0008](../decisions/0008-combat-feedback-ownership.md).

## Scope
- Data-defined slots and actions: phases, hitboxes, movement and lunge, cancels, combos, hold, invulnerability, cooldown, meter, **aim mode**, **on_hit** (core-owned hitstop and knockback).
- Hybrid aim: tap assisted, drag manual (override), target continuity in combos, dodge along movement, point targeting for Control/Manipulate, no assist-driven repositioning.
- Gesture rules: Strike and Dodge fire on press (no delay) with drag re-aim during windup; skills fire on release.
- Combat-feedback foundation (presentation): flash, sound, camera impulse, trails, telegraphs, targeting indicator. Placeholder assets.
- Touch ergonomics: frequency-based layout, element-switch prototype (`SelectElement` on the stub loadout). Rare actions such as dropping elements stay off the primary screen.
- Contract v4; input cleared on pause/resume.

## Engineering exit (automated)
Tests for phases, buffering, cancels, combos, hold, invulnerability, cooldowns, meter, element binding, replay with action input, data-only actions, aim modes, continuity, windup-only re-aim, preview = actual, hitstop and knockback (frozen, then pushed, deterministic, input kept), switch prototype. All listed in work/0009 and work/0010.

## iPad check (pass/fail)
- Five actions plus movement held at the same time, with no dropped touches (`touches 6`).
- Press→active latency measured (the ADR 0004 revisit trigger).
- Production benchmark: no regression.

## Gameplay gate: combat feel (qualitative owner/designer playtest on the iPad)
- Movement and dodging feel responsive.
- Basic attacks feel satisfying with placeholder graphics.
- Aiming behaves predictably.
- Combo transitions feel natural.
- Touch controls don't create unnecessary friction, including switching between the two prototype elements mid-combo.

These complement the automated tests and don't replace them. Findings feed the tunables listed in ADR 0007.
