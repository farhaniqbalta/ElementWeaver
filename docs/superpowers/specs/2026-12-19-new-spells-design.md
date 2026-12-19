# Five new spells from the lab (M6.5d) · design

Date: 2026-12-19. Branch `m6.5d`, off `m6.5c` (PRs #40 and #41 are still open).

## Intent and the why

The owner wants the spells to feel extraordinary, and builds them in the lab first. Five lab moves become Spell book spells, in the owner's priority order:
1. the lab's look and timing (the effect is the point);
2. gameplay simple enough to be fair to play.

Owner's choice (2026-12-19): "VFX + simple gameplay". Each spell gets its lab VFX and a Spell book card. Damage is built only from what the pack already has: point bursts, emitters, charge levels and fields. There is one exception, Absolute Zero's long hold on enemies, which the game cannot do yet.

| Spell | Lab spike | Lab status | Element tag (existing reactions only) |
|---|---|---|---|
| Absolute Zero | Ice 01 (main `8101e31`) | approved | none (like Void) |
| Pressure Beam | Water 23 (`brave-einstein` `b45d250`) | approved | `wet`: leaves wet ground along the line |
| Fire Meteor | Fire 23 (main), look B | approved | `hot`: leaves heat patches |
| Gathering Boulder | Earth 24 (`brave-einstein`), latest version (after review 2) | pending | `ground`: leaves fault lines |
| Star Pillar | Fire 24 (main), look B | approved | `hot`: leaves a heat patch |

Earth 24 leaving fault lines also closes the M6.5a gap: until now, magma and mud needed the old Earth Fault move.

## Goals

- Each spell is equippable on any spell slot from the Spell book, which gets five more cards: ice, water, fire, earth and fire.
- Each effect is the lab's drawing code, ported the way M6.5b ported its effects (`godot/vfx/spells/`, driven by `spell_fx.gd`, with changes marked `game:`).
- **Timings:** the lab's timings win. The pack's timings are set so the game's damage lands on the lab's beats.
- **Big hits** controls the freezes, impact frames, flash and zoom, as in M6.5b.
- The caster poses come from the existing families.

## Non-goals

- The lab crowd's reactions (thrown, tumbling, electrocuted, lying down). The game's enemies move as the game moves them.
- New reactions or new fusion effects.
- Getting any effect under the 2 ms script budget. The owner deferred cost work. Each spell's cost is measured and reported.
- A player-facing spell menu.

## Anti-goals

- A spell whose damage is somewhere other than where its effect lands: a meteor that hurts before it strikes, or a beam line that misses its own eruption.
- Enemies that walk out of Absolute Zero's ice while it still shows them frozen.

## Gameplay (pack values; my calls, all editable in the pack)

The game uses 64 px per lab metre and 60 ticks per second. Damage and cooldowns sit on M6.5a's scale: Void deals 40 and recharges in 10 s; Lightning deals 25/40/60 and recharges in 8 s.

- **Absolute Zero**
  - Cast on the caster. Windup 44 (the lab's SLAM), then a field `absolute_zero` centred on the caster's position at the slam. The field stays there if the caster moves.
  - **Reach** is the lab's 20 m (1,280 px; the ice covers the screen).
  - **Hold:** every enemy inside the reach is held from the moment the ice front reaches it (20 m in 50 ticks) until the end of the snow, 144 + 300 ticks after the slam (about 7.4 s with the shatter).
    - The hold is **persistent**. An enemy that walks or spawns into the ice later is held as soon as it is inside, until the same end tick (my call: "freeze the entire screen").
  - **Damage:** the shatter (tick 144) deals 30. There is no knockback while held; the enemies get up in the thaw.
  - **Looks:** the lab's ice crystal is drawn on each held enemy, at its position (enemies don't move while held, and the effect already gets the enemies' positions). They turn snow-white under the snow. The lab's lying down and thrown poses are left out.
  - Cooldown 900 (15 s).
- **Pressure Beam**
  - Aimed along the aim direction. Windup 92 (gather, then compress, then ignition).
  - The cut sweeps 614 px (9.6 m) out over 36 ticks, dealing 10 damage to enemies within 35 px of the line as it passes.
  - The line is fixed when the beam ignites (tick 92), from the caster's position along its aim. Moving after that does not move the line.
  - At tick 188 the line erupts from the caster outward over 28 ticks: 45 damage and an impulse of 500 within 109 px (1.7 m) of the line. It leaves wet ground along the line.
  - Cooldown 600.
- **Fire Meteor**
  - Point aim, range 420. The fireball strikes 200 ticks after the press (the lab's BOOM).
  - 70 damage and an impulse of 800 within 230 px (3.6 m). It leaves heat patches over the scorch (4.2 m).
  - Cooldown 720.
- **Gathering Boulder**
  - A charge that forms over the aimed point (range 420), not over the caster.
  - Levels at 0, 120 and 190 ticks of hold, as with Lightning: the lab's 60-tick Level 1 is reached at once.
  - **Aim while charging** (my call): the boulder forms over the player's current aim point and follows it, front end only, like the javelin's aim in M6.5b. On touch, the aim is the drag on the held button, as for Void. On release, the level action fixes the point in the core, and the boulder moves to its landing field.
  - On release it hitches up and drops (12 + 12 ticks), then hits within 115, 166 or 218 px (1.8, 2.6 or 3.4 m) for 25, 40 or 60 damage, with impulses of 380, 480 and 600.
  - It leaves fault lines radiating from the impact, one per ring (Level 3 has 3 rings).
  - Cooldown 480.
- **Star Pillar**
  - Point aim, range 420. The star forms and sets off (58 ticks), drifts to the point (120 ticks), and the pillar erupts at tick 192.
  - The pillar burns for 120 ticks: 12 damage every 20 ticks within 70 px (1.1 m), plus a 25-damage burst with an impulse of 450 within 205 px (3.2 m) at the eruption. It leaves a heat patch.
  - Cooldown 600.

**Caster lock** (my call; configurable feel, all in the pack). Every spell moves the caster at 40 %, as M6.5a's spells do, and the action ends once the spell's field exists. After that a dodge is free, and the field still lands its damage. Effects tied to the hands after that point stay at the cast position.

| Spell | Action |
|---|---|
| Absolute Zero | windup 44, recovery 20 |
| Pressure Beam | windup 92, active 36 (the cut, caster slowed to 40 %), recovery 14 |
| Fire Meteor | windup 34, recovery 20; the fall is the field's |
| Gathering Boulder release | windup 12, recovery 12; the drop is the field's |
| Star Pillar | windup 58, recovery 14 |

Every landing is a pack emitter (`emit` with `burst`, `spawn` and `start`) on a field spawned at the cast, the way M6.5a did it. The effect follows that field, as in M6.5b.

### The one new rule: hold

- A field can **hold** the enemies inside it until a tick (`hold_until`, ticks after the field spawns), checked every tick, as long as the field lives. Held enemies don't move, act or attack, and timers on them wait. A held enemy can still take damage. Hit-stop keeps the hold.
- It is part of the state hash and is tested in the core.
- Absolute Zero's field grows at the lab's front speed (20 m in 50 ticks) and lives until the end of the snow. Each enemy's hold starts when the ice reaches it and ends at the same tick for everyone.

## Freezes (Big hits; the lab's HOLD values)

| Spell | Freeze |
|---|---|
| Absolute Zero | 6 at the shatter |
| Pressure Beam | 5 at the ignition, 12 at the detonation |
| Fire Meteor | 8 at the impact |
| Gathering Boulder | 3, 5 or 12 by level |
| Star Pillar | 6 at the eruption |

Impact frames and zoom follow each lab's own rule; for Earth 24 that means Level 3 only.

## Caster poses (existing families)

| Spell | Pose |
|---|---|
| Absolute Zero | ultimate raise |
| Pressure Beam | ultimate raise for the windup, then a strike for the cut |
| Fire Meteor | ultimate raise |
| Gathering Boulder | charge hold, then a strike on release |
| Star Pillar | cast |

## Constraints

- The pack is bundled into the bridge, so the bridge is rebuilt after every pack change.
- **Testing:** targeted tests only, with TDD for new logic:
  - the core: the hold rule, and the pack timings of each spell;
  - one unit check per effect, plus a by-play check for the long hold;
  - no full suites;
  - the iPad at the end of M6.5 only.
- Fire 23 and Fire 24 use Fire 14's offscreen flame renderer, which the game already has in `godot/vfx/fire/`. They are reused, not copied.

## Approaches

- **A. One branch, five ports on the M6.5b driver (picked).** Each spell is a pack entry, an effect file and a book card. Only the hold rule is new in the core. The owner chose "VFX + simple gameplay".
- **B. VFX and book only, with stand-in damage.** Absolute Zero's ice would show enemies frozen while they walk on, which goes against the anti-goal. The owner did not choose it.
- **C. One branch per spell.** Five PRs, and each would repeat the shared driver and book work.

## Left to the builder

- How `hold_until` and the growing radius are stored and ticked in the core. They must be deterministic, in the hash, and unaffected by hit-stop.
- How the beam's line damage is placed: bursts at points along the line, or a line-shaped field.
- The order of the five ports. My call: Absolute Zero first, because it carries the new rule; then Meteor, Pillar, Beam and Boulder.
- Which lab internals are left out per effect (each lab's crowd and `body()`), as in M6.5b.

## Cost

Ice 01 (up to 4,800 motes) and Fires 23/24 (up to 3,200 or 6,400 flame shapes) are far heavier than M6.5b's effects. Each is measured on the Mac and reported. Speeding them up is deferred, per the owner.
