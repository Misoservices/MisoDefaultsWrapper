# ``MisoDefaultsWrapper``

Keep the preferences of an app in `UserDefaults` with a property wrapper.

## Overview

Declare a property, give it a key and a default value. The property reads `UserDefaults` once, when it is created, and
saves each new value:

```swift
struct AppSettings {
    @Defaults(key: "app.launchCount") var launchCount = 0
}

var settings = AppSettings()
settings.launchCount += 1
print(AppSettings().launchCount)  // 1 after the first launch
```

There are two ways to declare a saved property:

- ``Defaults`` holds a value in any type. Nothing is notified when it changes.
- `@Published(key:)` and `@Published(jsonKey:)`, added to Combine's `Published`, also refresh the SwiftUI views that
  observe the object.

Both take a `key:` for a property list value such as a string or a number, or a `jsonKey:` for an optional or any other
`Codable` value. Read <doc:SavingPreferences> to choose, and for the traps to avoid.

The package is made for the preferences that one app sets. It does not synchronize several processes, and it does not
follow a change that other code makes in `UserDefaults`.

## Topics

### Essentials

- <doc:SavingPreferences>

### Saving a value

- ``Defaults``

### Saving a value and refreshing the views that show it

- ``Combine/Published``

### Controlling when values are saved

- ``MisoDefaultsWrapper/MisoDefaultsWrapper``
