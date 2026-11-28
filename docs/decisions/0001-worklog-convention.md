# 0001 — Worklog convention

**Decision:** `docs/WORKLOG.md` is an index of one-line entries. Each entry links to a detailed doc in `docs/work/`. Milestone scope lives in `docs/milestones/`, decisions in `docs/decisions/`, and device benchmarks in `docs/bench/`.

**Why:** Agents read only the index and open details on demand, which saves tokens.

**Rules:** Every work item gets a worklog line and a `work/NNNN-slug.md`. `scripts/check.sh` must pass before an entry is marked done.
