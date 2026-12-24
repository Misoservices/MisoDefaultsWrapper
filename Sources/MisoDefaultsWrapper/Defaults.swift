//
//  Defaults.swift
//  MisoDefaultsWrapper
//
//  Created by Michel Donais on 2019-12-01.
//  Copyright © 2019-2020 Misoservices Inc. All rights reserved.
//  [BSL-1.0] This package is Licensed under the Boost Software License - Version 1.0
//

import Foundation

/// A property wrapper that reads a value from `UserDefaults` once, at initialization, keeps it in memory, and writes
/// it back each time the property is set.
///
/// ```swift
/// struct ReaderSettings {
///     @Defaults(key: "reader.fontSize") var fontSize = 16
///     @Defaults(key: "reader.theme") var theme = "light"
/// }
///
/// var settings = ReaderSettings()
/// settings.fontSize = 20
///
/// let reopened = ReaderSettings()
/// print(reopened.fontSize)  // 20, read back from UserDefaults.standard
/// print(reopened.theme)     // light, the default value
/// ```
///
/// Use a `key:` initializer for a property list type, and a `jsonKey:` initializer for an optional or any other
/// `Codable` type. <doc:SavingPreferences> compares them.
///
/// The value is not observed: a change made directly in `UserDefaults`, by another wrapper on the same key, or inside a
/// stored reference type, is neither read back nor saved. Setting the property does not refresh a SwiftUI view either;
/// use the `Published` initializers of this package for that. Writes are skipped while the store is in
/// ``MisoDefaultsWrapper/lockedUserDefaults``.
///
/// The wrapper has no lock and is not `Sendable`: use one instance from one actor or thread at a time.
///
/// ## Topics
///
/// ### Storing a property list value
/// - ``init(wrappedValue:key:)``
/// - ``init(wrappedValue:key:userDefaults:)``
///
/// ### Storing a Codable value as JSON
/// - ``init(wrappedValue:jsonKey:)``
/// - ``init(wrappedValue:jsonKey:userDefaults:)``
///
/// ### Reading and changing the value
/// - ``wrappedValue``
@propertyWrapper
public struct Defaults<Value> {
    private let sink: (_ val: Value)->Void
    
    /// The value held in memory. Setting it saves the new value to the store given at initialization.
    ///
    /// The save happens at once, on the calling thread. Changing the value in place, for example appending to an array,
    /// saves the whole value again. When the save is skipped (locked store, no store, or a value that JSON cannot
    /// encode) the new value is still kept in memory.
    public var wrappedValue: Value {
        willSet {
            self.sink(newValue)
        }
    }
}

public extension Defaults {
    /// Wraps a property list value stored in `UserDefaults.standard`.
    ///
    /// ```swift
    /// struct PlayerSettings {
    ///     @Defaults(key: "player.volume") var volume = 0.8
    /// }
    ///
    /// var settings = PlayerSettings()
    /// print(settings.volume)  // 0.8, and nothing is stored yet
    /// settings.volume = 0.5
    /// print(UserDefaults.standard.double(forKey: "player.volume"))  // 0.5
    /// ```
    ///
    /// - Important: `Value` must be a property list type: `String`, `Bool`, a number, `Date`, `Data`, or an array or
    ///   dictionary of these. With any other type, such as `URL` or a structure, setting the property raises an
    ///   Objective-C exception that ends the program. Do not use an optional either: an absent key gives `nil` instead
    ///   of `defaultValue`, and setting `nil` raises the same exception. Use `jsonKey:` for these types.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or holds another type. It is not written until the property is
    ///     set.
    ///   - key: the `UserDefaults` key.
    init(wrappedValue defaultValue: Value,
         key: String) {
        self.init(wrappedValue: defaultValue,
                  key: key,
                  userDefaults: .standard)
    }

