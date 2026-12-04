# ElementWeaver — Moveset design

**Revision:** 0.4 (M6.1b heavies and dodges) · 2026-12-04  
**Status:** Mixed creative review status; no discipline is design-locked or approved for production. See the status table below.  
**Owner:** Game owner approves direction; Moves Choreographer leads movement and move design; Animation and VFX leads elaborate approved moves; gameplay/engine leads validate mechanics and feasibility.

## Purpose and authority

Design four distinct elemental martial disciplines before committing to production animation or VFX. Existing M5 moves are functional prototypes, not creative constraints. The owner has authorized reconsidering every move; that authorization is not approval of each candidate below. Preserve approved game experience and architecture unless a separate change is approved. This document owns the cross-element movement language, catalog, linking convention and design-review process; elemental documents own each move's intended behavior and choreography. No implementation, balancing or renderer decision is authorized here.

## Elemental documents

| Discipline | Personality | Motion | Specification |
|---|---|---|---|
| Fire | Passionate, assertive, relentless | Generate, extend, expand | [Fire](fire.md) |
| Water | Composed, adaptable, powerful | Gather, redirect, transform | [Water](water.md) |
| Earth | Patient, grounded, commanding | Anchor, raise, reshape | [Earth](earth.md) |
| Air | Free, agile, playful | Yield, circulate, accelerate | [Air](air.md) |

These are fictional combat personalities, not descriptions of real martial artists or cultures. All disciplines can be used with confidence, restraint and creativity.

## Research foundation

The original animated *Avatar: The Last Airbender* used distinct Chinese martial arts as movement references: Northern Shaolin (Fire), Tai Chi (Water), Hung Gar (Earth), and Baguazhang (Air). Use their movement principles as inspiration for original choreography rather than copying named characters, shot sequences or signature poses. The interpretations in this package are original game-design proposals, not claims that these are authentic martial arts techniques.

