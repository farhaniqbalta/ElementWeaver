# Spell book UI rework (M6.5c) · short design

Date: 2026-12-19. Branch `m6.5c`, off `m6.5b` (PR #40 is still open).

## Intent

The owner asked for a rework of the Spell book UI before the five new spells arrive. It stays a dev tool for now ("dev tools for now, it can be player picks later"). It has to:
- work well on the iPad;
- stay easy to scan with 8 spells and the old moves;
- be laid out so it can later become the player's loadout screen.

Today it is a text list: one row per spell, with toggle buttons 1, 2 and 3 for Control, Manipulate and Ultimate.

## Approaches

- **A. Slots first (picked by the owner).** Three slot tiles show what is equipped. Tap a tile, then tap a spell card to equip that spell there. One tap per change, it grows to any number of spells, and it is closest to a future player screen.
- **B. Tidy table.** The same rows with slot columns and bigger buttons. The cheapest option, but it still reads like a form and gets long.
- **C. Drag a card onto a slot.** The most game-like, but dragging is fiddly on touch and it is the most work for a dev tool.

## Design

```
┌ Control ──────┐┌ Manipulate ───┐┌ Ultimate ─────┐   [Close]
│ Void          ││ Water Sphere  ││▶Lightning     │   ← the selected slot is highlighted
└───────────────┘└───────────────┘└───────────────┘
[Void        ] [Water Sphere] [Lightning   ] [ … ]   ← spell cards, 4 per row
 air · point    water · charge lightning · charge
 10 s           8 s            8 s
▸ Old moves (for revision)                           ← collapsed; the same cards
```

- **Opening:** it opens from the dev toolbar's Spell book button, as a panel centred over the game. The game keeps running, as it does now. Close it with Close or with the toolbar button.
- **Slot tiles:** there are three, each showing its slot and the spell equipped there. One is selected (Control when the book opens), and tapping a tile selects it.
- **Spell cards:** one per Spell book entry. Each card shows:
  - the spell's name;
  - its element and its cast (point or charge);
  - its cooldown in seconds.

  The card equipped in the selected slot is highlighted. A card equipped in another slot shows that slot's initial (C, M or U).
- **Equipping:** tapping a card equips it in the selected slot, through the existing `_equip`, which saves it. The selection stays where it is.
- **Old moves:** they sit in a collapsed "Old moves (for revision)" section that uses the same cards.
- **Data:**
  - Cooldown and charge come from the pack through the bridge: a new `spell_info(name)` returns `{aim, cooldown (ticks), charge (bool)}`. `action_hitbox` takes an action index, and the book knows spells by name. This needs a bridge rebuild.
  - The element is presentation only, set in main.gd's book list next to the name.
  - A card's element colour comes from the pad's element colours. Elements the pad has no colour for (lightning, ice) get one in the book (my call: lemon and pale blue).
- **Touch:** tiles and cards are at least 64 px tall.

## Non-goals

- A player-facing menu, pausing, or a loadout screen outside the dev tools.
- Spell descriptions, icons or art.
- Drag and drop.

## Tests

`spell_book_test` is updated:
- tapping a slot tile and then a card equips that spell in that slot, and it is saved;
- cards show the cooldown and point or charge from the pack;
- the old moves section opens and equips.

## Left to the builder

Spacing, colours and font sizes within the layout above.

The new spells go on a later branch, `m6.5d` (my call), so that this rework is its own small PR.
