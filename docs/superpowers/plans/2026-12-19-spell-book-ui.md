# Spell book UI rework Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the dev Spell book's text rows with the slots-first layout: three slot tiles, spell cards and a collapsed old-moves section.

**Architecture:** The bridge gains `spell_info(name)` (aim, cooldown, charge) read from the pack. main.gd's `_build_spell_book` builds the tiles and cards. Equipping goes through the existing `_equip`, which stays the single place that equips and saves.

**Tech Stack:** Rust (godot-bridge, gdext), Godot 4.7 GDScript.

**Spec:** `docs/superpowers/specs/2026-12-19-spell-book-ui-design.md`

## Global Constraints

- It stays a dev tool: it opens only from the dev toolbar's Spell book button, and the game keeps running behind it.
- Tiles and cards are at least 64 px tall.
- The cards' cooldown and point/charge come from the pack, never hard-coded.
- Element colours come from `action_pad.gd` `ELEMENT_COLORS`. The book adds `lightning` (lemon, `Color(1.0, 0.95, 0.45)`) and `ice` (pale blue, `Color(0.7, 0.9, 1.0)`). Old moves are grey.
- The saved choice (`settings.cfg` `[dev] spells`) and its restart behaviour are unchanged.

## Review Focus

1. **The same spell in two slots.** Its card shows both slots' initials, and equipping one slot leaves the other alone. *Test: Lightning on Control and Ultimate shows "C" and "U".*
2. **A rejected equip** (`set_player_spell` returns false). The tile and card highlights must not change. *Covered by `_equip`'s early return. Test: the highlights still match `spells` after every tap.*
3. **Opening the book after a restart or world change.** Tiles show what is equipped now, not what was equipped when the book was built. *Test: after `_restart()`, the tiles match.*
4. **The old moves section closed.** Its cards are hidden, but a slot holding an old move still names it on its tile.
5. **Many spells.** The grid wraps at 4 per row without growing the panel off-screen for 8 spells plus 2 old moves. *Check by eye in the Mac capture.*

---

### Task 1: `spell_info` in the bridge

**Files:**
- Modify: `crates/godot-bridge/src/lib.rs` (next to `set_player_spell`).

**Interfaces:**
- Produces: `sim.spell_info(name: String) -> Dictionary`, which returns `{"aim": "point"|"enemy"|"movement", "cooldown": int ticks, "charge": bool}`, or `{}` for an unknown name.

- [ ] **Step 1:** Add `#[func] fn spell_info(&self, name: GString) -> VarDictionary`. It uses `self.pack.action(&name.to_string())` and then `self.pack.action_def(id)`, and reports the aim mode the way `action_hitbox` does, plus `def.cooldown` and `def.charge.is_some()`.
- [ ] **Step 2:** Run `cargo build -p godot-bridge` and `scripts/build-bridge.sh macos --dev`. Expected: both build.
- [ ] **Step 3:** The check is Task 2's test, which reads the values through the bridge. Commit `M6.5c: spell_info in the bridge`.

### Task 2: the slots-first Spell book

**Files:**
- Modify: `godot/main.gd`, at `SPELL_BOOK` / `OLD_MOVES` (lines 82–89) and `_build_spell_book`, `_refresh_book` (lines 489–530).
- Test: `godot/tests/spell_book_test.gd`.

**Interfaces:**
- Consumes: `sim.spell_info(name)` (Task 1) and `_equip(index, action, save)` (unchanged).
- Produces, in main.gd:
  - `SPELL_BOOK` entries become `[action, name, element]`, for example `["void", "Void", "air"]`, `["water_sphere", "Water Sphere", "water"]` and `["lightning", "Lightning", "lightning"]`. `OLD_MOVES` entries become `[action, name, ""]`.
  - `book_tiles: Array[Button]`: three toggle buttons, one per `SPELL_SLOTS` entry, in that order.
  - `book_cards: Dictionary`: action → Button (toggle).
  - `book_slot: int`: the selected slot index, 0 when the book is built.
  - `old_toggle: Button` and `old_box: Control` (hidden until `old_toggle` is pressed).
  - `_card_text(action: String) -> String`: three lines. The first is the name plus the initials of every slot it is in other than the selected one (for example `"Lightning  U"`). The second is `"<element> · point|charge"`. The third is `"<cooldown / 60> s"`, rounded to whole seconds. Old moves read `"old · point|charge"` on the second line.
  - `book_buttons` is removed.

- [ ] **Step 1: Rewrite the book checks in `spell_book_test.gd`** (the charge and Void gesture checks stay; only their equip lines change):
  - The tiles name what is equipped: `main.book_tiles[i].text` contains `"Void"`, `"Water Sphere"` and `"Lightning"`.
  - `main.book_tiles[0].pressed.emit()`, then `main.book_cards["lightning"].pressed.emit()`. Control becomes `lightning`; the saved spells are `["lightning", "water_sphere", "lightning"]`; the Lightning card is pressed and the Void card is not.
  - Lightning is on Control and Ultimate, with Control selected, so `main._card_text("lightning")` contains `"U"` and not `"C"`.
  - `main._card_text("water_sphere")` contains `"water · charge"` and `"8 s"`. `main._card_text("void")` contains `"air · point"` and `"10 s"`.
  - After `_restart()`, `book_tiles[0].text` contains `"Lightning"`.
  - `old_box.visible` is false. After `old_toggle.pressed.emit()` it is true. Then `book_tiles[1].pressed.emit()` followed by `book_cards["control_placeholder"].pressed.emit()` puts `control_placeholder` on Manipulate, and `book_tiles[1].text` contains `"Old Control"`.
  - The Void-on-Ultimate gesture check equips through `book_tiles[2]` and then `book_cards["void"]`.
  - After every tap, each tile's pressed state equals `i == book_slot`, and each card's pressed state equals `spells[book_slot] == action`.
- [ ] **Step 2:** Run `gtests.sh spell_book_test`. Expected: FAIL, because `book_tiles` does not exist.
- [ ] **Step 3: Build the book in `_build_spell_book` / `_refresh_book`:**
  - A PanelContainer centred over the game, holding:
    - a row with the 3 tiles and a Close button;
    - an `HFlowContainer` of cards (each card at least 200×96, its element colour on the button's `font_color` or a left stripe);
    - `old_toggle` ("▸ Old moves (for revision)") with `old_box` below it, holding the old cards.
  - A tile's text is `"<Slot>\n<equipped name>"`.
  - Tapping a tile sets `book_slot` and refreshes. Tapping a card calls `_equip(book_slot, action)`; `_equip` already calls `_refresh_book`.
  - `_refresh_book` sets every tile's and card's text and pressed state from `spells` and `book_slot`.
  - The toolbar's Spell book button also refreshes when it opens the book.
- [ ] **Step 4:** Run `gtests.sh spell_book_test dev_tools_test main_input_test smoke`. Expected: all OK.
- [ ] **Step 5:** Take a Mac windowed capture with the book open (a scratch script that opens the dev tools and the book, then saves a screenshot). Check by eye that 3 spells and 2 old moves fit and wrap (Review Focus 5).
- [ ] **Step 6:** Commit `M6.5c: slots-first spell book`.

### Task 3: Record, iPad, PR

- [ ] Work doc `docs/work/0046-m6.5c-spell-book-ui.md` with the capture `docs/work/0046-spell-book.png`, plus one WORKLOG line.
- [ ] Final review of the branch, then fixes.
- [ ] `scripts/build-ios.sh 00008103-0005083E3A23001E` and launch it.
- [ ] Push `m6.5c` and open a PR into `m6.5b` while #40 is open.
