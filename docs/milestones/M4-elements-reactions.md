# M4 — Elements, fields & reactions
Scope:
- Gameplay pack loader: JSON/serde with `schema_version` and load-time validation of refs, properties, priorities and primitives.
- Elements defined by data (properties + tags), no enum.
- Fields, projectiles, statuses.
- Reaction resolver:
  - tag/property-threshold rules with explicit priority;
  - signature overrides are higher-priority rules;
  - no match means no reaction;
  - stable order; consumption and lifetime;
  - cascade depth limit and per-tick budget.
- Prime and detonate. Initial pack: fire, water, earth, air.
Exit: tests for override precedence, no-match, ordering, consumption and cascade limits; a test element added purely through data.
iPad check: build-ios.sh install + launch smoke test at milestone end (ADR 0003).
