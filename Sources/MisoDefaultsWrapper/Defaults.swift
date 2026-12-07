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
/// The value is not observed: a change made directly in `UserDefaults`, or inside a stored reference type, is neither
/// read back nor saved. Writes are skipped while the store is in ``MisoDefaultsWrapper/lockedUserDefaults``.
@propertyWrapper
public struct Defaults<Value> {
    private let sink: (_ val: Value)->Void
    
    /// The value held in memory. Setting it saves the new value to the store given at initialization.
    public var wrappedValue: Value {
        willSet {
            self.sink(newValue)
        }
    }
}

public extension Defaults {
    /// Wraps a property list value stored in `UserDefaults.standard`.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or holds another type. It is not written until the property is set.
    ///   - key: the `UserDefaults` key. `Value` must be a property list type; use `jsonKey:` for optionals and others.
    init(wrappedValue defaultValue: Value,
         key: String) {
        self.init(wrappedValue: defaultValue,
                  key: key,
                  userDefaults: .standard)
    }

    /// Wraps a property list value stored in the given `UserDefaults`.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or holds another type. It is not written until the property is set.
    ///   - key: the `UserDefaults` key. `Value` must be a property list type; use `jsonKey:` for optionals and others.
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
