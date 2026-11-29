# M7 — Full horde combat

Depends on the [M6.5 gameplay gate](M6.5-vertical-slice.md) and its documented outcome. Build encounter variety through mix, approach geometry, timing, behaviour and rest beats. Maintain vulnerable crowds, readable threats and usable escape routes. Additional roles beyond representative melee and ranged pressure need an encounter purpose. Broad rosters and boss implementation remain deferred.

## Combat workload and engineering

- Author replayable encounters with bounded spawn/despawn churn and active-resource limits. Use representative melee and ranged attacks, drops, simultaneous spatial fields and projectiles, overlaps and reactions, destructible spawners, player actions and feedback. A nest and a container can share a destructible-and-emit primitive.
- Use shared flow fields and hazard cost layers. When gameplay introduces changed geometry, dirty fields deterministically and budget updates using measured incremental or rate-limited work. Avoid per-agent paths.
- Version the workload manifest from M4. Record arena and seed, scripted input, enemy mix and census, churn, attacks, field/projectile counts, reaction and feedback/event rates, renderer, quality tier, build and enabled overlays. Use the debug/Mobile renderer and representative stand-in VFX with protected threat cues. Measure simulation, bridge and event fan-out, CPU/GPU rendering cost where observable, frame distribution, memory and thermals.
- M7 precedes M8. Use a clearly labelled stand-in allied workload where needed to exercise multi-goal targeting and expected interaction pressure. Record what it represents and omits. Repeat the relevant sustained gate with the real active companion after M8, including its effect and retarget load. Repeat again after production presentation is selected, using representative VFX, renderer, instancing and overdraw. [M8](M8-companion.md) · [M11](M11-app-shell.md)

## Sustained physical-device acceptance

Run on the physical **M1 iPad Pro** in a release build and record screen Hz. The representative 30-minute combat run uses **300 concurrently active, moving, attack-capable enemies**. Its thresholds are:

- Frame p99 **≤ 16.7 ms** and **≤ 1%** of frames over the **16.7 ms** budget.
- Simulation tick p99 **≤ 4 ms**.
- Memory flat across the **30-minute** run.
- Thermal state logged **every minute**.

Separately characterize headroom and degradation at **500 active enemies**. Record p50/p99/max, budget misses, cue preservation and replay invariance, with device power and ambient test conditions. File results under `docs/bench/`. M4's earlier characterization and the short [M3b bouncer benchmark](../bench/m3b-actions.md) each have their own workload and cannot establish this gate. Acceptance remains pending measurement. [Performance requirements](../requirements.md#7-performance-and-quality-requirements)

## Exit evidence

Test deterministic flow updates after obstacle changes, hazard avoidance, nest destruction, active ranged behaviour, live bounds under churn and replay. Use comparable encounters and presentation tiers to observe whether behaviour and geometry create distinct tactics at similar density and whether essential cues remain usable during heavy feedback. Rerun the M4 characterization for comparable regression evidence.
