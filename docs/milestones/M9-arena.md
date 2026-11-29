# M9 — Arena systems
Scope:
- Environmental sources, hazards and containers (puddles, grass, oil drums, tanks) as data on existing primitives.
- Enemy-ranged-attack redirection integration. The redirection primitive itself is in M5.
- **Visibility ADR first.** Minimum: light sources are entities with a radius, and `is_lit(pos)` gates auto-targeting and AI detection. Settle whether the companion's light reveals enemies. Visibility state is included in the hash and snapshot.

Exit tests:
- a container releases its element once when destroyed;
- grass ignites and spreads, capped by the cascade budget;
- a puddle primes a reaction;
- a redirected projectile switches team and damages its original side, with credit going to the redirector;
- a destroyed obstacle invalidates the flow field;
- an unlit target can't be auto-targeted, and lighting it fixes that;
- a new source type added through data only;
- replay hash.

iPad check: smoke test plus the horde benchmark re-run.
