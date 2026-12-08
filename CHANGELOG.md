# Changelog

## Unreleased

- README: installation and requirements.

## 1.0.3 (2026-12-07)

- Doc comments and unit tests for every public symbol, warnings as errors, `swift-tools-version` 6.2 (was 6.0, so a
  Swift 6.2 toolchain, Xcode 26 or later, is required). No API or behavior change; the public API keeps its isolation
  (no `MainActor` default).

## 1.0.2 (2026-11-28)

- Swift 6: `lockedUserDefaults` and `Cancellables.userDefaults` are concurrency-safe; package in Swift 6 language mode.
