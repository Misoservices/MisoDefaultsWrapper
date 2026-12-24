//
//  PropertyListValue.swift
//  MisoDefaultsWrapper
//
//  Copyright © 2026 Misoservices Inc. All rights reserved.
//  [BSL-1.0] This package is Licensed under the Boost Software License - Version 1.0
//

import Foundation
import os.log

/// Reading and saving for the `key:` initializers.
extension UserDefaults {
    /// Converts `stored`, the object found at `key`, to the type of a property. `nil` when it holds another type.
    func propertyListValue<Value>(_ stored: Any?, forKey key: String) -> Value? {
        if let value = stored as? Value {
            return value
        }
        guard isURL(Value.self) else { return nil }
        // `set(_: URL?, forKey:)` stores a file URL as a path, and any other URL as an archive. `url(forKey:)` turns
        // any string into a file URL, so other strings are left out.
        if let path = stored as? String, !path.hasPrefix("/"), !path.hasPrefix("~") {
            return nil
        }
        return url(forKey: key) as? Value
    }

    /// Saves a value, or removes the key for `nil`. `set(_:forKey:)` raises an Objective-C exception, which Swift
    /// cannot catch, for an object that is not a property list: such a value is refused, and the stored value stays.
    func setPropertyListValue<Value>(_ value: Value, forKey key: String) {
        guard let content = unwrap(value) else {
            removeObject(forKey: key)
            return
        }
        if isURL(Value.self), let url = content as? URL {
            set(url, forKey: key)
            return
        }
        // Bridged once, for the check and for the save.
        let object = content as AnyObject
        guard PropertyListSerialization.propertyList(object, isValidFor: .binary) else {
            os_log("Key \"%{private}@\" is not saved: %{public}@ is not a property list. Use jsonKey: instead of key:.",
                   log: OSLog(subsystem: "MisoDefaultsWrapper", category: "Defaults"), type: .error,
                   key, String(describing: type(of: content)))
            return
        }
        set(object, forKey: key)
    }
}

/// Gives access to the content of an optional when the type is only known at run time.
private protocol OptionalValue {
    static var contentType: Any.Type { get }
    var content: Any? { get }
}

extension Optional: OptionalValue {
    fileprivate static var contentType: Any.Type { Wrapped.self }
    fileprivate var content: Any? { self.map { $0 as Any } }
}

/// The value without its levels of optionals; `nil` when one of them is `nil`.
private func unwrap(_ value: Any) -> Any? {
    guard let optional = value as? OptionalValue else { return value }
    return optional.content.flatMap(unwrap)
}

/// Whether a type is `URL`, or an optional of it at any level.
private func isURL(_ type: Any.Type) -> Bool {
    if type == URL.self { return true }
    return (type as? OptionalValue.Type).map { isURL($0.contentType) } ?? false
}
