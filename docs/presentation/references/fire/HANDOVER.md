# ElementWeaver — Fire creative handover

**Revision:** 1.0 · 2026-12-03  
**Status:** Owner-approved creative direction, including revised basic combo. Gameplay reconciliation, implementation authorization and production validation remain pending.

## Read first

The final owner agreement follows the integrated re-exploration of Flame Fist → Flame Sweep → Twin Inferno. It closes the earlier creative review requests for combo and distinctiveness. It does not establish that the animation is physically tested, nor authorize code or asset production.

| ID | Final creative decision | Slot |
|---|---|---|
| F01 | Flame Fist — lead punch primary; rear punch compatible standalone variant; expanding rolling flame | Strike 1 |
| F02 | Flame Sweep — compact roundhouse with broad outward rolling flame (previous VFX BC) | Strike 2 |
| F03 | Twin Inferno — converging twin palms; entry adapted to kick landing | Strike 3 |
| F04 | Flame Rampart — formation C, choreography BC | Control |
| F05 | Vent — choreography AB, VFX AC, adaptive source | Manipulate |
| F06 | Solar Inferno — manifestation AB, choreography AC, extended aftermath | Ultimate |
| Dodge | Flame Step — cosmetic brief foot-origin combustion | Shared dodge |

Art: Sunforge Tempest + Living Inferno (AB). Movement/interruption principles approved. No changes to F03's elemental manifestation or F04–F06's prior approvals. F01/F02 earlier palm/wheel forms and the all-hand alternative are superseded. Stable F01–F06 documentation IDs and prototype mappings are retained.

## Package map

- [Moveset](../../movesets/fire.md): authority for move identity, intent, approval and gameplay reconciliation.
- [Animation](../../animation/fire.md): integrated nominal sequence, stance/support rules, individual moves and dodge.
- [VFX](../../vfx/fire.md): artistic direction and per-move effect lifecycles.
- [Review and validation](REVIEW.md): closed creative review, deferred technical gates and documentation integration instructions.
- [Reference index](README.md): concept art, schematic and storyboard caveats.
- `source/`: unchanged historical baseline and workshop brief; not current authority.

## Integration boundaries

The local agent should reconcile the latest repository documentation under `docs/presentation/{movesets,animation,vfx}/fire.md`, update the master moveset catalog to match, and preserve links and stable anchors. Use the supplied master v0.2 snapshot only for historical comparison. Recheck actual current repository state before proposing changes. Rust remains authoritative over actions, movement, hits, targeting, field state and reactions; Godot presentation must follow it. No renderer decision, numerical timing, damage, range, performance budget, balance, new mechanics, or production assets authorized. Primary device reference: M1 iPad Pro.

## Evidence limitations

Creative approval is recorded from the conversation, not a measured motion or gameplay test. Northern Shaolin and Avatar are inspirations for original fantasy choreography, not claims of authentic named forms. The integrated generated board is illustrative, with some misleading poses, flame silhouettes, perspective and geometry; written specifications take precedence. Historical palm artwork is retained for flame material only. F04 has a schematic rather than matching generated high-fidelity art; F05/F06 art shows alternatives rather than exact final hybrid effects. No new frame-by-frame source audit, current repo audit, animation validation or device profiling was performed. No production implementation or repository modifications included.
