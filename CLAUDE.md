# CLAUDE.md

MisoDefaultsWrapper is part of the MisoKit tools family; its consumer is MisoPrint, which pins tags.

- Process, who writes here and requests: [misocanvaskit/CLAUDE.md](../misocanvaskit/CLAUDE.md).
- Versions and public API rules: [misocanvaskit/STABILITY.md](../misocanvaskit/STABILITY.md) (plain semver).
- Differences here: Swift 6 mode and warnings as errors, but no MainActor default isolation (it would change the public
  API isolation); the platform floors in `Package.swift` stay.
- Check: `swift build` and `swift test`. Release check: `../misocanvaskit/Foreman/bin/gate.sh MisoDefaultsWrapper`.
- Every change adds a line under `## Unreleased` in CHANGELOG.md, ending with its request id.
