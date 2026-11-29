# 0002 — Toolchain versions (pinned after M1 gate)

| Tool | Version |
| --- | --- |
| Rust | 1.100.0; targets aarch64-apple-darwin / -ios / -ios-sim |
| gdext (`godot` crate) | =0.5.6, feature `api-4-7` |
| Godot + export templates | 4.7.2.stable.official |
| Xcode / iOS SDK | iOS SDK 27.1 |

**Status:** pinned on 2026-11-29. A release build runs on the iPad Pro M1; see [bench/m1-poc](../bench/m1-poc.md). Rust/gdext is go, so no C++ fallback is needed.

**Enforcement:**
- `rust-toolchain.toml` pins Rust 1.100.0 plus targets, and rustup installs it automatically.
- `rust-version = "1.100"` is set in Cargo.
- `godot = "=0.5.6"` is an exact pin, and `Cargo.lock` is committed.
- `scripts/check.sh` fails if the installed Godot isn't `4.7.2.stable`.
- CI (`.github/workflows/check.yml`, ubuntu) runs the Rust checks on every PR and on pushes to main. The Godot smoke test runs locally only, because it needs Godot on macOS.

**Bridge cost policy (PR #1 review):** keep measuring bridge costs at every benchmark. No `unsafe` or zero-copy optimisation unless a measurement shows the bridge limits a gate.

**Packaging:** the bridge is a cdylib.
- `scripts/build-bridge.sh` rewrites its install name to `@rpath` and builds `godot/bin/elementweaver.ios.xcframework` (device + simulator).
- Godot's iOS export wraps it into a signed `Frameworks/libelementweaver.framework` automatically.

**Signing:** a free Personal Team (`YP5Q47APNV`). Limits: 3 sideloaded apps per device, and profiles expire after 7 days (re-run `scripts/build-ios.sh`). The preset needs `code_sign_identity_*="Apple Development"`. Revisit if TestFlight or longer installs are needed (requires a paid account).
