# M5 — Elements, fields & reactions
Scope:
- Element and reaction schemas on the M3a pack loader. Elements are data only (properties and tags), with no enum.
- Fields, projectiles and statuses, each carrying `owner`, `team` and lineage.
- **Resolver model:**
  - rules match on the *combined properties* of overlapping participants (e.g. heat ≥ x, moisture ≥ y);
  - outputs come only from a fixed primitive set: spawn field, transform, apply status, damage, impulse/force;
  - signature overrides are higher-priority rules;
  - no match means no reaction.
  - The initial pack's sample reactions mostly come from general rules, with at most 2 overrides.
- **Determinism:**
  - candidates are gathered from start-of-tick state;
  - applied in order of priority, then rule id, then the participants' spawn serials;
  - lineage plus a per-participant cooldown blocks re-trigger loops;
  - work over budget is deferred to a FIFO queue;
  - validation rejects equal-priority rules that can match the same participants.
- **Force primitive:**
  - radial attract/repel acting on fields and projectiles (gravity-ready);
  - **projectile redirection** (moved from arena), with a rule for transferring team and owner.
- Prime and detonate. Reactions trigger across teams-of-allies (player × companion team reactions).
- **Credit rule:** the product is owned by its detonator and keeps a contributor list. Charges the Ultimate meter (M3b hook).
- Contract v4: fields, projectiles, statuses, and semantic `reaction.<id>` events (participants, owner, position). Debug views for fields.
- Stub map from semantic ids to debug visuals.

Exit:
- Tests:
  - a general property rule fires;
  - override precedence;
  - no match means no reaction;
  - same outcome under shuffled spawn order;
  - consumption;
  - cascade and lineage limits;
  - budget deferral;
  - primed effects expire;
  - validation rejects bad refs, unknown primitives and priority ties;
  - redirection plus credit;
  - replay hash.
- **A force-like test element added through data only**, which reacts with existing elements with no new rules.
- A Mac-relative perf check with many overlapping fields.

iPad check: smoke test plus a re-run of the M4 horde benchmark.

## Design direction (addendum 002)
- **[A]** Each element has a **mechanical identity**, not a recolour. **[P]** Starting identities:
  - **fire**: aggressive area damage and burning fields;
  - **water**: displacement, slowing and freezing;
  - **earth**: barriers, terrain and heavy impact;
  - **air**: mobility, push/pull, crowd shaping.
- **[A]** Reactions serve **different tactical purposes** beyond damage: control, area denial, displacement, mobility, vision. They come from the existing fixed output primitives (spawn field, transform, status, damage, impulse). The property-driven resolver and signature overrides are unchanged.
- **[A]** Readable: every reaction has a semantic `reaction.<id>` event, a debug visual, and a short telegraph before outcomes that hurt the player.
- **[A]** No universally superior reaction: per-reaction costs, cooldowns or lifetimes in data. **[P]** A headless "reaction efficiency" report from the replay harness (damage, control time, area per input) as a balancing aid. It's optional, flagged as cost-sensitive, and should stay a test-time tool.
- **[T]** All reaction thresholds, magnitudes and lifetimes.

**Gameplay gate: elemental identity** (ADR 0009).
