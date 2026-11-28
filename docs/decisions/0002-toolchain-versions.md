# 0002 — Toolchain versions (pinned after M1 gate)

| Tool | Version |
| --- | --- |
| Rust | 1.100.0; targets aarch64-apple-darwin / -ios / -ios-sim |
| gdext (`godot` crate) | =0.5.6, feature `api-4-7` |
| Godot + export templates | 4.7.2.stable.official |
| Xcode / iOS SDK | iOS SDK 27.1 |

**Status:** pinned on 2026-11-29. A release build runs on the iPad Pro M1; see [bench/m1-poc](../bench/m1-poc.md). Rust/gdext is go, so no C++ fallback is needed.

**Packaging:** the bridge is a cdylib.
- `scripts/build-bridge.sh` rewrites its install name to `@rpath` and builds `godot/bin/elementweaver.ios.xcframework` (device + simulator).
- Godot's iOS export wraps it into a signed `Frameworks/libelementweaver.framework` automatically.

**Signing:** a free Personal Team (`YP5Q47APNV`). Limits: 3 sideloaded apps per device, and profiles expire after 7 days (re-run `scripts/build-ios.sh`). The preset needs `code_sign_identity_*="Apple Development"`. Revisit if TestFlight or longer installs are needed (requires a paid account).
