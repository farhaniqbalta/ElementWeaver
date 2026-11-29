# M4 — Horde combat slice

**Status:** Implemented on branch `m4-horde-slice` (PR #7); external engineering review approved at `75c2f8f` ([work/0013](../work/0013-m4-horde-slice.md)). The owner adopted ADR 0010 on 2026-11-30. **Gameplay gate:** an owner-approved exception (2026-11-30). The experiment is partial (one pilot), the intended experience inconclusive, and balancing deferred; see the [pilot record](../playtests/M4-pilot-2026-11-30.md#m4-gameplay-gate-owner-approved-exception-2026-11-30). Gameplay acceptance is **pending** the device pilot and formal playtest. M3b is complete and merged through PR #5. Its action, input and feedback foundations are dependencies. [M3b closure](../work/0011-m3b-closure.md) · [Gameplay pack v3](../contracts/gameplay-pack-v3.md) · [Snapshot v5](../contracts/snapshot-v5.md)

## Objective and approved scope

Prove that a capable player can enjoy repeated ordinary hits and visibly larger crowd clears in readable, forgiving combat. Establish an attack-capable horde performance baseline on the reference M1 iPad Pro.

- Use one open graybox with two data-defined melee roles that share M3b actions and controller-agnostic commands. The fragile swarm pursues the player and forms vulnerable clusters. The scarce rusher has a directional windup, committed lunge and clear recovery.
- Use two reusable approach patterns. Start with a broad front and a multi-lane or staggered approach that creates another casting angle and preserves an escape route.
- Use one forgiving default pressure profile, one optional harder comparison and a dense vulnerable spectacle variant within the default pressure envelope. Author spawn schedules, attack overlap, warnings, recovery and escape space independently of population. Check realized pressure from body blocking, enclosure and offscreen entries as well as attack concurrency.
- Reuse existing Strike, Control, Manipulate, Dodge and Ultimate, including M3b timing, intent-bounded aim and dodge escape. Reuse Circle and Arc contact geometry, core hitstop, survivor impulse, semantic damage/death/despawn events and batched snapshots. Use clear placeholder warnings, contact, displacement and defeat cues. Refine feedback narrowly where needed. [Input and action semantics](../decisions/0007-input-action-semantics.md) · [Combat feedback ownership](../decisions/0008-combat-feedback-ownership.md)

## Encounter fixtures

All four are setups in the same arena using the same encounter primitives. Tune population by attack footprint, visible density, threat readability, usable escape space and measured device performance. The 300- and 500-enemy counts belong to the engineering workloads.

| Fixture | Player-facing question | Comparison control |
| --- | --- | --- |
| Small swarm | Does an ordinary hit feel decisive and can the player see the space it opens? | Use the same actions and contact cues as the dense fixture. |
| Swarm with rusher | Does the rusher give a readable reason to dodge or reposition and use its recovery? | Keep the rusher scarce and observable. |
| Multiple approach lanes | Can the player use movement and cast angle to group or clear enemies? | Reuse the two approach patterns and maintain a usable exit. |
| Dense vulnerable horde | Does one well-placed cast clear a conspicuously larger area while urgent cues and controls stay usable? | Match default attack admission, cue timing, swarm vulnerability and large pressure events as closely as practicable. Measure actual overlap and body blocking. |

## Engineering requirements

- Validate versioned map JSON in the gameplay pack. Define world dimensions, static AABB and circle colliders, spawn points and source placements, and derive cell walkability. Arena dimensions and movement collision come from map data. The viewport and camera map onto that world and the viewport-driven `setup(size)` path is retired. Source placement data prepares later work.
- Share a multi-source flow field per goal set and movement class toward the nearest eligible opposing target, initially the player and later also allied companions when present. Define stable resolution of goal and actor ties and a retarget cooldown. Start with full rebuilds on change and measure their cost.
- Use bounded deterministic spawning and attack admission with a live-entity cap under churn. Keep warning, commitment and recovery observable. Reuse scratch storage for `World::query_radius` to avoid per-call allocation.
- Provide a headless `--bench horde` scene and debug views for navigation and spawning. Write the versioned workload spec v0 in `docs/bench/horde-workload.md` at implementation. Cover arena, enemy mix, replayed player inputs, attacks and spawn/despawn churn.
- Keep lethally hit actors immediately defeated and remove their live threat, targeting and hitboxes at the authoritative death tick. Any decorative death wave, lethal motion or aftermath uses bounded noninteractive presentation from the same event history. Use cached generation-safe transforms, with a simple fallback for spawn/death between render frames. Review compact event position/tick context only if the existing data demonstrably limits required cues.
- Test map validation and obstacle collision, multi-goal routing with stable ties, deterministic field rebuild after obstacle changes, target selection and retargeting, cap/admission under churn, concentrated-crowd collisions and replay hashes for the same input. Exercise dense same-tick defeats and verify the timing and independence of optional decorative feedback.

## Physical-device characterization

Run release builds on the M1 iPad Pro. Script the attack-capable 300-enemy workload, a separate 500-enemy stress run and a concentrated-crowd case with most actors in a small radius. Repeat the concentrated case with the real M5 force primitive when available. Capture the designed dense encounter separately to expose defeat bursts and measure readability with live rushers.

Record build and run ID, device and OS, screen Hz, renderer and quality settings, overlay state, workload and seed, timings and relevant thermal conditions. Report frame p50/p99/max and budget misses, sim tick p99, field rebuild cost, bridge capture/copies, event counts and bursts, and presentation cost including queues and audio where relevant. Profile health bars at 300 and 500, including full snapshot reads and the GDScript loop. Bound their cost or explicitly exclude them from the benchmark after measuring it. Document results and bottlenecks in `docs/bench/` and rerun the M4 benchmark at every later milestone.

These are early characterization results. The [sustained M7 gate](M7-hordes-full.md) uses representative combat and retains its independent numeric thresholds. The [M3b release benchmark](../bench/m3b-actions.md) used short bouncer runs without actions or feedback.

## Gameplay acceptance

Run a small device pilot, then agree the directional criteria, tolerances, sample plan and protocol with the owner and designer before formal review. Hold arena, kit and equivalent seeds constant where possible, provide touch practice, counterbalance comparison order and observe repeated clears. Record direct observations plus outcomes for each criterion and distinguish isolated issues from recurring ones.

1. Ordinary attacks feel satisfying.
2. Destroying multiple enemies produces a satisfying sequence.
3. Rusher tells give readable reasons to dodge or reposition.
4. Approach patterns create meaningful positional choices.
5. A dense crowd yields a visibly larger destructive payoff.
6. The forgiving default is enjoyable and low stress.
7. Extra pressure produces meaningful choices without excessive frustration.
8. Movement, aiming and escape remain responsive.
9. Players distinguish active threats from defeat effects.
10. Players can quickly repeat encounters without progression rewards.
11. Players have an unpressured choice to voluntarily repeat, vary the setup or stop.
12. Recurring control, readability, stress and fatigue issues are recorded with their conditions.

Prioritize density and vulnerability (R041-E01), ordinary impact and perceived force (R041-E03 where survivor impulse is useful), bounded concurrency and pressure (R041-E06), dense-destruction readability and unprompted replay. Check realized hit counts, near-missed warnings, blocked routes, active commitments, follow-up reach and why players continue or stop. If a material question remains, compare decorative defeat cadence (E02), grouped accents or audio (E04), temporary aftermath (E05) or existing Arc/Circle coverage (E07). Use reversible fixture and parameter changes. Record which comparisons were skipped or deferred and why. [R4.1 experiment IDs and controls](../research/R04.1-mass-destruction.md#formative-experiments)

## Boundaries and exit

**Excluded:** elemental reactions and genuine gameplay cascades, broad new crowd forces, advanced airborne physics, physical debris, interactive corpses, ragdolls, production art and VFX, the full roster, bosses and progression economy. A Tank and general poise system carry no M4 requirement.

**Open tuning:** counts, layout and timing within the two patterns, health, damage, impulse, cue treatment, telegraph and recovery windows and aggression limits. Test narrowly scoped windup interruption only if the existing hit response leaves a documented gameplay problem. Bring a third-role proposal to design review only if evidence shows insufficient tactical contrast after tuning the two roles and approach patterns. Document the missing choice and test the smallest candidate against a matched fixture before any scope expansion.

**Stop for review** if evidence shows an unresolved scope or architecture change, recurring control/threat/escape failures, weak ordinary impact or dense payoff after focused tuning, or release measurements that undermine a viable M7 path. Record the original gate result, findings, rework and retest conditions through the gameplay gate process. The required exit packet includes automated and replay results, workload spec and raw device profiles, playtest setup and observations in `docs/playtests/`, skipped comparison rationale and unresolved issues. Supply M4 validation as the input to R5.1 before M5 implementation. [Gameplay quality gates](../decisions/0009-gameplay-quality-gates.md) · [R5.1 brief](../research/followups/R05.1-creative-magic-workshop.md)
