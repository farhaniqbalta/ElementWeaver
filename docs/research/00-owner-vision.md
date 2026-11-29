# Owner vision

Element Weaver is an offline, single-player, top-down elemental action game for casual action players, targeting iPadOS first with an M1 iPad Pro as reference hardware. It should feel relaxing by default, satisfying every time magic lands, and extraordinary when the player spots and exploits a magical opportunity. Positioning, dodging and creativity carry mastery. Prefer frequent changes of encounter style, hordes that are enjoyable to destroy, reactive behaviour, readable boss spectacle and open arenas. Ordinary casting does not deplete available elements. Avoid mandatory stat farming and default enemy elemental resistance.

Two equipped elements are provisional. Discover magic primarily by doing, and acquire elements occasionally through special enemies subject to design validation. Prefer environmental sources, destructibles, behaviour-changing upgrades and optional elemental companions with distinct roles and automatic recovery. Free combat sandbox and endless survival are priorities. Session length can vary. Mystery, dark/post-collapse fantasy and regional contrast are candidates. Story and commercial concerns are secondary to enjoyable play.

Alien Shooter informs horde destruction, Archero accessible action, Breath of Fire IV discovery of combinations, and Avatar creative elemental manipulation. The designer can refine magic for unexpected, reproducible discoveries. The decisions already made are recorded in [the approved baseline](00-approved-decisions.md).

## Architecture and provenance

- Preserve standalone authoritative deterministic Rust, replay, validated data-defined packs, actor-agnostic actions and Godot input/presentation. Five slots are Strike, Control, Manipulate, Dodge and Ultimate. Preserve hybrid aim and element binding at action commitment.
- Committed effects should persist through swaps. Open element IDs exist. Fields, projectiles, statuses, forces, property rules, curated overrides and bounded cascades are planned gameplay capabilities.
- Preserve the engineering target of 300 active enemies at sustained 60 FPS on M1 iPad Pro and use 500 for stress characterization. Production art direction is open.
- Research branch base and authoritative main reviewed: `b4573d879acaf5910d33a76080c662c6c4f8ce2b`. M3b implementation and closure reviewed on PR #5 head `ed43cde66e4708c4820d9276195ca8ff855ef646`. PR #6 design proposal reviewed at `54165e28374636d728c29f8b3cb9686acaa47500`. GitHub reported both open on 2026-11-29 even though the brief described #5 as merged. M3b completion is a documented project milestone. A subsequent GitHub check confirmed PR #5 merged and `main` at merge commit `41a470ad12ae09860dde2eefb9d8f3b66072a4ae`. The pinned research snapshots above identify the revisions originally reviewed.
- Research only. Keep authoritative documents, code, assets, and both PRs untouched.
