# 0009 — Gameplay quality gates

**Decision:** Each of these milestones adds a **qualitative gameplay gate**: an owner/designer playtest on the physical iPad with placeholder assets. It sits alongside the existing engineering exit (automated tests), iPad check and performance gates. A milestone is complete when all of them pass, or when the owner explicitly accepts a failed gate with follow-up actions recorded.

| Gate | Criteria |
| --- | --- |
| **M3b: combat feel** | Movement and dodging feel responsive. Basic attacks feel satisfying with placeholder graphics. Aiming behaves predictably. Combo transitions feel natural. Touch controls don't create unnecessary friction. |
| **M5: elemental identity** | Elements feel mechanically distinct. Reactions are readable and understandable. Different reactions serve different tactical purposes. |
| **M6.5: core enjoyment** | Element switching feels natural during combat. Players discover combinations independently. Multiple combat strategies are viable. The sandbox stays engaging through a **15-minute playtest** [T]. |
| **M10: replayability** | Different builds encourage different playstyles. Upgrades meaningfully change combat. Difficulty rises without excessive enemy health scaling. Players voluntarily want another run. |

**How it's recorded:** each gate playtest gets a short `docs/playtests/<milestone>-<date>.md` with the criteria, pass/concern per item, the device and build, and the tunables changed as a result. The worklog links it like any other work item.

**Why:** the design review found the plan judged engineering correctness and performance but never whether combat is fun. "Engine-first must not mean gameplay-feel-last."

**Not a substitute for:** automated tests, replay determinism, or the horde benchmark (ADR 0003/0005).