- [The Essence of Bending — Bryan Konietzko and Sifu Kisu (featurette transcript)](https://avatar.fandom.com/wiki/Transcript%3AThe_Essence_of_Bending_with_Bryan_Konietzko_and_Sifu_Kisu)
- [Sifu Kisu interview — October 5, 2006 (transcript)](https://avatar.fandom.com/wiki/Transcript%3AASN_interview_with_Sifu_Kisu%2C_October_5%2C_2006)
- [Sifu Kisu — Behind the Legendary Moves (interview transcript)](https://plumdragonherbs.com/pages/ep40-sifu-kisu-behind-the-legendary-moves-in-the-avatar-series-full-transcription)
- [Fight choreography process — Sifu Kisu and Giancarlo Volpe (reported transcript)](https://www.nickalive.net/2021/01/sifu-kisu-and-giancarlo-volpe-reveal.html)

Repository baseline inspected in the preceding audit: [elemental pack](https://github.com/farhaniqbalta/ElementWeaver/blob/main/packs/gameplay/elemental/pack.json), [game design](https://github.com/farhaniqbalta/ElementWeaver/blob/main/docs/game-design.md), [M5 Ultimates](https://github.com/farhaniqbalta/ElementWeaver/blob/main/docs/superpowers/specs/2026-12-01-m5-ultimates-design.md). Links point to mutable main; recheck before implementation. Current design proposals are not a new audit of any later commits.

## Cross-element principles

1. The character commands the element; a generic attack must not merely spawn a colored effect.
2. Body silhouette, stance, footwork and force origin must identify the discipline without VFX. The elemental body must also read without the character.
3. Fluidity is continuity of intention and momentum, not identical speed. Earth can be deliberate; Fire can be explosive; Water can flow continuously; Air can rotate freely.
4. Each action should have a distinct spatial purpose and recognizable main effect. Secondary particles support the main body, never substitute for it.
5. Preserve responsiveness, directional intent, readable threat silhouettes and meaningful cancellation. Use wide top-down/three-quarter gameplay framing to review motion.
6. The controls may be shared, but moves need not be symmetrical. Three strikes are a provisional review scaffold, not a permanent cap. No mana or mandatory resource depletion is introduced.
7. Keep systemic elemental interactions and discovery. Effects persist where they create useful or expressive aftermath. Visual continuity does not imply full physical simulation.
8. Rust remains authoritative over action phases, hits, movement, field state and reactions. Presentation is interchangeable, follows the authoritative events and cannot silently create gameplay. New mechanics require separate technical review and explicit approval.

## Creative review status

| Discipline | Source revision | Current status |
|---|---|---|
| Fire | Handover 1.0 (2026-12-03) | Owner-approved creative direction incl. revised basic combo; gameplay reconciliation, implementation authorisation and validation pending. |
| Water | 0.5 | Owner-selected intentions and hybrid style; revised basic combo blocking pending motion review and design lock. |
| Earth | 0.3 | Owner-selected choreography and hybrid style; physical wall feasibility and design lock pending. |
| Air | Animation/VFX 1.0; moveset reconciliation 0.3 draft | Owner-approved creative direction, integrated combo, interruption, Rotational Evade and distinctiveness; A04 detailed selection partly inferred; gameplay/design lock pending. |
| Heavies and dodges (all elements) | M6.1b handovers (2026-12-04) | Owner-approved creative direction for FH01–AH01 and FD01–AD01; supersede earlier dodge presentation; gameplay reconciliation pending ([M6.1b](../M6.1b-heavy-dodge-reconciliation.md)). |

## Current review catalog

| Slot | Fire | Water | Earth | Air |
|---|---|---|---|---|
| Strike 1 | [F01 Flame Fist](fire.md#f01) | [W01 Rising Current](water.md#w01) | [E01 Stone Fist](earth.md#e01) | [A01 Wind Sweep](air.md#a01) |
| Strike 2 | [F02 Flame Sweep](fire.md#f02) | [W02 Ebbing Current](water.md#w02) | [E02 Mountain Sweep](earth.md#e02) | [A02 Air Dome](air.md#a02) |
| Strike 3 | [F03 Twin Inferno](fire.md#f03) | [W03 Breaking Tide](water.md#w03) | [E03 Tectonic Overturn](earth.md#e03) | [A03 Spiral Gale](air.md#a03) |
| Control | [F04 Flame Rampart](fire.md#f04) | [W04 Rising Spring](water.md#w04) | [E04 Stone Bastion](earth.md#e04) | [A04 Wandering Cyclone](air.md#a04) |
| Manipulate | [F05 Vent](fire.md#f05) | [W05 Draw](water.md#w05) | [E05 Fault](earth.md#e05) | [A05 Carry](air.md#a05) |
| Ultimate | [F06 Solar Inferno](fire.md#f06) | [W06 Torrential Dominion](water.md#w06) | [E06 Cataclysm](earth.md#e06) | [A06 Tempest](air.md#a06) |
| Heavy (hold Strike) | [FH01 Dragon's Breath](fire.md#fh01) | [WH01 Raging Current](water.md#wh01) | [EH01 Monument Drive](earth.md#eh01) | [AH01 Heaven's Breath](air.md#ah01) |
| Dodge | [FD01 Flame Jet](fire.md#fd01) | [WD01 Water Ski](water.md#wd01) | [ED01 Seismic Leap](earth.md#ed01) | [AD01 Whirling Sphere](air.md#ad01) |

Heavy and Dodge rows: owner-approved creative direction from M6.1b ([M61-C03](../../design-decisions.md#m61-c03), [reconciliation](../M6.1b-heavy-dodge-reconciliation.md)). Gameplay reconciliation, numbers, architecture, motion and performance validation are pending; heavies map to `<element>_strike_heavy`, dodges to the shared `dodge`.

## Document integration contract

Consolidation layout (merge into repository after checking current local files):

```text
docs/presentation/
  movesets/
    README.md
    fire.md
    water.md
    earth.md
    air.md
  animation/              # Water, Earth, Air, Fire supplied
    fire.md
    water.md
    earth.md
    air.md
  vfx/                    # Water, Earth, Air, Fire supplied
    fire.md
    water.md
    earth.md
    air.md
```

Stable review IDs F01–F06, W01–W06, E01–E06 and A01–A06, plus heavy IDs (FH01, WH01, EH01, AH01) and dodge IDs (FD01, WD01, ED01, AD01) from M6.1b, are documentation identifiers, not Rust action IDs. Each move has an explicit lowercase HTML anchor (e.g. `f01`, `fh01`). Names and slot mappings may change; keep IDs stable across refinements. For fundamentally different replacements, record the retired ID and allocate a new ID if needed; never silently reuse a locked ID for a different technique.

Future VFX/animation documents must reference the move's source, revision and approval status, for example `[F01 — Flame Fist](../movesets/fire.md#f01)`. Use the same lowercase anchors in downstream documents. Activate reverse links only when their targets exist. Water, Earth, Air and Fire now have supplied companion documents. Fire companion documents are supplied (v1.0). Preserve supplied reference directories: `vfx/references/water/`, `vfx/references/earth/`, `references/air/` and `references/fire/`. VFX docs own shapes, material, shaders, particles, lighting and implementation details; animation docs own rig/poses, clips, blending and event markers. This package gives only the required motion and effect intent. If a downstream document conflicts with an approved move or gameplay geometry, stop and reconcile; do not silently change either.

## Shared unresolved actions and technical questions

- **Heavy (M6.1b, 2026-12-04):** each element has an owner-approved heavy (FH01, WH01, EH01, AH01) on its M6-D04 `strike_heavy` variant. The earlier recommendation to remove the heavy is **historical**; base `strike_heavy` stays the shared lunge for archetypes without an element. Three heavies are held channels and EH01 is a travelling wall; all need new core capabilities ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md)). In Repeat hold mode no heavy is reachable (OD-10).
- **Dodge (M6.1b):** each element has an owner-approved dodge (FD01, WD01, ED01, AD01). They supersede the M6.1 presentation candidates (Fire's Flame Step, Water's yielding slide, Earth's grounded sidestep and stone platform, Air's Rotational Evade), which are now **historical**. Unlike those candidates, WD01, ED01 and AD01 change gameplay (eased movement and destination pool, landing hit, held ride); each needs gameplay reconciliation and owner approval of numbers.
- Element switching: transition through compatible weight shifts; preserve already committed effects and attribution. Avoid idle resets, teleporting feet and uncommanded root motion.
- Earth barriers require collision, nav, expiry, destruction and trapping analysis; physical terrain deformation is not assumed. Water continuity may be visual-only. Extended Fire/Air shapes and Water wavefronts need authoritative geometry; Air cyclone needs bounded field behavior. Preserve existing reaction rules unless separately revised.
- Timing, damage, knockback, range, cooldown, resource costs, target caps, performance budgets and production rendering remain unapproved here. Existing values are comparison baselines, not targets.

## Review sequence and lock gate

Explore Fire, Water, Earth, then Air, revisiting earlier choices as needed. For every move review alternatives, body-only blocking, elemental body-only motion, combined sequence, top-down readability, interruption/whiff, standalone/repeated casts and combo transitions. Explore at least one materially different candidate for any disputed move before locking it. Review pairwise element swaps and overlap/reactions. Compare against the prototype on the target M1 iPad before accepting technical cost or gameplay feel.

A move is ready for design lock when the owner approves its intention, choreography, silhouette, spatial behavior and aftermath; geometry and timing semantics are reconciled with gameplay; dependencies and unresolved tuning are explicit. Full production starts only after the applicable moves are locked and a gameplay/technical change plan is approved. Placeholder experiments may be separately authorized before lock.

**Status vocabulary:** Candidate → In creative review → Owner-selected/approved creative direction → Design locked (after gameplay and motion reconciliation) → Implementation authorized → Validated. Creative approval is not design lock. No code or production assets are changed by these documents. See [M6.1 review](../M6.1-creative-review.md) for consolidated blockers and next gates.
