# 0001 — Repo scaffold (M0)

## Done
- Cargo workspace (`Cargo.toml`) with two crates:
  - `crates/game-core`: pure simulation, must never depend on Godot.
  - `crates/godot-bridge`: stub; depends on game-core. gdext is added in M1 after version validation.
- `scripts/check.sh`: runs fmt check, clippy with `-D warnings`, and tests.
- `.gitignore`: covers Rust target, Godot `.godot/`, export and iOS build outputs.
- `docs/`: the layout from ADR [0001](../decisions/0001-worklog-convention.md); `requirements.md` is a copy of the source requirements.

## Verification
`scripts/check.sh` passes.

## Not done / notes
- No gdext dependency, Godot project or CI yet. These come in M1.
