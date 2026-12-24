# Saving Preferences

Choose how to store each value, show it in SwiftUI, delay the writes, and avoid the common traps.

## Overview

Each saved property needs two choices: how the value is stored (`key:` or `jsonKey:`), and whether a change must be
published (`@Published`) or not (`@Defaults`).

### Choose between key and jsonKey

| Value | Parameter | Stored as |
| --- | --- | --- |
| `String`, `Bool`, a number, `Date`, `Data` | `key:` | The value itself |
| An array or a dictionary of these | `key:` | The value itself |
| An optional | `jsonKey:` | JSON data |
| `URL`, an enumeration, a structure, a class | `jsonKey:` | JSON data |

A value stored with `key:` can be read by any other code that uses `UserDefaults`. A value stored with `jsonKey:` is a
`Data` object, and its type must be `Codable`.

```swift
enum Theme: String, Codable {
    case light, dark
}

struct AppearanceSettings {
    @Defaults(key: "appearance.accent") var accent = "blue"
    @Defaults(key: "appearance.recentColors") var recentColors = ["red", "green"]
    @Defaults(jsonKey: "appearance.theme") var theme = Theme.light
    @Defaults(jsonKey: "appearance.background") var background: URL? = nil
}

var settings = AppearanceSettings()
settings.recentColors.append("orange")
settings.theme = .dark
print(AppearanceSettings().recentColors.count)  // 3
print(AppearanceSettings().theme)               // dark
```

### Show a saved value in SwiftUI

A view does not follow a ``Defaults`` property. Put the value in an `ObservableObject` with `@Published`:

```swift
final class SoundModel: ObservableObject {
    @Published(key: "sound.enabled") var isEnabled = true
    @Published(key: "sound.volume") var volume = 0.5
}

struct SoundView: View {
    @ObservedObject var model: SoundModel

    var body: some View {
        VStack {
            Toggle("Sound", isOn: $model.isEnabled)
            Slider(value: $model.volume, in: 0...1)
                .disabled(!model.isEnabled)
        }
    }
}
```

### Delay the writes

Add a store to ``MisoDefaultsWrapper/MisoDefaultsWrapper/lockedUserDefaults`` to stop all writes to it, for example
until the user accepts that the app keeps data:

```swift
struct ConsentSettings {
    @Defaults(key: "consent.nickname") var nickname = "Guest"
}

MisoDefaultsWrapper.lockedUserDefaults.insert(.standard)
var settings = ConsentSettings()
settings.nickname = "Alex"  // in memory only

MisoDefaultsWrapper.lockedUserDefaults.remove(.standard)
settings.nickname = settings.nickname  // set again, to save it
```

### Use another store in tests and previews

Pass a `userDefaults:` argument from an initializer. With `nil`, the values stay in memory, so a test or a preview does
not change the real preferences:

```swift
struct GameSettings {
    @Defaults var level: Int

    init(store: UserDefaults? = .standard) {
        _level = Defaults(wrappedValue: 1, key: "game.level", userDefaults: store)
    }
}

var testSettings = GameSettings(store: nil)
testSettings.level = 7
print(testSettings.level)               // 7
print(GameSettings(store: nil).level)   // 1
```

### Avoid the common traps

- **An optional, a URL or a structure with `key:`.** The compiler accepts it, but saving a value that is not a property
  list raises an exception that ends the program. Use `jsonKey:`.
- **Two properties on the same key.** Each keeps its own copy in memory and does not see the changes of the other. With
  `@Published`, only the last one created still saves.
- **A change inside a class.** Only the assignment of the property is saved. Prefer a structure: a change to one of its
  fields sets the whole property.
- **A `Codable` type that changed.** When the stored data no longer decodes, the property takes its default value.
  ``Defaults`` leaves the old data in place until you set the property; `@Published` replaces it at once. Add new fields
  as optionals, or write a decoder that accepts the old data.
- **A lock on another instance.** `UserDefaults(suiteName:)` gives a new object at each call. Keep one, and use it both
  for the wrapper and for the lock.
