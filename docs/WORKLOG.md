# Worklog

Index only. One line per work item; details live in the linked doc.
Format: `- YYYY-MM-DD · M<n> · <title> — <status> → work/NNNN-slug.md`

Milestones: [M0](milestones/M0-repo-foundation.md) · [M1](milestones/M1-ipad-poc.md) · [M2](milestones/M2-core-sim.md) · [M3a](milestones/M3a-actors-data.md) · [M3b](milestones/M3b-actions-touch.md) · [M4](milestones/M4-horde-slice.md) · [M5](milestones/M5-elements-reactions.md) · [M6](milestones/M6-loadout.md) · [M6.5](milestones/M6.5-vertical-slice.md) · [M7](milestones/M7-hordes-full.md) · [M8](milestones/M8-companion.md) · [M9](milestones/M9-arena.md) · [M10a](milestones/M10a-waves-endless.md) · [M10b](milestones/M10b-economy-run-save.md) · [M11](milestones/M11-app-shell.md) — plan: [roadmap](roadmap.md) · design: [game design](game-design.md) · gates: [ADR 0009](decisions/0009-gameplay-quality-gates.md)

- 2026-11-29 · M0 · Repo scaffold, docs/worklog convention — done → [work/0001](work/0001-repo-scaffold.md)
- 2026-11-29 · M0 · Published public repo github.com/farhaniqbalta/ElementWeaver — done → [work/0001](work/0001-repo-scaffold.md)
- 2026-11-29 · M1 · Rust sim + gdext bridge + Godot PoC scene + iOS build scripts — done → [work/0002](work/0002-m1-ipad-poc.md)
- 2026-11-29 · M1 · iPad export + install + benchmark, gate passed — done → [work/0003](work/0003-m1-device-validation.md)
- 2026-11-29 · process · Mac-first testing, iPad at milestone checkpoints — done → [decisions/0003](decisions/0003-mac-first-testing.md)
- 2026-11-29 · M2 · Core sim: entities, grid, clock, commands, collisions, contract v1, replay, interpolation — done → [work/0004](work/0004-m2-core-sim.md)
- 2026-11-29 · M2 · External review fixes: renderer-free core contract, full-state hash, replay log test, grid stress, pinning + CI + smoke test, bench methodology — done → [work/0005](work/0005-m2-review-fixes.md)
- 2026-11-29 · M2 · PR #1 review P1 fixes: full-state hash (config, vacant generations, free list) + bench run-id verification — done → [work/0006](work/0006-pr1-review-p1-fixes.md)
- 2026-11-29 · plan · Milestone review (6 reviewers) + re-plan M3a–M11 + companion requirement — done → [reviews/2026-11-29](reviews/2026-11-29-milestone-review.md) · [ADR 0005](decisions/0005-replan-after-review.md) · [addendum 001](requirements-addendum-001-companion.md)
- 2026-11-29 · M3a · Actor-agnostic commands, teams + attribution, health/death, pack loader, stat modifiers, stub loadout, contract v2, debug commands — done → [work/0007](work/0007-m3a-actors-data.md)
- 2026-11-29 · M3a · PR #4 review fixes: dead-actor damage, bounded stats, broad-phase radius, compile-time debug feature, damage semantics — done → [work/0008](work/0008-pr4-review-fixes.md)
- 2026-11-29 · M3b · Data-defined actions/slots, buffer, cancels, combos, hold, dodge i-frames, meter, hybrid aim, contract v3, touch pad — implemented, iPad playtest pending → [work/0009](work/0009-m3b-actions-touch.md)
- 2026-11-29 · M3b · Game-design review: hybrid aim modes, continuity, gesture rules, core hitstop/knockback, presentation feedback, touch layout + switch prototype, contract v4, gameplay gate — done (iPad pending) → [work/0010](work/0010-m3b-design-review.md)
- 2026-11-29 · M3b · Closure review: manual aim overrides by default, intent-bounded tap assist, fast-strike limitation + research questions documented — done; iPad session pending → [work/0011](work/0011-m3b-closure.md)
- 2026-11-29 · M3b · iPad closure: production bench, latency p50 56.9 ms, touches, owner combat-feel gate pass — **M3b done** → [work/0011](work/0011-m3b-closure.md) · [playtest](playtests/M3b-2026-11-29.md)
- 2026-11-29 · plan · Game-design and roadmap reconciliation — ready for design review → [work/0012](work/0012-game-design-reconciliation.md)
- 2026-11-29 · M4 · Horde slice: maps, flow fields, AI/admission, spawner, fixtures, bench, presentation — implemented; device bench done; gameplay acceptance pending → [work/0013](work/0013-m4-horde-slice.md) · [ADR 0010](decisions/0010-horde-ai-navigation.md) · [bench/m4](bench/m4-horde.md) · [playtest protocol draft](playtests/M4-protocol-draft.md)
- 2026-11-29 · M4 · PR #7 engineering review corrections (admission reservations, clear-path attacks, encounter teardown, spawn validation, per-tick metrics, telemetry) + v1 device bench — done; gameplay acceptance pending → [work/0013](work/0013-m4-horde-slice.md#pr-7-engineering-review-reviewed-commit-4631550)
- 2026-11-30 · M4 · External engineering re-review approved (`75c2f8f`); owner adopted ADR 0010 + hitstop amendment + two collision passes; defeat flow provisional; pilot protocol accepted — gameplay pilot pending → [work/0013](work/0013-m4-horde-slice.md#final-engineering-review-and-owner-decisions-2026-11-30)
- 2026-11-30 · M4 · Pilot round 1 (owner: controls good, needs more enemies) + fixture tuning round 1 (denser + longer, pack data only) — re-pilot pending → [playtests/M4-pilot-2026-11-30](playtests/M4-pilot-2026-11-30.md)
- 2026-11-30 · M4 · Gameplay gate: owner-approved exception (experiment partial, experience inconclusive, balancing deferred) → [pilot record](playtests/M4-pilot-2026-11-30.md#m4-gameplay-gate-owner-approved-exception-2026-11-30)
- 2026-11-30 · M4 · Device capture of tuned designed Dense fixture (workload spec v2): 120 Hz, 0 frames >16.7 ms, tick p99 ≤0.93 ms — done → [bench/m4](bench/m4-horde.md#device-tuned-designed-dense-fixture-spec-v2-2026-11-30)
- 2026-11-30 · M4 · Closed: PR #7 merged; gameplay retest moved to the M6.5 gate (owner); R5.1 authorized next — **M4 done** → [work/0013](work/0013-m4-horde-slice.md) · [pilot](playtests/M4-pilot-2026-11-30.md)
- 2026-11-30 · R5.1 · Creative magic workshop (desk): shortlist, discovery route, owner questionnaire — done; owner/designer review pending → [work/0014](work/0014-r5.1-magic-workshop.md) · [results](research/R05.1-creative-magic-workshop.md)
- 2026-11-30 · R5.1 · Accepted: owner 1A–7A + designer refinements → decision register R51-D01–D07; M5 spec + M6.5 refs updated; M5 implementation plan drafted for review (not authorized) → [work/0014](work/0014-r5.1-magic-workshop.md) · [M5 plan](milestones/M5-implementation-plan.md)
- 2026-11-30 · M5 · Plan review questions answered (all A: separate phenomena store, mass stat, S1+S2 selection, positioned events, owner checkpoint) — awaiting implementation authorization → [M5 plan](milestones/M5-implementation-plan.md#7-review-questions-answered-by-the-owner-2026-11-30-all-a)
