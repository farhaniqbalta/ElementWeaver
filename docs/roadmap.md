# Development roadmap

Use the linked milestones for scope and exit evidence. The [game design](game-design.md), [requirements](requirements.md), [decision register](design-decisions.md) and [gameplay gate policy](decisions/0009-gameplay-quality-gates.md) govern decisions. M4, R5.1, M5 and M6 are complete (M5 and M6 with owner exceptions); M6.1 is a documentation-only creative review checkpoint before M6.5; M6.5 is next for gameplay validation.

## Completed

| Milestone | Closure |
| --- | --- |
| [M0](milestones/M0-repo-foundation.md) | Repository foundation |
| [M1](milestones/M1-ipad-poc.md) | Physical iPad proof of concept and toolchain validation |
| [M2](milestones/M2-core-sim.md) | Fixed-step core, replay, collision and batched snapshots |
| [M3a](milestones/M3a-actors-data.md) | Actor, team, pack and attribution foundations |
| [M3b](milestones/M3b-actions-touch.md) | Actions, touch, combat feedback and iPad feel gate complete. PR #5 merged. [Closure](work/0011-m3b-closure.md) |
| [M4](milestones/M4-horde-slice.md) | Horde combat slice. PR #7 merged. Engineering approved; ADR 0010 adopted; gameplay gate closed by an owner-approved exception (experiment partial), with balancing deferred to M6.5. [Work](work/0013-m4-horde-slice.md) · [Pilot](playtests/M4-pilot-2026-11-30.md) · [Bench](bench/m4-horde.md) |
| [M5](milestones/M5-elements-reactions.md) | Elemental combat foundation. PRs #10–#13 merged. Closed by the owner; identity experiment partial ([M5-CL](design-decisions.md#m5-cl)). [Open items](work/0018-m5-ultimates.md#closure-2026-12-01) |
| [M6](milestones/M6-loadout.md) | Element loadout and acquisition. Closed by the owner; checkpoint protocol unrun ([M6-CL](design-decisions.md#m6-cl)). [Bench](bench/m6.md) · [Open items](work/0019-m6-loadout.md#closure-2026-12-01) |

## Planned milestones

| Milestone | Dependency and evidence |
| --- | --- |
| [M6.1 Moveset, choreography and VFX review](milestones/M6.1-moveset-choreography-vfx-review.md) | Documentation checkpoint after M6. Reconcile the reviewed Water, Earth and Air creative handovers with the actual prototype; record conflicts, engine dependencies and owner decisions. No implementation, no design lock. Feeds [R11.1](research/followups/R11.1-magical-spectacle.md) as creative input; does not complete or waive any M6.5, R11.1 or ADR 0009 gate. [Review](presentation/M6.1-creative-review.md) · M6.1a built the first gameplay pass; M6.1b (documentation) adds owner-approved heavies and dodges and their [reconciliation](presentation/M6.1b-heavy-dodge-reconciliation.md). |
| M6.2 Isometric view | Owner-approved presentation direction ([ISO-D01](design-decisions.md#iso-d01)): the 2.5D isometric arena with all element VFX, on `m6.2-isometric` (PR #29 to `main`). Follow-ups land as M6.2a, M6.2b… branches into it; M6.2a is the effect warm-up (PR #30). [Cover](work/0029-isometric-cover.md) · [Depth](work/0032-isometric-depth-composition.md) · [Bench](bench/isometric-vfx.md) |
| [M6.5 Magical combat vertical slice](milestones/M6.5-vertical-slice.md) | M5, M6, narrow environmental prototype and R11.1 (M6.1 informs presentation direction but is not a prerequisite for gameplay validation; production art does not block it). Complete mandatory reward-free study and validate three discovery levels before substantial expansion. |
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
    M6 --> R61["M6.1 docs checkpoint"]
    R61 -.-> Slice
    R61 -.-> R111
    M6 --> Slice["M6.5"]
    Env --> Slice
    R111 --> Slice
    Slice --> M7 --> M8 --> M9 --> M10a --> M10b --> M11
    Slice --> R81["R8.1"]
    R81 --> M10a
```
