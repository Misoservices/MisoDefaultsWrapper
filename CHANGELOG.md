# Changelog

## Unreleased

## 1.0.4 (2026-12-24)

- README: installation and requirements.
- DocC documentation: landing page, an article on saving preferences, and tested examples. The README is corrected on
  when a value is read and on values held in a class.
- Fix: `@Published(key:)` and `@Published(jsonKey:)` no longer write to `UserDefaults` at creation when the key already
  holds something. A stored value that cannot be read, for example JSON from a newer version of the app, was replaced by
  the default value; it now stays until the app sets the property. An absent key still receives the default value.
- Fix: a `key:` property set to a value that `UserDefaults` does not accept no longer ends the program. `nil` removes
  the key, and a `URL` is saved and read as `UserDefaults` does it. Any other value that is not a property list, such as
  a structure, is kept in memory and not saved, with an error in the log that points to `jsonKey:`.

## 1.0.3 (2026-12-07)

- Doc comments and unit tests for every public symbol, warnings as errors, `swift-tools-version` 6.2 (was 6.0, so a
  Swift 6.2 toolchain, Xcode 26 or later, is required). No API or behavior change; the public API keeps its isolation
  (no `MainActor` default).

## 1.0.2 (2026-11-28)

- Swift 6: `lockedUserDefaults` and `Cancellables.userDefaults` are concurrency-safe; package in Swift 6 language mode.
