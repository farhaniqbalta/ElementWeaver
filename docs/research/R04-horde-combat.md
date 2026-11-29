# R4 — Horde combat, enemies and encounter pacing

## 1. Executive summary

Start M4 with two melee archetypes that share chase and the M3b action system. The swarm gives the player a crowd worth clearing. A scarce rusher makes movement and Dodge matter through a readable approach, committed lane attack and recovery. Compare PR #6's proposed tank as a third data variant only after the two-role version is playable. The extra role earns its place if it changes who the player targets or where they move while early fights still feel quick.

Give enemies enough room to form readable packs, and give the player enough time to see threats, shape a crowd and enjoy the aftermath. Enemy count supplies scale. Spawn direction, open routes, attack overlap and warning time control pressure. Keep the designed encounter and hardware workload distinct. The authoritative M4 benchmark still records 300 and 500 active enemies, including concentrated crowd and churn cases.

## 2. Research questions

- Which densities, formations and role combinations create enjoyable destruction with readable threats?
- What makes a swarm, rusher, tank, ranged unit, spawner or boss change the player's decision?
- How can enemy reactions and stagger create variety with ordinary vulnerability and without default elemental resistance?
- What makes impact, defeat, priority and aftermath legible at scale? How should bosses preserve those cues?
- What encounter logic and shared AI can M4 prove without pulling in later projectile, reaction, acquisition or world features?
- Which playtests and benchmarks can falsify the proposed direction?

## 3. Applicable owner preferences and decisions

**OWNER-APPROVED.** R1-A01/A02/A03/A06 set continuous flow, a capable start, skill expressed through position/dodge/creativity and strong baseline feedback with spectacle peaks. R1-A04 rules out ordinary cast resource depletion, and R1-A08 requires reward-free replay testing. R2-D01–D04 support spatial magic, hybrid rules and interactive products. R2-D10 permits a narrow early environmental subset. The owner brief favors open arenas, frequent encounter variety, reactive behavior, satisfying horde destruction, readable bosses and avoiding default elemental resistance. [Owner vision](00-owner-vision.md) · [Approved baseline](00-approved-decisions.md).

**DOCUMENTED.** M4 on main requires shared multi-source flow fields, deterministic target selection, a simple spawner, bounded churn and early benchmarks. M7 holds the full 300-active enemy hardware gate. PR #6 proposes a separate designed encounter and three melee roles, with the final archetype set explicitly open. R3 proposes tuning pressure via warning time, overlap, escape lanes and setback, at a crowd size that preserves spectacle. [M4 on main](../milestones/M4-horde-slice.md) · [M7 on main](../milestones/M7-hordes-full.md) · [PR #6 M4](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/milestones/M4-horde-slice.md) · [R3 decisions](R03-relaxing-power-fantasy.md#17-recommended-decisions).

## 4. Methodology and limitations

Reviewed the authoritative M4/M7 plans, pinned M3b closure and snapshot contract, proposed M4 additions at PR #6 head, R1/R2 and the R3 draft. Opened developer documentation and published first-hand examination of brawler encounters, a technical chapter on flow fields, and a player discussion about spawn pressure. Compared worked examples by ordinary vulnerability, distinct decisions, readable damage state, safe movement, spawn pacing and systems cost.

**EVIDENCE** identifies research results, **DOCUMENTED** describes developer statements or implementation records, **OBSERVED** describes direct artifact inspection, **COMMUNITY** denotes individual first-hand reports, **INFERENCE** transfers a principle to Element Weaver, **HYPOTHESIS** proposes a testable claim, and **OWNER-APPROVED** identifies existing approvals. R4 performed no new device benchmark or playtest. Published maximum counts, game camera angles, controller affordances and group play differ across references. Treat prototype numbers below as starting values for comparisons.

## 5. Findings

