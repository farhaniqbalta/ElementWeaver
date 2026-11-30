# Development roadmap

Use the linked milestones for scope and exit evidence. The [game design](game-design.md), [requirements](requirements.md), [decision register](design-decisions.md) and [gameplay gate policy](decisions/0009-gameplay-quality-gates.md) govern decisions. M4 and R5.1 are complete; M5 is in progress (implementation done; the device benchmark is done except the Earth/Air force-primitive crowd case; the identity check is pending).

## Completed

| Milestone | Closure |
| --- | --- |
| [M0](milestones/M0-repo-foundation.md) | Repository foundation |
| [M1](milestones/M1-ipad-poc.md) | Physical iPad proof of concept and toolchain validation |
| [M2](milestones/M2-core-sim.md) | Fixed-step core, replay, collision and batched snapshots |
| [M3a](milestones/M3a-actors-data.md) | Actor, team, pack and attribution foundations |
| [M3b](milestones/M3b-actions-touch.md) | Actions, touch, combat feedback and iPad feel gate complete. PR #5 merged. [Closure](work/0011-m3b-closure.md) |
| [M4](milestones/M4-horde-slice.md) | Horde combat slice. PR #7 merged. Engineering approved; ADR 0010 adopted; gameplay gate closed by an owner-approved exception (experiment partial), with balancing deferred to M6.5. [Work](work/0013-m4-horde-slice.md) · [Pilot](playtests/M4-pilot-2026-11-30.md) · [Bench](bench/m4-horde.md) |

## Planned milestones

| Milestone | Dependency and evidence |
| --- | --- |
| [M5 Elemental combat foundation](milestones/M5-elements-reactions.md) | M4 validation and approved R5.1 shortlist. Establish four identities, bounded reactions, attribution and readable transformations. Start the narrow environmental prototype here or integrate it in M6 before M6.5. |
| [M6 Loadout and acquisition](milestones/M6-loadout.md) | M5 capabilities. Validate swap continuity and intentional acquisition on iPad. Compare two versus three and hold behaviours. |
| [M6.5 Magical combat vertical slice](milestones/M6.5-vertical-slice.md) | M5, M6, narrow environmental prototype and R11.1. Complete mandatory reward-free study and validate three discovery levels before substantial expansion. |
| [M7 Full horde combat](milestones/M7-hordes-full.md) | M6.5 gate. Run sustained representative combat at 300 enemies and characterize 500 separately. Label any team stand-in. |
| [M8 Companion](milestones/M8-companion.md) | M7 and focused owner lifecycle decision. Validate optional supporting synergy and rerun the relevant sustained gate with real behaviour. |
| [M9 Arena](milestones/M9-arena.md) | Expand the proven early source vocabulary on M7 navigation and combat foundations. Review gameplay visibility separately before any authoritative restrictions. |
| [M10a Sandbox and endless survival](milestones/M10a-waves-endless.md) | Reuse the M6.5 foundation. R8.1 must precede survival design lock. Validate bounded escalation, voluntary continuation, and accessible free combat. |
| [M10b Economy, run state and save](milestones/M10b-economy-run-save.md) | Uses validated mode and upgrade direction. Validate transactions and deterministic restoration. Resolve persistence and economy scope before locking them. |
| [M11 App and production presentation](milestones/M11-app-shell.md) | Integrate mode, onboarding, accessibility and save flows. Select production presentation from matched samples and rerun the sustained gate with production load. |

From M4 onward rerun the horde benchmark at each milestone's physical-device checkpoint. Continue placeholder usability and feedback work throughout. Historical bouncer measurements provide baseline cost data. Gates use the actual documented workloads.

## Mandatory future design checkpoints

| Checkpoint | Timing | Required output |
| --- | --- | --- |
| [R5.1 Creative Magic Design](research/followups/R05.1-creative-magic-workshop.md) | After M4 gameplay validation, before M5 implementation | Ambitious alternatives followed by approved candidate abilities, interaction chains and justified primitives. |
| [R11.1 Magical Spectacle](research/followups/R11.1-magical-spectacle.md) | Alongside M5 design, before M6.5 validation | Candidate spectacle treatments and validation plan tied to selected magic concepts. |
| [R8.1 Survival Power Escalation](research/followups/R08.1-survival-power-escalation.md) | After M6.5 gameplay validation, before finalizing M10 survival | Approved survival experience and escalation direction based on observed play. |

```mermaid
flowchart LR
    M3b --> M4
    M4 --> R51["R5.1"]
    R51 --> M5
    R51 --> R111["R11.1"]
    M5 --> M6
    M5 --> Env["Early environment prototype"]
    M6 --> Slice["M6.5"]
    Env --> Slice
    R111 --> Slice
    Slice --> M7 --> M8 --> M9 --> M10a --> M10b --> M11
    Slice --> R81["R8.1"]
    R81 --> M10a
```
