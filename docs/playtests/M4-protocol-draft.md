# M4 horde combat — pilot and playtest protocol (DRAFT, pending agreement)

**Status:**
- **Owner accepted this draft for the device pilot (2026-11-30). Not run yet.** No gameplay acceptance is claimed for M4.
- Per the [M4 spec](../milestones/M4-horde-slice.md#gameplay-acceptance) and [ADR 0009](../decisions/0009-gameplay-quality-gates.md), a small device pilot comes first. The owner and designer then agree directional criteria, tolerances, sample plan and protocol before formal review.
- Everything below is a proposal to start that conversation.

## Build and setup
- **Build:** release, `--dev` flavor, so the stub elements and Dummy/Pulse are available. Install with `scripts/build-ios.sh <udid> --dev`.
- **Device:** reference M1 iPad Pro, landscape.
- **Held constant:** arena `graybox`, the M3b player kit (Strike combo and held heavy, Control, Manipulate, Dodge, Ultimate), seed 42 (shown in the run log).
- **Touch practice:** 2–3 minutes in **Sandbox** (no enemies; Dummy available) before the first fixture.
- **Fixture and pressure:** chosen with the top bar. Launching with `--fixture=<name>` starts directly on a fixture.
- **Repeat, vary or stop:** after a clear or defeat, a neutral panel offers **Repeat**, **Change setup** or **Stop**. It has no timer, score, reward or prompt. Restart and Sandbox are always available.
- **Telemetry:** every run appends one line to `user://playtest_runs.txt`:
  - fixture, pressure, seed, outcome, duration;
  - kills and damage taken;
  - player actions, hits and hits-per-action max;
  - `multi_hit_actions` (actions that hit 3 or more enemies) and `multi_kill_actions` (actions credited with 3 or more defeats);
  - rusher lunges started and rusher hits on the player;
  - dodges;
  - max enemies within 60 units, max blocked directions of 8, max committed enemy attacks. These are sampled from the core after **every simulation tick** (bridge `run_stats`), not per frame.

  Pull it with `xcrun devicectl device copy from ... --source Documents/playtest_runs.txt`.

## Pilot (calibrate first)
1. One participant (the owner) plays each fixture once on default pressure in this order: Small swarm, Swarm rusher, Lanes, Dense. Then they replay any fixture they choose, as often as they like.
2. Observe and note:
   - first reactions to ordinary hits and multi-kills;
   - whether rusher lanes get noticed and dodged;
   - lane use in the Lanes fixture;
   - whether the Dense clear reads as a larger payoff;
   - control friction, confusion between threats and defeat rings, stress and fatigue.
3. Use the pilot to agree the following with the owner and designer:
   - directional criteria and tolerances for the 12 criteria below;
   - participant count and order;
   - which comparisons are material.

## Behaviour changes to re-feel (adopted ADR 0010; confirm the feel in play)
- **Attacker hitstop:** a Heavy strike and the Ultimate landing on several enemies now freeze the player once per action, not once per later hit. Compare the feel with the M3b session.
- **Crowd separation:** swarm bodies are spaced by two collision passes. Note whether crowds feel too stiff or too soft to push through.

## Formal session (proposal)
- **Counterbalancing:** run default and harder pressure on matched fixtures (Swarm rusher, Lanes), with the order alternated across sessions or participants.
- **Repeated clears:** at least two clears per fixture on default.
- **Recording:** keep direct observations separate from telemetry. Mark each issue as isolated or recurring, and record its conditions (fixture, pressure, moment).

| # | Criterion | Observe | Telemetry support |
| --- | --- | --- | --- |
| 1 | Ordinary attacks feel satisfying | Reactions to single strikes and combos; requests to change them | hits/action |
| 2 | Destroying multiple enemies is a satisfying sequence | Reactions to multi-kills and cluster clears | max hits/action, multi_hit_actions, multi_kill_actions |
| 3 | Rusher tells give readable reasons to dodge or reposition | Visible response to the lunge lane; near misses; hits "out of nowhere". Rushers no longer lunge at targets behind walls (PR #7 fix) | rusher lunges vs hits, dodges |
| 4 | Approach patterns create positional choices | Movement toward walls and lanes, grouping, flanking; "attacked from off-screen" moments (offscreen entries are not instrumented) | max near / enclosure |
| 5 | Dense crowd gives a visibly larger payoff | Dense versus Small swarm clears | max hits/action per fixture |
| 6 | Forgiving default is enjoyable and low stress | Self-report; defeats on default | outcome, damage taken |
| 7 | Extra pressure gives meaningful choices without excessive frustration | Harder versus default on matched fixtures | outcome, damage, committed max |
| 8 | Movement, aiming and escape stay responsive | Missed inputs, aim complaints, trapped moments | enclosure max, press→active HUD |
| 9 | Active threats are distinguishable from defeat effects | Reactions to grey defeat rings versus orange/red telegraphs | — |
| 10 | Encounters repeat quickly without rewards | Time from end panel to the next run | run timestamps |
| 11 | Unpressured choice to repeat, vary or stop | Which choice was made and why | run log sequence |
| 12 | Recurring control, readability, stress or fatigue issues recorded | Issue log with conditions | — |

## Comparisons (R4.1 / R04.1-D02)
| ID | Status | Notes |
| --- | --- | --- |
| E01 density and vulnerability | Ready | Small swarm versus Dense fixture, same kit, same default pressure. Swarm health is 4 (most actions kill in one hit). |
| E03 ordinary impact / perceived force | Ready (existing hitstop and knockback) | Survivor impulse mostly affects rushers, since the swarm dies in one hit. Reversible pack edits (`on_hit`) if needed. |
| E06 bounded concurrency and pressure | Ready | `default` versus `harder` profile on matched fixtures. |
| E02 decorative defeat cadence | Not run, deferred unless material | Current treatment: immediate grey ring at 0.35 s. |
| E04 grouped accents and audio | Not run, deferred unless material | Current audio is capped at 3 voices per frame, louder with more simultaneous hits. |
| E05 temporary aftermath | Not run, deferred unless material | — |
| E07 Arc/Circle coverage | Not run, deferred unless material | Uses the existing M3b geometry. |

## Results
_To be filled after the pilot. Record date, build, participants, protocol deviations, observations per criterion, outcomes (supported / inconclusive / missed), recurring issues, and follow-up._