**Density is more than count. DOCUMENTED → INFERENCE.** Alien Shooter's developer listing advertises many enemies on a map and a lower simultaneous on-screen count. Arrowhead's documented Helldivers 2 patch reduced heavily armored enemies on higher difficulties while spawning more smaller enemies, aiming to make crowd-clearing equipment more attractive. Track total active agents, visible agents, screen area occupied by bodies, enemies near the player and simultaneous threats separately. Larger tightly packed formations may be better casting opportunities and lower decision loads than fewer independent attacks from several directions. [S04-01](#s04-01) · [S04-02](#s04-02).

**Composition should create choices. DOCUMENTED → INFERENCE.** Diablo IV's developer describes weak groups making area attacks valuable and a melee screen affecting the angle from which a player can attack ranged units. Valve's common/special roles and Bungie's focus on predictable creature intent illustrate different ways to make a role recognizable. For Element Weaver, a role should change an action available to the same loadout: sweep a clump, dodge across a charge, interrupt a cast or relocate a field. [S04-03](#s04-03) · [S04-04](#s04-04) · [S04-05](#s04-05).

**The structure of attacks matters. OBSERVED → INFERENCE.** Tom Smith's timed brawler comparisons distinguish groups near and far from the player and note that overly passive groups can feel artificial. These were observations from gameplay with a controlled player strategy, without access to the games' underlying AI. Use simple chase behavior and position to make queued enemies visibly part of the fight, while reserving a bounded number of damaging commitments. Test simultaneous valid dodge routes at the point of contact. [S04-06](#s04-06).

**Stagger adds a reason to hit. DOCUMENTED → HYPOTHESIS.** PR #6 proposes a damage threshold to stagger and interrupt windup. Try a short, visibly interruptible windup first. Compare damage-threshold poise with an action's existing knockback or contact strength plus a fixed interruptible phase, using comparable time-to-kill. Ordinary damage stays available across elements. The player should see whether a hit moved the enemy, ended its threat or simply did damage. [PR #6 M4](https://github.com/farhaniqbalta/ElementWeaver/blob/54165e28374636d728c29f8b3cb9686acaa47500/docs/milestones/M4-horde-slice.md) · [S04-07](#s04-07).

**Warnings predict an action, confirmations explain the outcome. DOCUMENTED → INFERENCE.** Blizzard documents matching animated damage regions to effects and prioritizing cues by gameplay relevance. PlayStation's combat guide differentiates warning classes by the response each requires. Use shape, direction, motion and optional audio, with distinct defeated and staggered states. Align telegraph footprint, wall collisions and effect timing with the actual core action. [S04-07](#s04-07) · [S04-08](#s04-08).

**Breathing room can coexist with active combat. DOCUMENTED → INFERENCE.** Valve describes intensity peaks and relaxation through population frequency. R3's evidence distinguishes affect and interest, and identifies combat removal in one low-challenge condition as a confound. Use entry, commitment, payoff and release beats with playable movement and optional follow-up in the release. Reuse encounter rules across stable seeds before considering performance-based adaptation. [Valve pacing, S03-14](R03-relaxing-power-fantasy.md#s03-14) · [Challenge study, S03-03](R03-relaxing-power-fantasy.md#s03-03).

## 6. Comparative game analysis

| Game | Mechanism and relevance | Transfer limits |
| --- | --- | --- |
| Alien Shooter | Top-down swarm combat with large map population and visible crowd destruction. Preserve readable aftermath of a concentrated sweep. [S04-01](#s04-01) | The developer's screen counts establish a reference point, with no direct equivalent for our viewport, camera and threat patterns. |
| Diablo IV | Families and specialist roles alter targeting and spell placement. Match presentation to when and where damage is active. [S04-03](#s04-03) · [S04-07](#s04-07) | Published design intent. Element Weaver needs no gear or mandatory element match to defeat normal enemies. |
| Left 4 Dead | A common horde provides mass while specials alter positions and attention. Population pacing creates peaks and room to recover. [S04-04](#s04-04) · [S03-14](R03-relaxing-power-fantasy.md#s03-14) | Co-op game mechanics that take control away from one player do not transfer directly to solo action. |
| Helldivers 2 | More small targets can support a broader effective kit. Unclear nearby spawning can make positional decisions feel futile. [S04-02](#s04-02) · [S04-09](#s04-09) | Co-op equipment and penetration systems are distinct. Update and reactions are version-specific. |
| Hades | Early access patch changed boss phases and added encounter variants through Extreme Measures. Use signature actions and phase changes that alter the arena or approach. [S04-10](#s04-10) | Phase gates can consume exceptional burst damage. Preserve visible credit and carry meaningful outcomes through the transitions where possible. |

## 7. Successful patterns

| Candidate pattern | Concrete use |
| --- | --- |
| **INFERENCE.** Vulnerable bulk and scarce pressure | A mass approach gives Strike an immediate result. One visibly different rusher commits through the group and opens a lane on recovery. |
| **INFERENCE.** Tactical variation from geometry | In one beat catch a cluster. In the next, move diagonally to bring two streams into the same line. Follow with a chosen retreat or optional priority target. |
| **INFERENCE.** Reaction visible before optimization | Shove a swarm front so other enemies re-route around it. Later a ranged unit takes a short sidestep when an area is visibly hazardous. Enemies still receive applicable damage and status. |
| **INFERENCE.** Priority has a visible consequence | A later destructible nest emits paced reinforcements with a preview. Destroying it ends emissions and makes a visible opening. Ordinary casting and movement also suffice to manage the group on the default route. |
| **INFERENCE.** Same gameplay event, bounded presentation | Damage confirms contact, stagger clears the windup marker, defeat clears the threat immediately. Cosmetic remnants fade independently. At mass defeat, preserve direction, leading edge and last residual threat while grouping ordinary sound and debris. |

## 8. Failure modes and complaints

| Failure mode | Signal and candidate correction |
| --- | --- |
| Surprise reinforcement from behind | **COMMUNITY.** Helldivers players reported close patrol spawns, sudden flanks and missing downtime. Author spawn positions away from an immediate escape corridor, and warn before enemies can commit. When safe spawn conditions fail, use a bounded fallback defined in encounter data. [S04-09](#s04-09) |
| Waiting enemies look frozen | **OBSERVED.** Smith reports artificial-looking waits in several games. Show intent through approach, movement around other enemies or brief visible repositioning. Verify the swarm remains satisfying to shape while dangerous commitments are staggered. [S04-06](#s04-06) |
| Tank holds up every wave | **HYPOTHESIS.** A high-HP role that simply trails the horde adds repeated taps. Compare similar total durability with and without a recognizable shove or interrupt opening. Omit the role from M4 if targeting priorities stay the same. |
| Permanent stunlock or ambiguous cancel | **HYPOTHESIS.** Frequent light hits repeatedly end actions or animations obscure a live hitbox. Make cancellation conditional on a short window and visible outcome, and test deterministic simultaneous hit/defeat ordering. |
| Impressive defeat hides the live threat | **HYPOTHESIS.** A crowd clear fills the screen while the rusher's hazard is still active. Preserve its footprint and cue hierarchy under full and reduced VFX. Remove dead hitboxes and collisions according to authoritative state. |
| Difficulty becomes a single demanded loadout | **INFERENCE.** Composition that forces a special damage class shrinks the useful kit. Arrowhead's stated armor/mass change illustrates the pressure created by mandatory counters. Use positional and timing advantages with ordinary vulnerability. [S04-02](#s04-02) |

## 9. Alternatives

| Alternative | Fit and cost |
| --- | --- |
| Swarm only | Useful first benchmark and destruction control. Cannot demonstrate a distinct dodge/timing threat. |
| Swarm + rusher | Smallest representative default. Reuses shared chase, melee actions and lunge. Supports readable variety via layouts and timing. |
| Swarm + rusher + tank | PR #6 candidate. Worth retaining if heavy displacement or interruption changes an observable decision at acceptable time-to-kill. Adds silhouette, behavior tuning, role mix and readability testing. |
| Swarm + ranged, shield or spawner | More distinct positional decisions, but pulls in projectile, shielding or destructible emission dependencies. Later experiments can isolate these roles. |
| Fewer enemies with richer per-agent AI | Can produce intricate small fights. Replaces an M4 goal and shifts the cost toward more AI and more simultaneous cues. |
| Authored beats or adaptive director | Authored/seeded beats reuse small primitives and make pairwise tests possible. Dynamic pacing may help larger mode coverage if repeated experience shows a gap and the replay/validation costs are justified. |

## 10. Trade-offs

- **Crowd volume and usable space.** Tune wide approaches and at least one usable escape lane even at the densest intended playtest beat. Too much constant avoidance makes casting feel secondary. Too little physical response makes enemies feel weightless.
- **Warning and discovery.** Give dangerous attacks explicit boundaries and timing. Leave elemental interaction recipes hidden. The player can read the risk while discovering their tools.
- **Simple AI and believable swarms.** Shared path directions are efficient. Spread spawn locations and timings first. Consider bounded local separation only if pile-ups or stationary queues obscure targets or prevent movement.
- **HP and positional identity.** Low HP supports repeatable visible clears. A little extra durability can leave time to read a role, while the behavior needs to supply the reason to respond differently.
- **Boss scale and legibility.** Use a large silhouette and one dominant threat at a time in the introduction. Give active hazards room during phase and defeat effects. Keep adds staggered with the main attack and preserve credit for strong reactions.

## 11. Recommended direction

Author two short M4 encounters using the same archetypes and avoid fixed absolute density goals until they are tested on iPad. In an illustrative low-density comparison, try a visible sweepable pack of roughly 12–20 with one rusher. In a denser sample, try 25–45 visible in two lanes. Hold the number of near-simultaneous actions constant initially, then vary overlap with the pool fixed. These are candidate ranges for comparing a display and spell footprint, with 300/500 reserved for hardware workloads.

Build the first encounter as a single broad approach with an adjacent escape flank. Build the second as two offset approach lanes using the same map with a short recovery window between commitments. The default rusher warns, commits to a direction and recovers. Let ordinary damage clear both roles. Use stagger as a readable control outcome for selected windups and demonstrate that Dodge and repositioning remain viable. Try the tank only as a third variant if it changes where players cast or who they prioritize. Shields, ranged attacks, more elaborate spawners and elemental carriers enter later at their relevant dependency milestones.

## 12. Concrete gameplay scenarios

| Beat | Example and intended decision |
| --- | --- |
| M4 — broad sweep | A front pack funnels into an open square. A well-placed Strike scatters or defeats several, briefly revealing the rusher. The rusher warns its line. The player can move around it or interrupt in a tested window, then cast into the next group. |
| M4 — side lane and regroup | A second lane releases after the first. The player can cross a safe side to stack the two approach angles or cast into groups independently. A reset repeats the geometry for comparison. |
| M4 — third-role comparison | One sturdy melee unit replaces part of the pack. Its slow readable windup exposes a displacement opportunity. If players simply attack it for longer and report a stall, return to two roles for the milestone. |
| M5/M7+ — reactive opportunity | A persistent field can shape a crowd toward an alternate route. A later priority emitter is visibly preparing another group and can be destroyed with any ordinary element. The player chooses between cutting off the next group and using the existing crowd to set up a larger reaction. |
| Later boss — spectacular yet readable | A large sentinel cues a slab sweep with a visible safe wedge, then recovers. A distinct second phase adds a slow wave of small enemies during the recovery. A successful interaction can clear the adds and meaningfully affect the sentinel. The defeat effect follows core death and lets live threats stay readable. |

## 13. Architectural implications

- **Reuse the authoritative core.** Keep player, AI and companions on the same M3b action path. Define archetypes and action data in validated packs. Read windup, execution and recovery from authoritative state. PR #5 snapshot v4 records action phase, aim, damage, death and action-ended interruption. Encode a new semantic event only where the existing contract cannot distinguish a meaningful outcome, such as a future non-damaging blocked hit. [M3b snapshot contract](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/contracts/snapshot-v4.md).
- **Share navigation and bound local work.** Use the planned per-goal-set/movement-class field, map walkability, reusable query scratch and deterministic retarget cooldown. Measure whole-field rebuild cost before incremental updates. Use deterministic tie-breaking, bounded spawn and action admission, and a concentrated collision workload. Per-enemy path searches, distant scans and heavy sensing are unnecessary for the initial roles. [M4 on main](../milestones/M4-horde-slice.md) · [S04-11](#s04-11).
- **Schedule danger at the encounter level.** Consider near-player action admission when the same threats would otherwise overlap. Reserve on windup and release deterministically at ending, cancel or death. Capacity, pending waves and absence of a valid spawn point need explicit settlement, including accessible alternatives where designed. Replay seed, map/pack version, admitted actions and relevant deterministic inputs. Confirm boundary retargeting, blocked spawns, hit ordering and liveness in headless tests.
- **Keep presentation bounded.** Aggregate disposable hits, audio, aftermath and some corpses. Keep important cues, active hit regions and death state tied to authoritative events and generation-safe identities. Batch crowd visuals. Evaluate health-bar overlay, buffer fill, VFX and GPU overdraw independently. [M3b closure](https://github.com/farhaniqbalta/ElementWeaver/blob/ed43cde66e4708c4820d9276195ca8ff855ef646/docs/work/0011-m3b-closure.md) · [M7 on main](../milestones/M7-hordes-full.md).

## 14. Milestone implications

| Milestone | Proposed scope and evidence |
| --- | --- |
| M4 — Early benchmark and horde slice | Preserve all technical exit requirements. Add two shared melee roles, two short authored patterns, simple deterministic attack admission where needed, ordinary-hit/defeat feedback, one interrupt comparison and deterministic local reset. Keep the third role optional pending the comparison. Run a separate 300/500 benchmark, with concentrated crowd, spawner churn, frame p50/p99/max, simulation tick p99 and debug overlay cost. |
| M5/M6 | Rerun the packed crowd test with real displacement/forces. Confirm ordinary and creative approaches, no resistance requirement, observable reaction reuse, and a carrier encounter once acquisition/swap exists. |
| M6.5 | Show that players read pressure, deliberately create crowd-clearing outcomes, move comfortably and choose to replay without progression. A boss or third melee unit is optional unless the slice's validated learning questions require it. |
| M7/M9 onward | Use project-planned ranged behavior, dynamic obstacles, hazard cost layers and destructible spawners when dependencies land. Preserve the M7 300-active release gate at frame p99 ≤16.7 ms, ≤1% over budget and sim p99 ≤4 ms, plus 30-minute memory and thermal checks, 500-enemy characterization and production renderer re-gate. Boss scope follows readable combat evidence and design approval. [M7 gate](../milestones/M7-hordes-full.md) |

## 15. Proposed gameplay experiments

| ID | Variant and controls | Signals and confounds |
| --- | --- | --- |
| R04-E01 density/pressure | Cross visible crowd size with attack overlap at common arena, role mix, stats, spell and visual settings. Use matching seeds per condition. | Record visible/nearby population, simultaneous dangerous commitments, evasion, perceived power, stress and fairness. A larger crowd may constrain space even at equal attack concurrency. |
| R04-E02 roles | Swarm only for baseline, swarm + rusher, then add the tank while replacing part of the swarm. Match estimated time-to-kill and display salience as far as possible. | A third role earns scope if casual players distinguish it and intentionally change target, cast or position without a sustained increase in stalled clear time or confusion. Color alone and novelty can bias role recognition. |
| R04-E03 stagger/defeat | Same enemy, attack and HP. Compare cosmetic response to interruptible windup, then fixed impact-triggered interruption vs damage-threshold poise if a real trade-off remains. Separately compare immediate vs brief directional cosmetic aftermath. | Count cancellations, missed warnings, repeat-stun chains, time-to-next meaningful input and correct identification of live threats. Hold damage and gameplay death timing constant in feedback comparisons. |
| R04-E04 encounter rhythm | Match total enemies, cumulative threat and map. Compare a continuous stream, staggered lanes and a recovery window. Then reuse the latter with a predictable priority spawn at the appropriate milestone. | Ask whether players can predict space and timing and find different approaches. Log pursuit patterns, optional retries and stopping reasons. A longer safe window may lower action exposure. |
| R04-E05 benchmark | Replay scripted action against 300 then 500 active agents, in dispersed, packed and high-churn runs. Compare debug overlay off/on without altering simulation. Rerun on M1 iPad after dependencies and renderer changes. | Record exact active/moving/attack-capable count, arena, actions, tick/frame percentiles, bridge/render cost, live cap, rebuild and local-query cost. Later record sustained memory and thermal state. Use workload and hardware conditions to interpret any improvement. |

Recruit casual iPad players for formative observation. Require same seed and comparable capability access for matched tests. Have players point out the active threat, describe the result of their cast and select a restart or exit. The M6.5 approved replay check uses the R3 protocol, including optional delayed return. [R3 experiments](R03-relaxing-power-fantasy.md#15-experiments).

## 16. Dependencies and cross-session considerations

R3 defines the default pressure and replay hypotheses. R5 supplies distinct action footprints, interruption semantics and spatial interactions. R6 defines any carrier/drop behavior, with base encounters and optional pressure still useful on their own. R7 measures local-aim and hand burden under overlap. R8 depends on varied lane geometry, declared pressure profiles and bounded wave progression. R9 provides environment sources and obstacle readability. R10 needs multiple allied attraction goals and explicit attention/attribution for companion actions. R11 owns detailed feedback priorities and renderer feasibility. [R3 dependencies](R03-relaxing-power-fantasy.md#16-dependencies).

## 17. Recommended decisions

| ID / status | Direction and rationale | Alternatives and evidence | Confidence, dependencies, impact and approval |
| --- | --- | --- | --- |
| R04-D01 · ADOPT RECOMMENDED | Maintain separate designed encounters and hardware workloads. Vary density and danger independently so the power fantasy and capacity both get a valid test. | Single scalable wave. S04-01/02, S03-03/14 and main M4/M7. | High on separation, medium on tuning. M4/R8/R11. Adds encounter fixtures and keeps the established bench. Owner review of design scope pending. |
| R04-D02 · PROTOTYPE AND COMPARE | Start with data-defined swarm and rusher. Add the proposed tank only if the third distinct response survives a matched comparison. | Swarm only or three from the outset. S04-03/04/06, PR #6. | Medium. M4, R5/R7. Preserves shared chase/melee. Owner approval of the final set pending. |
| R04-D03 · PROTOTYPE AND COMPARE | Compare readable, limited windup interruption and visible defeat with alternative poise behavior. Keep ordinary elemental vulnerability and test dangerous cue visibility under crowd clears. | Cosmetic reaction only, universal interruption or HP-heavy durable enemies. S04-02/06/07/08, R1-A03/A06, PR #6. | Medium. M4→M5/R11. May add a narrow authoritative outcome and data tuning. Owner/design validation pending. |
| R04-D04 · PROVISIONAL | Use planned shared fields, bounded local attack/spawn admission and authored seeded pacing initially. Expand only from observed need. | Per-agent pathing, director or richer AI from M4. S04-05/06/11, S03-14, main M4. | High for shared field fit, medium for admission model. R8/R9/R10 and M4→M7. Preserves replay and performance scope. Owner/design review of additions pending. |
| R04-D05 · DEFER | Add production ranged/priority roles, destructible nests and readable boss phases once lower-cost roles prove the base loop and supporting primitives exist. | Earlier specialized archetypes or a boss as the M6.5 showcase. S04-03/04/07/10, main M7. | Medium. M5–M9/R5/R6/R9/R11. Keeps M4 small while leaving clear architecture hooks. Later content scope pending approval. |

## 18. Remaining uncertainties

- Which visible and local densities let a casual iPad player sweep a crowd and identify the next credible danger?
- Does the tank change positional play enough to justify the role? Which interruption rule is predictable across light strikes, heavy impacts and simultaneous hits?
- Can budgeted attacking remain believable as the player runs past queued enemies, especially where a companion adds another target?
- How much persistent aftermath communicates impact on real art and device thermal limits?
- Can a boss carry spectacle and a clear safe route under the same presentation vocabulary, including low-effect settings?
- Full horde workload data and casual-player outcomes remain to be measured.

## 19. Questions requiring owner approval

1. May M4 use swarm and rusher as the base set, with the tank contingent on the comparison?
2. Should the M6.5 designed encounter include a boss preview if the basic horde and interaction gates are already met, or reserve that scope for later?
3. After a successful interruption, should the design favor immediate opportunity to clear the group or a longer vulnerable window to prepare magic, subject to the prototype results?

## 20. References and verified source links

Accessed 2026-11-29. Reused source IDs remain in their original reports. [R3 sources](R03-relaxing-power-fantasy.md#20-references).

| ID | Title, author, publication | Category and sessions | Verified claims and limitations |
| --- | --- | --- | --- |
| <a id="s04-01"></a>S04-01 | Alien Shooter on Steam. Sigma Team Inc., game release 2003-09-15, listing maintained. | DOCUMENTED · R4 | Opened developer listing. Advertised map and simultaneous screen counts. Publisher description without comparison or measured gameplay outcome. [Store page](https://store.steampowered.com/app/33100/Alien_Shooter/) |
| <a id="s04-02"></a>S04-02 | Patch 01.000.400. Arrowhead Game Studios, 2024-06-13 original release. | DOCUMENTED · R4, R8 | Opened official patch. Describes shift from armored enemies to smaller hordes and intended gear diversity. Version and multiplayer context. [Patch notes](https://arrowhead.zendesk.com/hc/en-us/articles/14444588747676-PATCH-01-000-400) |
| <a id="s04-03"></a>S04-03 | Diablo IV Quarterly Update, February 2020. Blizzard Entertainment, 2020-02. | DOCUMENTED · R4 | Opened developer update. Distinct archetypes and melee/ranged positioning example. Pre-release design intent. [Update](https://news.blizzard.com/en-gb/article/23308274/diablo-iv-quarterly-updatefebruary-2020) |
| <a id="s04-04"></a>S04-04 | From Counter-Strike to Left 4 Dead: Creating Replayable Cooperative Experiences. Michael Booth, Valve, GDC 2009. | DOCUMENTED · R4, R8 | Opened original developer slides. Common and special enemy roles create changing team demands. Co-op horror. [Presentation](https://cdn.akamai.steamstatic.com/apps/valve/2009/GDC2009_ReplayableCooperativeGameDesign_Left4Dead.pdf) |
| <a id="s04-05"></a>S04-05 | Handling Complexity in the Halo 2 AI. Damian Isla, 2005-03-11. | DOCUMENTED · R4 | Opened original developer proceeding. Predictable readable intent, authoring and computational complexity. Different genre and AI architecture. [Proceeding](https://www.gamedeveloper.com/programming/gdc-2005-proceeding-handling-complexity-in-the-i-halo-2-i-ai) |
| <a id="s04-06"></a>S04-06 | Intelligent Brawling. Tom Smith, 2009-02-19 web publication. | OBSERVED · R4 | Opened first-hand timed comparisons of near/far enemies, waits, attack rates and positioning across brawlers. Author observation and inference, without AI source access. [Article](https://www.gamedeveloper.com/design/intelligent-brawling) |
| <a id="s04-07"></a>S04-07 | Diablo IV Quarterly Update, December 2021. Blizzard Entertainment, combat VFX section by Daniel Briggs, 2021-12. | DOCUMENTED · R4, R11 | Opened developer update. Animated hit areas, timing alignment and composition priorities for telegraphs and feedback. Development account. [Update](https://news.blizzard.com/en-gb/article/23746639/diablo-iv-quarterly-updatedecember-2021) |
| <a id="s04-08"></a>S04-08 | Fight Like a God: A Combat Guide for God of War Ragnarök. PlayStation, undated. | DOCUMENTED · R4, R11 | Opened official combat guide. Different cues predict dodge, parry or interrupt responses. Camera, mechanics and platform differ. [Guide](https://www.playstation.com/en-us/games/god-of-war-ragnarok/god-of-war-combat-refresher-course/) |
| <a id="s04-09"></a>S04-09 | Arrowhead Please Fix Patrol Spawns or Explain Why. Player discussion on r/Helldivers, 2024-08. | COMMUNITY · R4, R8 | Opened original thread. First-hand reports of close spawns, surprise flanks and missing downtime. Self-selected and patch-specific, with unclear prevalence or cause. [Discussion](https://www.reddit.com/r/Helldivers/comments/1eosd56/arrowhead_please_fix_patrol_spawns_or_explain_why/) |
| <a id="s04-10"></a>S04-10 | Hades: The Welcome to Hell Update Patch Notes. Supergiant Games, 2019-12-03 and follow-up patches. | DOCUMENTED · R4 | Opened official dated update. Early-access changes to boss phases and Extreme Measures variants. Historical tuning example. [Patch notes](https://www.supergiantgames.com/blog/hades-welcome-to-hell-update-patch-notes/) |
| <a id="s04-11"></a>S04-11 | Crowd Pathfinding and Steering Using Flow Field Tiles. Elijah Emerson, Game AI Pro, 2013. | DOCUMENTED · R4 | Opened developer chapter. Shared directions and cost integration, with detailed scaling for an RTS. Supports shared planning as a precedent with no benchmark transfer to iPad. [Chapter](https://www.gameaipro.com/GameAIPro/GameAIPro_Chapter23_Crowd_Pathfinding_and_Steering_Using_Flow_Field_Tiles.pdf) |
