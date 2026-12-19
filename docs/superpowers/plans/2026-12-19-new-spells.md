# Five new spells Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Absolute Zero, Pressure Beam, Fire Meteor, Gathering Boulder and Star Pillar as Spell book spells, each with its lab effect and simple pack gameplay. The one new core rule is a field's hold.

**Architecture:**
- **Core:** a phenomenon may `hold` the enemies inside it. Each tick it tops up their `hitstop` until a tick, over a radius that spreads from 0. The existing hit-stop already freezes movement, actions and AI.
- **Pack:** every landing is an emitter on a field spawned at the cast (M6.5a's pattern).
- **Godot:** each effect is a port of the lab file onto `spell_effect.gd`, registered in `spell_fx.gd` `EFFECTS` (M6.5b's pattern). Book cards and poses are added to the existing tables.

**Tech Stack:** Rust (game-core, godot-bridge), Godot 4.7 GDScript and shaders.

**Spec:** `docs/superpowers/specs/2026-12-19-new-spells-design.md`

## Global Constraints

- **Lab sources:**
  - Ice 01, Fire 23 and Fire 24 from lab `main` (`8101e31`).
  - Water 23 and Earth 24 from `origin/claude/brave-einstein-dm88aq` (`b45d250`; Earth 24 after review 2).
  - Fires use look B (solar plasma).
- **Timings and sizes:** the lab's timings win. 64 px per lab metre, 60 ticks per second.
- **Pack values** (damage, cooldowns, radii, hold ticks) are exactly the spec's.
- **Big hits** controls freezes, impact frames, flash and zoom (M6.5b). Impact frames, zoom and speed lines follow each lab's rule (Earth 24: Level 3 only).
- **Effect files:** the lab's drawing code is kept unchanged except at lines marked `game:`. Each lab's crowd (`enemy()`, `_place_enemies`) and `body()` are left out. Absolute Zero keeps per-enemy crystals at `s.enemies` positions.
- **Testing:** targeted tests only, with TDD for new logic. No full suites, no `check.sh`, no iPad until the end of M6.5.
- **Bridge:** rebuild it (`scripts/build-bridge.sh macos --dev`) after every pack change, because the pack is bundled.
- **Commit trailer:** `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and the session line.

## Review Focus

1. **Hold and the caster's own team.** The player and allies are never held; only enemies are. *Test in Task 1.*
2. **A hold that outlives its field, or a field that ends early.** The hold stops when the field ends (the field lives to `until`), and a world restart clears every hit-stop. *Test in Task 1: the field expires and the enemy moves the next tick.*
3. **Held enemies still take damage, and the shatter's burst lands on them.** *Test in Task 1.*
4. **Effects anchored to a field the caster walks away from** (Absolute Zero, Beam). The effect stays at the field's position. *Checked in each unit test by moving `caster` after the field spawns.*
5. **Two new spells at once alongside an M6.5b one.** Screen merging and the longest freeze, as in M6.5b. *Not re-tested; the driver is unchanged.*

---

### Task 1: The hold rule (core)

**Files:** `crates/game-core/src/phenomena.rs` (raw and def `hold`, validation), `crates/game-core/src/field.rs` (apply it next to the pull wells, around line 1061). Test: `crates/game-core/tests/spells.rs`.

**Interfaces:**
- **Pack JSON:** `"hold": { "until": u32, "spread": u32, "radius": f32 }` on a phenomenon.
  - `until`: ticks after spawn when the hold ends; it must be ≤ lifetime.
  - `spread`: ticks for the radius to grow from 0 to `radius`; it must be > 0.
  - `radius` (px): the hold's own radius, independent of the shape (Absolute Zero's reach is 1,280 px).
- **Def:** `PhenomenonDef.hold: Option<Hold { until: u32, spread: u32, radius: f32 }>`.
- **Rule:** each tick, for each living field with a hold and `age < until`:
  - The current radius is `radius × min(1, age / spread)`.
  - Every entity whose team is not the field's `owner_team`, that is not static, and whose centre is within that radius of the field's position, gets `hitstop = max(hitstop, until − age)`.

- [ ] **Step 1: tests in `spells.rs`** (using the test pack builder the file already uses):
  - `hold_spreads_and_holds_until`:
    - A field with `hold { until: 100, spread: 50, radius: 600 }` is spawned by the player, with enemies at 100 px and 500 px walking toward the player.
    - At age 10, the 100 px enemy is held and the 500 px enemy is not.
    - At age 60, both are held; their positions don't change over 10 ticks.
    - At age 101 or later, both move again.
  - `hold_ignores_own_team`: the player inside the radius is never held.
  - `hold_takes_late_arrivals`: an enemy spawned inside the radius at age 70 is held until 100.
  - `held_enemy_takes_burst_damage`: an emitter burst at age 40 damages a held enemy.
  - `hold_validated`: `until` > lifetime, or `spread` 0, is a pack error.
- [ ] **Step 2:** `cargo test -p game-core --test spells hold` → FAIL (unknown field `hold`).
- [ ] **Step 3:** Implement the raw and def struct, validation, and the rule loop.
- [ ] **Step 4:** `cargo test -p game-core --test spells` → OK.
- [ ] **Step 5:** Commit `M6.5d: field hold (core)`.

### Task 2: The five spells in the pack

**Files:** `packs/gameplay/elemental/pack.json` (actions next to `void`/`lightning`, phenomena next to `void`'s). Test: `crates/game-core/tests/spells.rs`.

**Interfaces** (names; each field's name starts with its spell's name, which is how `spell_fx` links them):

| Spell | Action(s) | Field(s) |
|---|---|---|
| Absolute Zero | `absolute_zero` (windup 44, recovery 20, aim self) | `absolute_zero` (lifetime 444, hold `{until 444, spread 50, radius 1280}`, shatter burst at 144: radius 1280, damage 30, impulse 0) |
| Pressure Beam | `pressure_beam` (windup 92, active 36, recovery 14, aim along the movement or enemy direction like the strike) | `pressure_beam_line` (a line of 614 px along the aim from the caster; lifetime 125 from the ignition): <br>• slices: bursts every 6 ticks from 0 to 36 at points 0 to 614 px along it, radius 35, damage 10 (each point once, as the cut passes it) <br>• eruption: bursts at 96–124 at 8 points along it, radius 109, damage 45, impulse 500, each spawning `wet_ground` |
| Fire Meteor | `fire_meteor` (windup 34, recovery 20, point, range 420) | `fire_meteor_fall` (lifetime 167, burst at 166: radius 230, damage 70, impulse 800, spawning `heat_patch` ×4 round the scorch) |
| Gathering Boulder | charge `boulder` (levels 0/120/190 → `boulder_1..3`, speed_mul 0.4, point, range 420); `boulder_N` (windup 12, recovery 12, point) | `boulder_drop_N` (lifetime 24, burst at 23: radius 115/166/218, damage 25/40/60, impulse 380/480/600, spawning `fault_line` ×(N+1) radiating out) |
| Star Pillar | `star_pillar` (windup 58, recovery 14, point, range 420) | `star_pillar_star` (lifetime 254): <br>• eruption burst at 134: radius 205, damage 25, impulse 450, spawning `heat_patch` <br>• pillar bursts every 20 ticks from 134 to 253: radius 70, damage 12 |

- Cooldowns: 900, 600, 720, 480 and 600 (spec).
- Spell ticks line up with the lab:
  - Absolute Zero's slam is tick 44.
  - Meteor: 34 + 166 = 200, the lab's BOOM.
  - Pillar: 58 + 134 = 192, the lab's ERUPT.
  - Beam: ignition 92; eruption 92 + 96 = 188.
- If the line's bursts can't be placed along the field's angle with the existing `emit.at`, use one emitter per point with `at` offsets in the field's frame. That is a ruling for the ledger, not a new rule.

- [ ] **Step 1: tests in `spells.rs`:**
  - `new_spells_lab_timings`: each action's windup, field lifetime and burst `start` as in the table.
  - `meteor_lands_at_200`: the player casts at a dummy 200 px away. Its health is full at tick 199 and down by 70 at tick 201.
  - `boulder_hold_190_casts_level_3`.
  - `absolute_zero_holds_and_shatters`: an enemy at 300 px is held from about tick 44 + 12 and takes 30 damage at 44 + 144.
- [ ] **Step 2:** Run them → FAIL.
- [ ] **Step 3:** Add the pack entries; rebuild the bridge.
- [ ] **Step 4:** `cargo test -p game-core --test spells` → OK.
- [ ] **Step 5:** Commit `M6.5d: five new spells in the pack`.

### Task 3: Book, driver and poses

**Files:**
- `godot/main.gd`: `SPELL_BOOK` gains `["absolute_zero", "Absolute Zero", "ice"]`, `["pressure_beam", "Pressure Beam", "water"]`, `["fire_meteor", "Fire Meteor", "fire"]`, `["boulder", "Gathering Boulder", "earth"]` and `["star_pillar", "Star Pillar", "fire"]`.
- `SPELL_VFX_FIELDS` gains the new field names.
- `godot/character/hero_pose.gd`: `absolute_zero` and `fire_meteor` are ultimate; `pressure_beam` is ultimate (its active part a strike); `boulder` is a charge with `boulder_N` a strike; `star_pillar` is cast. `CHARGES` gains `boulder`.
- Tests: `spell_book_test` (8 cards; Absolute Zero's card reads `ice · point`) and `hero_pose_test` (the new names map as listed).

- [ ] **Step 1:** Write the tests → FAIL. **Step 2:** Implement. **Step 3:** Run `spell_book_test hero_pose_test` → OK. **Step 4:** Commit `M6.5d: new spells in the book, poses`.

### The five effects (Tasks 4–8, one each, in this order)

### Task 4: Absolute Zero effect

Port `ice-01-absolute-zero/zero_fx.gd` to `godot/vfx/spells/zero.gd` per the table and steps below.

### Task 5: Fire Meteor effect

Port `fire-23-meteor/meteor_fx.gd (look B)` to `godot/vfx/spells/meteor.gd` per the table and steps below.

### Task 6: Star Pillar effect

Port `fire-24-star-pillar/pillar_fx.gd (look B)` to `godot/vfx/spells/pillar.gd` per the table and steps below.

### Task 7: Pressure Beam effect

Port `water-23-pressure-beam/beam_fx.gd` to `godot/vfx/spells/beam.gd` per the table and steps below.

### Task 8: Gathering Boulder effect

Port `earth-24-gathering-boulder/boulder_fx.gd` to `godot/vfx/spells/boulder.gd` per the table and steps below.

#### Shared table and steps for Tasks 4–8


| Task | Spell | Lab file | Effect file | Its own checks in `spell_vfx_test` |
|---|---|---|---|---|
| 4 | Absolute Zero | `ice-01-absolute-zero/zero_fx.gd` | `godot/vfx/spells/zero.gd` | the front's radius at lab ticks 10 and 50; a crystal per enemy inside the reach; the shatter freeze is 6; it stays at the field when `caster` moves; finished after snow + thaw |
| 5 | Fire Meteor | `fire-23-meteor/meteor_fx.gd` (look B) | `godot/vfx/spells/meteor.gd` | the fireball is at the field position at the landing; the freeze is 8; impact frames when big only |
| 6 | Star Pillar | `fire-24-star-pillar/pillar_fx.gd` (look B) | `godot/vfx/spells/pillar.gd` | the star reaches the field at HIT; the pillar lasts 120; the freeze is 6 |
| 7 | Pressure Beam | `water-23-pressure-beam/beam_fx.gd` | `godot/vfx/spells/beam.gd` | the line runs from the cast position along the aim and stays when `caster` moves; freezes of 5 then 12 |
| 8 | Gathering Boulder | `earth-24-gathering-boulder/boulder_fx.gd` | `godot/vfx/spells/boulder.gd` | the boulder radius at hold 60/120/190 is 0.6/1.0/1.45 m; it follows the aim point while charging; the freeze is 3/5/12; impact frames at Level 3 only |

Each task follows the same steps:
- [ ] **Step 1:** Write the unit check (above) → FAIL (the file is missing).
- [ ] **Step 2:** Copy the lab's shaders into `godot/vfx/spells/<name>/`. Reuse `godot/vfx/fire/` files that are byte-identical. Additive shaders get M6.5b's alpha and linearise fix.
- [ ] **Step 3:** Generate the effect from the lab file with the `game:` changes:
  - the clock: the effect's tick from the action and field state, as in M6.5b's Void and javelin;
  - the anchor;
  - freeze, screen and shake mapped to the driver's keys;
  - the crowd and `body()` removed.

  Register it in `spell_fx.gd` `EFFECTS`.
- [ ] **Step 4:** Run `spell_vfx_test` → OK. Take a windowed capture by play (scratch `_spell_capture.gd`, `--spell=<slot>` after equipping) and compare it by eye with the lab's `beats.jpg`.
- [ ] **Step 5:** Measure the cost headless (scratch `_spell_bench.gd`) and write it in the ledger.
- [ ] **Step 6:** Commit `M6.5d: <Spell> effect (<Lab id>)`.

Task 4 also adds `_check_absolute_zero` to `spell_main_test`: cast by play; an enemy 300 px away doesn't move for 300 ticks after the ice reaches it; the effect is `zero.gd`.

### Task 9: Record and PR

- [ ] Work doc `docs/work/0047-m6.5d-new-spells.md` with the five contact sheets and the costs, plus a WORKLOG line.
- [ ] Final review of the branch, then fixes.
- [ ] Push `m6.5d` and open a PR into `m6.5c` while #41 is open.
- [ ] iPad: only if this closes M6.5 (ask the owner).
