# M6.5a · Spell slots — design (2026-12-19)

Branch `m6.5a`, from `m6.5`; PR into `m6.5` when done.

## Intent

After the first M6.5 play review the owner found "the whole combo feels lacking" and proposed a new structure:

- An element keeps only its basics: the close-range combo (Strike), the ranged attack, the dodge and the heavy attack.
- Control, Manipulation and Ultimate stop being element moves. Those three buttons become **spell slots**, and the spells in them can be swapped.
- The spells come from the owner's lab work (Visual-Experiment repo): "void, water sphere, lightning, etc."
- How a player gets and swaps spells is economy-milestone work. For now a **Spell book** in the dev tools swaps them.
- Owner answers: today's Control/Manipulate/Ultimate moves are **replaced** by lab spells ("we can add it to the book after revision"); spells cost a **cooldown**, not the Ultimate meter; build order **A**: mechanics first with stand-in visuals, the lab effects ported afterwards, spell by spell.

## Goals

1. Three spell slots, on the Control, Manipulate and Ultimate buttons. Any spell can go in any slot. Spells do not change when the player swaps element.
2. Each spell has its own cooldown, from data. No spell uses the Ultimate meter.
3. A Spell book in the dev tools (Settings > Dev tools) equips any spell into any slot. Equipping is a core command, so replays stay deterministic.
4. The first batch of three spells plays fully in the core, from the lab's numbers, drawn with the game's stand-in field and projectile shapes:
   - **Void** (lab Air 12 Vacuum)
   - **Water Sphere** (lab Water 22 Charged Water Orb)
   - **Lightning** (lab Lightning 06 Thunder Javelin)
5. Default loadout: slot 1 Void, slot 2 Water Sphere, slot 3 Lightning.

## Non-goals

- The lab's visual effects for the spells. Each is a follow-up branch (`m6.5b`…), ported the way the fusions were.
- Earning, buying or finding spells (economy milestone).
- Any change to Strike, Ranged, Heavy or Dodge.
- More spells than the three above.

## Anti-goals

- An element swap that changes or resets the equipped spells or their cooldowns.
- Spells gated by the Ultimate meter.
- Losing determinism: the same seed and inputs must replay the same spells.

## The spells (provisional numbers, all in the pack)

1 lab metre = 64 px; 60 ticks = 1 s. Damage and cooldowns are invented and tuned in play; everything below is data.

| Spell | Cast | Effect | Cooldown |
|---|---|---|---|
| Void | Aimed at a point (tap: auto-aim at the crowd), range 360 px | A void opens at the point and pulls enemies within 192 px in toward it for 174 ticks, holding them there. It also drags `mobile` fields (heat patches, wakes, steam) toward its centre, so fields from different elements meet and react. Then it collapses: damage 40 to everything within 192 px, and they are flung out. | 600 ticks |
| Water Sphere | Held: Lv 1 on a tap, Lv 2 after 90 ticks, Lv 3 after 180; release throws | A ball thrown in a slow arc to the aim point. It lands as a ring wave of radius 85 / 130 / 180 px, damage 20 / 35 / 55, knocking enemies out. It leaves wet ground (tag `wet`, so it reacts: heat on it makes steam). | 480 ticks |
| Lightning | Held: Lv 1 after 60 ticks (a tap casts Lv 1), Lv 2 after 120, Lv 3 after 180; release throws | A javelin thrown at the target enemy (auto-aim), landing in about 10 ticks. It strikes a radius of 110 / 160 / 210 px, damage 25 / 40 / 60, with knockback; Lv 3 throws enemies. The strike leaves a short-lived scorch field (tag `hot`, radius as the strike, 120 ticks), so it reacts: on wet ground it makes steam, on a fault line it makes a magma seam. | 480 ticks |

## Reactions

Owner: the new spells carry element tags, so fusions stay in everyday play. My call on which tags, using only the reactions the pack already has (no new reaction rules, no new fusion effects):

- **Water Sphere** leaves `wet` ground: heat on it makes steam; a fault line through it makes mud.
- **Lightning** leaves a `hot` scorch: on wet ground it makes steam; on a fault line it makes a magma seam. So Lightning onto Water Sphere's ground is steam, with the default loadout alone.
- **Void** has no tag of its own. Like Air, it moves other fields: it gathers `mobile` fields into its centre, where they meet and react.
- With the basics, steam also still comes from Fire's combo (heat patch) meeting Water's combo (wake) or Water Sphere's ground.
- **Gap:** magma and mud need a fault line, and only Earth Fault makes one. Until an Earth spell exists, those two happen only when Earth Fault is equipped from the Spell book's old moves.

While a spell charges, the caster moves at a reduced speed (my call: 40 %). A charge does not run out; releasing casts the level reached. A dodge cancels a charge without starting the cooldown.

## Decided

- Owner: spell slots on the three buttons; replaced moves; cooldown; Spell book in the dev tools; mechanics first, effects later; branch `m6.5a`, PR into `m6.5`.
- My calls, as proposed to the owner and not contested:
  - three general slots, any spell in any slot;
  - holding the button charges, releasing casts.

## My calls in this document (owner to check)

- **Today's moves stay in the pack, unbound.** Fire Patch, Water Draw, Earth Fault, Air Carry, Vent, the four Ultimates and so on are not deleted. The Spell book lists the old Control and Manipulate moves under "Old moves (for revision)", each following the active element as today. That keeps their tests and the fusions reachable in dev play, and makes "add it to the book after revision" a data change. They are not in the default loadout.
- **The old Ultimates are not in the Spell book** until they are revised: they spend the meter, which spells must not (anti-goal), and nothing else needs them.
- **One spell may sit in two slots; they share its cooldown** (the core keeps cooldowns per action).
- **The equipped spells are saved** in `settings.cfg` and restored at start, like the other dev settings.
- **The Ultimate meter stays in the core** (nothing spends it now) and its HUD readout is hidden.
- **Each spell button shows its spell's name and its cooldown** (remaining seconds or a sweep), so a player can see when it is ready.
- **Spell book layout:** a "Spell book" button in the dev toolbar opens a panel. Each spell is one row: its name and three buttons, 1, 2 and 3, to equip it into that slot. The equipped slot is highlighted.

## Constraints

- Rust stays authoritative for gameplay; Godot only presents and sends input (ADR 0007 hybrid aiming, contract v9 events).
- Pack data drives the spells; new core mechanics are general (charge levels, per-actor slot binding), not spell-specific code where the data model can carry it.
- Mac-first testing; iPad at the PR.
- The pad's release-type buttons (Control, Manipulate, Ultimate) show aim on touch-down and fire on release today; a held charge has to fit that touch flow.

## Approaches considered

- **A. Mechanics first, lab look after (chosen).** Slots, cooldowns, the Spell book and three spells in the core with stand-in visuals; lab effects in follow-up branches. The owner can play the new combat after one round of work.
- **B. Mechanics and the lab look together, one spell at a time.** Each spell arrives finished, but the new combat waits about three times as long, and every review mixes "does it play" with "does it look right".
- **C. Slots and Spell book only, with placeholder spells.** Fastest, but nothing real to judge the combat with. Dropped.

## Left to the builder

- How the core binds a slot per actor (an override over the archetype's slot table, or a spell table on the actor).
- How charge levels are modelled (a chain of hold thresholds into level actions, or one action with a level parameter).
- How Void's pull and hold are expressed (the existing `pull` field behaviour, extended to hold enemies at the centre and to drag `mobile` fields, if needed).
- The bridge API names, the pad's charge feedback, and which existing tests move to the "Old moves" path.
