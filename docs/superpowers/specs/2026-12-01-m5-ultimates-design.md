# M5 refinement: element Ultimates (design)

**Status:** approved by the owner and implemented ([record and deviations](../../work/0018-m5-ultimates.md)); not validated in play.
**Decision ID:** R51-C02 (to be recorded in the [decision register](../../design-decisions.md) by the first plan task).
**Source:** owner and designer brief "M5 Ultimate Redesign" (2026-12-01), plus the owner's answers: meter policy **A**, building-block **approach 1**.
**Branch:** `m5-ultimates`, from `main` after PR #12. One independently reviewable PR. No M6 work. The branch's first commit also records earlier M6 conversation answers (M6-D01, M6-D02, M5-X01); the PR will name it.

## 1. Intent
The Ultimate becomes the reward for combat: four battlefield-scale bending techniques that expand the player's influence, work alone, and take part in the existing reactions. Today all four elements share one 220 px blast (80 damage) that creates nothing and ignores the elements.

**Success:** the owner finds each Ultimate rewarding and recognisably different on the iPad, and persistent ones remain enjoyable while ordinary combat continues. Automated tests alone do not show this.

## 2. Goals, non-goals, anti-goals
**Goals**
- Fire advances, Water rains for the longest, Earth erupts in sequence, Air gathers and redirects.
- Reactions use the existing rules; no Ultimate-only combination matrix.
- Casting commits briefly; the player moves and casts while effects persist.
- Determinism, replay, existing bounds and the M5 hardening behaviour are preserved.

**Non-goals:** M6; a new charging economy; fluid or weather simulation; raindrops; lightning; terrain change or walls; scripting; production VFX or audio; new enemy balance.

**Anti-goals:** four coloured copies of one circle; an Ultimate that refills its own meter; persistent Ultimates that are better merely because they last; decoration that suggests gameplay where none exists.

## 3. Current state (measured on `main`)
- `ultimate` is one action with no element variants, no outputs, a static circle hitbox, `meter_cost` 100.
- **Self-refunding meter.** One cast from a full meter: 5 swarm → meter 20; 25 swarm, 3 rushers or 2 bulwarks → 100 again.
- **Free-variant trap.** Readiness and cost come from the *resolved* action; a variant without `meter_cost` casts at meter 0 (probed).
- Action outputs spawn once, at active start, only along the aim, oriented along the aim.
- Fields: periodic damage/status (`tick`), radial `pull`, linear `flow`, motion, one-shot projectile or `pierce` limited to 16 hits. No periodic spawning, no tangential force, no projectile capture, no per-owner limit. A full store refuses any spawn.
- The bridge's `player_slot_action` returns the **base** action, so aim previews ignore element variants.
- Shape limits: circle radius ≤ 512; line ≤ 2048 × 512.

## 4. Approaches
| Approach | Trade-off | Verdict |
| --- | --- | --- |
| 1. A few reusable field primitives; Ultimates are data | New engine work, reusable by later content | **Chosen by the owner** |
| 2. Existing primitives only | No continuing rain, no spin or turning, 16-hit front | Rejected |
| 3. Per-Ultimate code | Breaks the data-defined element rule | Excluded |

## 5. Mechanism
Each element variant of `ultimate` spawns one **source** field through ordinary action outputs. The source does the rest.