    /// Wraps a property list value stored in the given `UserDefaults`.
    ///
    /// Assign the wrapper in an initializer to choose the store at run time:
    ///
    /// ```swift
    /// struct NoteSettings {
    ///     @Defaults var sortOrder: String
    ///
    ///     init(store: UserDefaults?) {
    ///         _sortOrder = Defaults(wrappedValue: "date", key: "sortOrder", userDefaults: store)
    ///     }
    /// }
    ///
    /// var settings = NoteSettings(store: UserDefaults(suiteName: "com.example.notes"))
    /// settings.sortOrder = "title"  // saved in the suite
    ///
    /// var preview = NoteSettings(store: nil)
    /// preview.sortOrder = "size"    // kept in memory only
    /// ```
    ///
    /// - Important: `Value` must be a property list type: `String`, `Bool`, a number, `Date`, `Data`, or an array or
    ///   dictionary of these. With any other type, such as `URL` or a structure, setting the property raises an
    ///   Objective-C exception that ends the program. Do not use an optional either: an absent key gives `nil` instead
    ///   of `defaultValue`, and setting `nil` raises the same exception. Use `jsonKey:` for these types.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or holds another type. It is not written until the property is
    ///     set.
    ///   - key: the `UserDefaults` key.
    ///   - userDefaults: the store; `nil` keeps the value in memory only.
    init(wrappedValue defaultValue: Value,
         key: String,
         userDefaults: UserDefaults?) {
        guard let userDefaults = userDefaults else {
            self.sink = { _ in }
            self.wrappedValue = defaultValue
            return
        }
        self.wrappedValue = userDefaults.object(forKey: key) as? Value ?? defaultValue
        
        self.sink = { (newValue: Value) in
            if !MisoDefaultsWrapper.lockedUserDefaults.contains(userDefaults) {
                userDefaults.set(newValue, forKey: key)
            }
        }
    }
}

public extension Defaults where Value: Codable {
    /// Wraps a `Codable` value stored as JSON data in `UserDefaults.standard`.
    ///
    /// ```swift
    /// struct WindowSize: Codable {
    ///     var width: Double
    ///     var height: Double
    /// }
    ///
    /// struct EditorSettings {
    ///     @Defaults(jsonKey: "editor.windowSize") var windowSize: WindowSize? = nil
    /// }
    ///
    /// var settings = EditorSettings()
    /// settings.windowSize = WindowSize(width: 1024, height: 768)
    ///
    /// let reopened = EditorSettings()
    /// print(reopened.windowSize?.width ?? 0)  // 1024.0
    /// ```
    ///
    /// The value is encoded with a default `JSONEncoder`. A value that it cannot encode, such as an infinite `Double`,
    /// is kept in memory and leaves the stored data as it was.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or does not decode. It is not written until the property is set.
    ///   - key: the `UserDefaults` key.
    init(wrappedValue defaultValue: Value,
         jsonKey key: String) {
        self.init(wrappedValue: defaultValue,
                  jsonKey: key,
                  userDefaults: .standard)
    }

    /// Wraps a `Codable` value stored as JSON data in the given `UserDefaults`.
    ///
    /// ```swift
    /// struct ServerSettings {
    ///     @Defaults var address: URL?
    ///
    ///     init(store: UserDefaults?) {
    ///         _address = Defaults(wrappedValue: nil, jsonKey: "server.address", userDefaults: store)
    ///     }
    /// }
    ///
    /// let store = UserDefaults(suiteName: "com.example.client")
    /// var settings = ServerSettings(store: store)
    /// settings.address = URL(string: "https://example.com")
    ///
    /// let reopened = ServerSettings(store: store)
    /// print(reopened.address?.host ?? "none")  // example.com
    /// ```
    ///
    /// The value is encoded with a default `JSONEncoder`. A value that it cannot encode, such as an infinite `Double`,
    /// is kept in memory and leaves the stored data as it was.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or does not decode. It is not written until the property is set.
    ///   - key: the `UserDefaults` key.
    ///   - userDefaults: the store; `nil` keeps the value in memory only.
    init(wrappedValue defaultValue: Value,
         jsonKey key: String,
         userDefaults: UserDefaults?) {
        guard let userDefaults = userDefaults else {
            self.sink = { _ in }
            self.wrappedValue = defaultValue
            return
        }
        let json = userDefaults.object(forKey: key) as? Data
        let decoder: JSONDecoder? = json != nil ? JSONDecoder() : nil
        let decodedJson = try? decoder?.decode(Value.self, from: json!)
        
        self.wrappedValue = decodedJson ?? defaultValue
        
        self.sink = { (newValue: Value) in
            if !MisoDefaultsWrapper.lockedUserDefaults.contains(userDefaults),
                let json = try? JSONEncoder().encode(newValue) {
                userDefaults.set(json, forKey: key)
            }
        }
    }
}
