# Fire VFX direction

**Revision:** 1.1 · 2026-12-04 (M6.1b adds FH01 and FD01) · Owner-approved style, manifestations and revised combo distinctiveness. Creative handover, not production instructions. [Moveset](../movesets/fire.md) · [Animation](../animation/fire.md) · [Review](../references/fire/REVIEW.md).

## Shared style — Sunforge Tempest + Living Inferno (AB)

Grand fantasy fire, coherent full-bodied golden-orange combustion, bright structured inner core, irregular edge and evolving flame tongues; organic rolling internal turbulence. Contrast through density, opacity and movement, not glow alone. Embers, restrained smoke, heat distortion and dynamic local ground illumination support the primary body. Avoid projectiles as default, thin energy crescents, plasma/laser shapes, smoke-only effects, decorative circles and repeated identical silhouettes. Wide 3/4 gameplay camera; preserve player/enemy/telegraph readability. See [style comparison](../references/fire/artistic-direction/fire-style-ABC.png); A+B approved, C not the default.

Semantic phases: anticipation (harmless unless core says otherwise), manifestation at commit, expansion/propagation, peak, dissipation, actual persistent aftermath. The visual body must not imply hits beyond authoritative geometry; visual tails may be harmless but should be distinguishable. No numerical timings, renderer technology or asset budgets fixed. Use scalable reusable effect building blocks; compare meshes/shaders/particles/flipbooks only after creative lock.

<a id="f01"></a>
## F01 — Flame Fist
Anticipation: subtle fist-local ignition. Manifestation: single coherent fire body grows as fist reaches sharp extension. Expansion: quick irregular widening and rolling internal combustion; advances independently during retraction. Peak: focused substantial frontal plume, not detached orb, repeated projectiles or sustained beam. Dissipation: break into tongues/embers and fade ground illumination. No new persistent field. Retain approved AB expanding/turbulent style; distinguish from F02 lateral sweep and F03 twin convergence. [Integrated study](../references/fire/choreography/integrated-combo-study.png); [historical palm study — flame material only](../references/fire/elemental-vfx/F01-study.png).

<a id="f02"></a>
## F02 — Flame Sweep
Anticipation: subtle leg-local ignition as support pivots and knee chambers. Manifestation: thick directional flame follows compact roundhouse. Expansion: rolling flame lobes widen outward into broad forward/lateral coverage; do not require the character to rotate farther just to increase flame width. Peak: broad curved substantial volume, not closed ring or thin energy crescent. Dissipation: irregular tongues separate; no added persistent zone. Prior BC rolling/outward behavior retained. Compare apparent footprint with authoritative swept sector; no extra hits. [Integrated study](../references/fire/choreography/integrated-combo-study.png) · [Schematic](../references/fire/schematic/F02.svg).

<a id="f03"></a>
## F03 — Twin Inferno (approved A; unchanged)
Anticipation: hands prepare after F02 or standalone guard. Manifestation: two substantial flame bodies emerge from separate hands. Expansion: sweep inward and forward, with recognizable separation before convergence. Peak: converge into one destructive mass with turbulent golden-orange internal structure. Dissipation: natural tongues and residual heat only where supported. No imposed change to approved merged shape, travel, duration or hit count. Two visual lobes do not mean two gameplay hits. Rising Inferno is rejected. [Schematic](../references/fire/schematic/F03.svg).

<a id="f04"></a>
## F04 — Flame Rampart (formation C, choreography BC)
Anticipation: direct both hands toward target. Manifestation: initial ignition at selected location according to core targeting. Expansion: flame extends laterally as hands separate, rises slightly with gesture. Peak: stationary open curved curtain, thick continuously renewing flame tongues. Sustain: independent burning, available for actual reactions. Dissipation: gradually reduce body and illumination with field expiry. No collision, repulsion or projectile block implied. [Schematic](../references/fire/schematic/F04.svg).

<a id="f05"></a>
## F05 — Vent (AC, adaptive)
Anticipation: selected source signals response; no connecting fire beam. Manifestation: source briefly contracts/brightens. Peak: flashover and outward rolling combustion at source. Dissipation/persistence follows actual source and rules. Adapt for hot fire patch, burning enemy, eligible Rampart section or steam: steam uses vapor/thermal expansion only if supported, not spontaneous fire. Standalone fallback and eligible targets require code reconciliation. [Study](../references/fire/elemental-vfx/F05-study.png).

<a id="f06"></a>
## F06 — Solar Inferno (AB, extended; unchanged)
Anticipation: controlled breath and small cosmetic flames around caster. Manifestation: broad rotational generation feeds monumental advancing front. Expansion: rolling, continually renewing combustion moves outward. Peak: grand directional inferno with brilliant core accents, not generic meteor or dragon. Sustain: extensive active burning wake remains while player resumes combat. Dissipation: diminish to actual residual heat and embers as fields expire. Preserve approved advancing front and extended aftermath; no new shape proposal. [Study](../references/fire/elemental-vfx/F06-study.png) shows A and B separately; not final combined effect.

<a id="fh01"></a>
## FH01 — Dragon's Breath (Expanding Inferno + Rolling Combustion)
Owner-approved creative direction, M6.1b ([moveset](../movesets/fire.md#fh01)). Manifestation: one palm-origin source generates an enormous, coherent, continuous flame body. Expansion: rapid progressive growth from the palm into a broad torrent, then a stable full size with no indefinite growth. Sustain: bright inner core, substantial golden-orange flames, continuous internal rolling combustion and turbulence, and irregular evolving tongues and leading edges. The palm-to-flame connection stays visible throughout. Support: embers, restrained smoke, heat distortion, ground illumination. Release: new combustion stops on the authoritative channel end (release or cancel), and the existing body dissipates naturally. Avoid detached fireballs, repeated projectiles, static cones, laser-like beams, thin energy effects, indefinite expansion and particles replacing the body. The visible body must match the authoritative hit geometry and steering ([reconciliation](../M6.1b-heavy-dodge-reconciliation.md#fh01--dragons-breath)).

<a id="fd01"></a>
## FD01 — Flame Jet
Owner-approved creative direction, M6.1b. Two distinct palm-origin jets: short, concentrated, high-pressure, directed opposite the authoritative displacement. Brief bright inner cores with turbulent orange outer bodies; restrained embers and heat distortion; rapid dissipation after propulsion. Cosmetic only: no damage, heat field or reactive residue. Avoid foot propulsion, rocket boots, hovering, persistent trails.

## Dodge and overlap

Fire's dodge is FD01. *Flame Step* (short foot-origin combustion) is **historical**, superseded in M6.1b. Normal locomotion does not need constant flames. Visual distinction: F01 direct, F02 lateral, F03 convergence, F04 stationary, F05 remote transformation, F06 advancing and persistent, FH01 continuous palm-connected torrent (F03 is released and independent). Sequence-level distinction is creatively approved: fist-origin single forward plume, leg-origin sweeping sector, and two hand-origin converging bodies. Test it at wide gameplay camera with grayscale, no particles and overlapping effects. Use reference images for volume/style, not authoritative scale, duration, geometry or rendering cost. Test with multiple elemental fields and dense hordes on reference device after approval; no production implementation performed.
