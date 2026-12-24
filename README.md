# MisoDefaultsWrapper

## A lightweight UserDefaults Swift wrapper

The goal of this yet-another defaults wrapper is to provide a very simple wrapper for any given data. The use-case being the preferences, as set by an application.

It is not meant as a full synchronization system between multiple applications. As such, it reads each object once, when the property is created, and keeps it in memory. It then saves the data back to `UserDefaults` on write.

Compared to other UserDefaults wrapper, the MisoDefaultsWrapper doesn't try to be fancy or all-encompassing. As such, there are two ways to create a key: through the `key:` parameter or the `jsonKey:` parameter. For simple values that are known to the `UserDefaults` system, the `key:` parameter is perfect. It also takes a `URL`, and an optional whose default value is `nil`. For more complex objects, the `jsonKey:` parameter works its magic, as long as you implement your class or struct as `Codable`.

Since the data is kept in-memory, there is no registration involved either.

The full documentation, with examples, opens in Xcode with Product > Build Documentation.

### Installation

Swift Package Manager, in `Package.swift`:

```swift
.package(url: "https://github.com/Misoservices/MisoDefaultsWrapper.git", from: "1.0.0"),
```

then add `"MisoDefaultsWrapper"` to your target's dependencies.

Requirements: macOS 10.15, iOS 13, tvOS 13 or watchOS 6, and a Swift 6.2 toolchain (Xcode 26 or later) from 1.0.3 on.


### Published object

`@Published` publishes and saves each new value assigned to the property. A change to a field of a structure counts as a new value. A change inside a class does not, even if the class is an `ObservableObject`: assign the property again to save it.


## Usage

### Storing a simple key

```swift
import MisoDefaultsWrapper

@Defaults(key: "AFunKey")
public var mySimpleObject = "A Simple Text"
```


### Storing a key in json

The value can be an optional, with any default value: `nil` is stored too.

```swift
import MisoDefaultsWrapper

@Defaults(jsonKey: "ABiggerObject")
public var mySimpleObject: MyCodableObject? = nil
```


### Using Combine to publish a simple key

```swift
import MisoDefaultsWrapper

@Published(key: "activationRequest")
public var activationRequest: Bool = false
```


### Using Combine to publish a `Codable` key

```swift
import MisoDefaultsWrapper

@Published(jsonKey: "somethingBig")
public var somethingBig = MyCodableStruct()
```


### Disallow saving into a particular User Default

```swift
import MisoDefaultsWrapper

// Disallow saving until we know we can
MisoDefaultsWrapper.lockedUserDefaults.insert(.standard)

// Allow saving
MisoDefaultsWrapper.lockedUserDefaults.remove(.standard)
```


## Colophon

[The official address for this package][0]

[The git / package url][1]

This package is created and maintained by [Misoservices Inc.][2] and is [licensed under the BSL-1.0: Boost Software License - Version 1.0][3].


[0]: https://github.com/Misoservices/MisoDefaultsWrapper
[1]: https://github.com/Misoservices/MisoDefaultsWrapper.git
[2]: https://misoservices.com
[3]: https://choosealicense.com/licenses/bsl-1.0/
