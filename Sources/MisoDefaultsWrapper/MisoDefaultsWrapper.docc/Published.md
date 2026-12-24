# ``MisoDefaultsWrapper/Combine/Published``

Initializers that save a published property in `UserDefaults`.

## Overview

Give `@Published` a key, and the property of an `ObservableObject` is restored when the object is created, then saved at
each change:

```swift
final class ReadingModel: ObservableObject {
    @Published(key: "reading.fontSize") var fontSize = 16
}

struct ReadingView: View {
    @ObservedObject var model: ReadingModel

    var body: some View {
        Stepper("Font size: \(model.fontSize)", value: $model.fontSize, in: 10...40)
    }
}
```

Use one object for each key. When a second published property is created on the same key and the same store, the first
one still publishes but no longer saves.

## Topics

### Publishing a property list value

- ``init(wrappedValue:key:)``
- ``init(wrappedValue:key:userDefaults:)``

### Publishing a Codable value as JSON

- ``init(wrappedValue:jsonKey:)``
- ``init(wrappedValue:jsonKey:userDefaults:)``
