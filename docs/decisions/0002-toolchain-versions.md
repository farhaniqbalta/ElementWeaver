# 0002 — Toolchain versions (provisional)

| Tool | Version |
| --- | --- |
| Rust | 1.100.0; targets aarch64-apple-darwin / -ios / -ios-sim |
| gdext (`godot` crate) | =0.5.6, feature `api-4-7` |
| Godot | 4.7.2 stable (current brew cask) |
| Xcode / iOS SDK | iOS SDK 27.1 |

**Status:** provisional. Rust cross-compiles for iOS. The pins become final once the M1 exit is met: a release build running on the physical iPad.

**Packaging:** the bridge is a cdylib. `scripts/build-bridge.sh` rewrites its install name to `@rpath` and wraps the device and simulator slices in `godot/bin/elementweaver.ios.xcframework`, which `godot/elementweaver.gdextension` references.