### 5.1 New primitives (pack v4 additions; all default to today's behaviour)
| Addition | Meaning |
| --- | --- |
| phenomenon `emit: [rule]` (≤ 4) | **Repeating emitter.** Rule: `every` (≥ 1), `start` (≥ 1, default 1), `count` (default 1), `at: [[x, y]]` (1–32, in the field's own frame, x along its angle), optional `spawn` (a phenomenon), `turn_deg` (child orientation relative to the field), optional `burst {radius, damage, impulse}`. At least one of `spawn`/`burst`. At field age `a ≥ start` with `(a − start) % every == 0`, emission `k` uses entries `(k·count + i) % len`. Evaluated after motion, against the incremented age (so the final tick can emit), before expiry removal, in field slot order. Children and bursts whose position falls on or outside the arena edge are skipped, and a travelling source that reaches the edge stops emitting and ends a tick later. No randomness, no new runtime state. Bursts use the existing radial effect (team filter, mass-scaled impulse). **Validated bound:** `ceil(child lifetime / every) × count ≤ 64` per rule. |
| `projectile.max_hits` (1–1024, default 16) | Per-definition pierce limit. |
| output `turn_deg` | Orients the spawned field relative to the aim; velocity still follows the aim. |
| phenomenon `swirl` (0–5000) | **Tangential force:** bodies inside that aren't on the field's team move around its centre at least at `swirl / mass`. Fields are not swirled (they only drift inward under `pull`), so nothing orbits forever. |
| phenomenon `turns_projectiles` | A projectile not on the field's team whose position is inside changes to the field's team and credit, and leaves along the tangent at its own speed (capped at its tunnelling limit). Hit history is kept. **Once by construction:** afterwards it is on that team. |
| phenomenon `meter: false` | Damage from this phenomenon (tick, projectile, emitted burst) gives no Ultimate meter. Such a phenomenon may not apply a damaging status (validated), so no per-status state is needed. |
| phenomenon `source: true` + rule `reserved_phenomena` (default 0, shipped **8**) | **Ultimate source.** One live per (owner, definition): a new cast ends the old one (its children persist). A player with two elements has at most 2 live sources. Only sources may use the reserved slots; every other spawn, including reaction products, sees the **effective cap** `max_phenomena − reserved_phenomena`, and the reaction capacity preflight uses the same number. Validated: `reserved < max_phenomena`; no tags, no `on_vent`/`on_draw`/`on_carry`, not permanent. |
| source protection | No rule can consume or transform a source (the same guard as permanent sources). Phenomena that are sources or have `emit` are **rejected** as targets of reaction `transform`/`spawn_field`, `on_vent.residue`, `on_draw.spawn`, `rupture.spawn` and emitter `spawn`, so only an action output can create one. Tempest never turns a source. |
| action validation | An element variant must have the same `meter_cost` as its base action. |

**Why sources carry no tags:** a `wet` storm would be turned into Steam and eaten by mud trench; a `hot` front would be consumed by magma seam on crossing a fault. Only the things a source creates react.

**Existing code that fills the store to `max_phenomena` must move to the effective cap** (`magic_stress` would otherwise loop forever, and one `magic` test would panic). The test pack keeps `reserved_phenomena` 0.

**Full store:** emitter children are best-effort: skipped and counted (`refused_fields`, already hashed); the next emission tries again. Reaction products keep their required, deferred behaviour (ADR 0011 item 24). With the reservation, a cast is never lost to a full store unless the reserved slots are themselves full.

### 5.2 Meter policy (owner choice A)
The flag follows **the thing that deals the hit**, not what the hit touches. This amends ADR 0006 item 3: kill credit is unchanged, and meter gain is suppressed for these hits.
- No meter from an Ultimate's source (tick, front, bursts) or from the phenomena it creates (`meter: false` definitions).
- Meter does accrue from reaction products (Steam, magma seam, mud trench use their own definitions) and from Manipulate's own hits (a Vent burst on an Ultimate patch, a rupture across Ultimate fields). Each has a test.
- **Known risk:** reactions can refill the meter (measured: Fire beside the pool, Water + Fire, Fire then Earth; [record §6](../../work/0018-m5-ultimates.md#6-meter-and-attribution-findings)). No extra safeguard unless the owner asks.

**Builder's calls for the owner to check:**
1. An Ultimate-made patch that you only *move* (Draw or Carry) still gives no meter from its ticks.
2. An enemy bolt that Tempest turns **does** charge the meter when it hits: it is the enemy's projectile, not something the Ultimate created.
3. The base Ultimate (reachable only with no element, as in the M4 benchmark player) keeps refunding itself, so M4 baselines stay comparable.
4. A cast is committed during its wind-up (no dodge-cancel before the effect appears, so meter is never wasted); dodge can cancel any time after.

## 6. The four Ultimates (all numbers provisional)
Base `ultimate` is unchanged and remains the no-element fallback, so M4 workloads are unaffected.

| | Fire: Infernal Tide | Water: Torrential Dominion | Earth: Cataclysm | Air: Tempest |
| --- | --- | --- | --- | --- |
| Aim mode | `enemy` (drag direction; tap auto-aims) | `point`, range 360 | `enemy` | `point`, range 360 |
| Wind-up / active / recovery (ticks) | 20 / 2 / 12 | 24 / 2 / 12 | 22 / 2 / 14 | 18 / 2 / 12 |
| Move speed while casting | 0.3 | 0.3 | 0.2 | 0.5 |
| Dodge-cancel (ticks) | 21–33 | 25–37 | 23–37 | 19–31 |
| Source | `inferno_front` | `torrent` | `cataclysm` | `tempest` |
| Duration | 2.5 s | 12 s (721 ticks) | 3 s | 10 s (601 ticks) |

**Fire.** `inferno_front`: line 520 × 70 across the aim (`turn_deg` 90), 360 px/s for 150 ticks (about 900 px), piercing, `max_hits` 600, 60 damage, impulse 260. Emits every 20 ticks (from 10) three `ember_patch` at x = −170, 0, 170: 24 patches, spaced so that a water wake (radius 40) anywhere in the path from about 140 px out touches one.
`ember_patch`: radius 75, 240 ticks, `hot` `mobile`, 3 damage every 20, Vent and Carry like a heat patch.

**Water.** `torrent`: radius 300, 720 ticks, 4 damage and *soaked* every 30 (96 over its life). Emitter 1: every 45 ticks one `rain_pool` at the next of six points on a 170 px ring (at most 6 alive). Emitter 2: every 180 ticks (from 180) one `flood_water` at the next of three points (at most 3 alive).
`rain_pool`: radius 70, 270 ticks, `wet` `mobile`, soaks, Draw and Carry. `flood_water`: radius 90, 420 ticks, `wet`, soaks, Draw. Both linger after the storm for their own lifetimes. Consuming either never touches the storm.

**Earth.** `cataclysm`: a 180-tick source. Every 18 ticks (from 1) at the next of ten points spreading 120→780 px along the aim: one burst (radius 130, 45 damage, impulse 520), one `fault_line` across the aim (existing definition, so magma seam and mud trench apply), and one `crater` marker (radius 130, 20 ticks, no effect) so the blast area is visible.

**Air.** `tempest`: radius 260, 600 ticks, `pull` 220, `swirl` 260, `turns_projectiles`, 4 damage every 20 (120 over its life). Mobile fields drift to its centre and meet there.

**Reward comparison to evaluate in play** (not forced equal): Fire 60 once over a long swept area; Water 96 over 12 s in one area plus water supply; Earth 45 per eruption with heavy displacement; Air 120 over 10 s plus control.

## 7. Casting, switching, attribution
- Element binds at commitment; swapping never changes a live Ultimate. Owner, captured team and credit come from the caster, and persist after a swap or death.
- Different elements' Ultimates can overlap; the same element replaces its own.
- Recovery cancels only as authored; nothing locks the player for the effect's lifetime.

## 8. Presentation (placeholder)
- Every gameplay area is a field drawn at its authoritative size (storm circle, front line, craters, cyclone), below actors as now, with threats above.
- New field shader patterns for rain (falling streaks and ripples) and cyclone (rotating arcs); fire reuses the hot pattern. One capped audio cue per cast.
- Aim preview resolves the **element variant**, and the bridge reports the source's shape so the storm's or cyclone's radius (and the front's width) can be previewed. This also fixes element **Strike** previews, which today show the base action.
- No snapshot layout change (stays v7). Reduced-effects settings unchanged. Requirements for R11.1 are recorded there.

## 9. Validation
**Automated:** variant selection and cost validation; single meter spend; each primitive (emitter schedule and bounds, max hits, turn, swirl by mass, turning once with history, no-meter flag, source uniqueness and reservation, full store); storm continues after water is consumed; aftermath lifetimes; reactions per sequence below; signature precedence and permanent sources; swap, death and ownership; overlap of Ultimates; meter-after-cast for each element (0 with no reactions) and a reported two-Ultimate figure; replay and hash; all existing suites.

**Sequences:** Infernal Tide across a line of wakes (every wake in the path becomes Steam); storm + Fire → Steam → Vent; fire embers + Cataclysm → magma seam; water + Cataclysm → mud trench; Tempest gathering fields and turning bolts.

**Benchmarks:** spec **v7**. The magic workloads now cast element Ultimates (content change; old numbers stay as recorded). Under policy A the existing magic workloads may rarely cast an Ultimate; casts are counted and reported, not assumed. New 500-crowd workloads cycle each caster's two Ultimates with a meter top-up that lives **inside `workload::maintain` (crate-private)**: no command, bridge function or other production grant path (ADR 0006 item 5). `magic_stress` gains an Ultimates-at-full-store case. M4 definitions unchanged. Device: quick mode on the changed and new workloads only. No M7 or production claim.

**Gameplay (U4):** the brief's owner questions on the reference iPad, recorded under ADR 0009. This review is also the retest trigger for M5-X01.

## 10. Checkpoints
| Checkpoint | Content |
| --- | --- |
| U0 | This design; docs record R51-C02 |
| U1 | Shared rules (cost validation, meter flag, source rules, emitter), front primitives, Fire and Water |
| U2 | Swirl and projectile turning, Earth and Air |
| U3 | Integration, meter audit, saturation, benchmarks, docs |
| U4 | iPad review with the owner (and designer); stop before M6 |

## 11. Left to the builder
Names of tests and internal functions, placeholder colours and audio, benchmark window lengths. Any further primitive, or a change to §5.2, goes back to the owner.
