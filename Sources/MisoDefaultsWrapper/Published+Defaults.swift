//
//  Published+Defaults.swift
//  MisoDefaultsWrapper
//
//  Created by Michel Donais on 2019-12-01.
//  Copyright © 2019-2020 Misoservices Inc. All rights reserved.
//  [BSL-1.0] This package is Licensed under the Boost Software License - Version 1.0
//

import Foundation
import Combine

@available(OSX 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
public extension Published {
    /// Publishes a property list value saved in `UserDefaults.standard`.
    ///
    /// ```swift
    /// final class LibraryModel: ObservableObject {
    ///     @Published(key: "library.showsHidden") var showsHidden = false
    /// }
    ///
    /// let model = LibraryModel()
    /// model.showsHidden = true
    /// print(UserDefaults.standard.bool(forKey: "library.showsHidden"))  // true
    /// ```
    ///
    /// When the key is absent, the default value is saved at once. Then every new value is saved, on the thread that
    /// sets the property. Nothing is saved while the store is in ``MisoDefaultsWrapper/lockedUserDefaults``.
    ///
    /// A stored value of another type stays in the store until you set the property.
    ///
    /// `Value` must be a property list type (`String`, `Bool`, a number, `Date`, `Data`, or an array or dictionary of
    /// these), a `URL`, or an optional of one of them. For an optional, setting `nil` removes the key, and an absent
    /// key gives `nil`, not `defaultValue`. A value of any other type is published but not saved, with an error in the
    /// log: use `jsonKey:` for it.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or holds another type.
    ///   - key: the `UserDefaults` key.
    init(wrappedValue defaultValue: Value,
         key: String) {
        self.init(wrappedValue: defaultValue,
                  key: key,
                  userDefaults: .standard)
    }

    /// Publishes a property list value saved in the given `UserDefaults`.
    ///
    /// ```swift
    /// final class TimerModel: ObservableObject {
    ///     @Published var minutes: Int
    ///
    ///     init(store: UserDefaults?) {
    ///         _minutes = Published(wrappedValue: 25, key: "timer.minutes", userDefaults: store)
    ///     }
    /// }
    ///
    /// let store = UserDefaults(suiteName: "com.example.timer")
    /// let model = TimerModel(store: store)
    /// model.minutes = 50  // published, and saved in the suite
    ///
    /// let preview = TimerModel(store: nil)
    /// preview.minutes = 5  // published only
    /// ```
    ///
    /// When the key is absent, the default value is saved at once. Then every new value is saved, on the thread that
    /// sets the property. Nothing is saved while the store is in ``MisoDefaultsWrapper/lockedUserDefaults``.
    ///
    /// A stored value of another type stays in the store until you set the property.
    ///
    /// `Value` must be a property list type (`String`, `Bool`, a number, `Date`, `Data`, or an array or dictionary of
    /// these), a `URL`, or an optional of one of them. For an optional, setting `nil` removes the key, and an absent
    /// key gives `nil`, not `defaultValue`. A value of any other type is published but not saved, with an error in the
    /// log: use `jsonKey:` for it.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or holds another type.
    ///   - key: the `UserDefaults` key.
    ///   - userDefaults: the store; `nil` publishes the default value and saves nothing.
    init(wrappedValue defaultValue: Value,
         key: String,
         userDefaults: UserDefaults?) {
        guard let userDefaults = userDefaults else {
            self.init(initialValue: defaultValue)
            return
        }
        if MisoDefaultsWrapper.Cancellables.userDefaults[userDefaults] == nil {
            MisoDefaultsWrapper.Cancellables.userDefaults[userDefaults] = MisoDefaultsWrapper.Cancellables()
        }
        
        let stored = userDefaults.object(forKey: key)
        let value = userDefaults.propertyListValue(stored, forKey: key) ?? defaultValue
        
        self.init(initialValue: value)
        
        // The publisher delivers the initial value first. Saving it would replace a stored value that cannot be read.
        let isStored = stored != nil
        MisoDefaultsWrapper.Cancellables.userDefaults[userDefaults]?.dict[key] = projectedValue
            .dropFirst(isStored ? 1 : 0)
            .sink { val in
                if !MisoDefaultsWrapper.lockedUserDefaults.contains(userDefaults) {
                    userDefaults.setPropertyListValue(val, forKey: key)
                }
            }
    }
}

@available(OSX 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
public extension Published where Value: Codable {
    /// Publishes a `Codable` value saved as JSON data in `UserDefaults.standard`.
    ///
    /// ```swift
    /// enum Tab: String, Codable {
    ///     case home, search, profile
    /// }
    ///
    /// final class NavigationModel: ObservableObject {
    ///     @Published(jsonKey: "navigation.tab") var tab = Tab.home
    /// }
    ///
    /// let model = NavigationModel()
    /// model.tab = .search
    ///
    /// let reopened = NavigationModel()
    /// print(reopened.tab)  // search
    /// ```
    ///
    /// When the key is absent, the default value is saved at once. Then every new value is saved, on the thread that
    /// sets the property. Nothing is saved while the store is in ``MisoDefaultsWrapper/lockedUserDefaults``.
    ///
    /// Stored data that does not decode, for example after a change to the `Codable` type, stays in the store until you
    /// set the property.
    ///
    /// The value is encoded with a default `JSONEncoder`. A value that it cannot encode, such as an infinite `Double`,
    /// is published and leaves the stored data as it was.
    ///
    /// When `Value` is a class, only the assignment of a new object is published and saved, not a change inside the
    /// object.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or does not decode.
    ///   - key: the `UserDefaults` key.
    init(wrappedValue defaultValue: Value,
         jsonKey key: String) {
        self.init(wrappedValue: defaultValue,
                  jsonKey: key,
                  userDefaults: .standard)
    }

    /// Publishes a `Codable` value saved as JSON data in the given `UserDefaults`.
    ///
    /// ```swift
    /// struct Filter: Codable {
    ///     var text = ""
    ///     var favoritesOnly = false
    /// }
    ///
    /// final class SearchModel: ObservableObject {
    ///     @Published var filter: Filter
    ///
    ///     init(store: UserDefaults?) {
    ///         _filter = Published(wrappedValue: Filter(), jsonKey: "search.filter", userDefaults: store)
    ///     }
    /// }
    ///
    /// let store = UserDefaults(suiteName: "com.example.search")
    /// let model = SearchModel(store: store)
    /// model.filter.favoritesOnly = true  // saves the whole filter
    ///
    /// let reopened = SearchModel(store: store)
    /// print(reopened.filter.favoritesOnly)  // true
    /// ```
    ///
    /// When the key is absent, the default value is saved at once. Then every new value is saved, on the thread that
    /// sets the property. Nothing is saved while the store is in ``MisoDefaultsWrapper/lockedUserDefaults``.
    ///
    /// Stored data that does not decode, for example after a change to the `Codable` type, stays in the store until you
    /// set the property.
    ///
    /// The value is encoded with a default `JSONEncoder`. A value that it cannot encode, such as an infinite `Double`,
    /// is published and leaves the stored data as it was.
    ///
    /// When `Value` is a class, only the assignment of a new object is published and saved, not a change inside the
    /// object.
    ///
    /// - Parameters:
    ///   - defaultValue: used when the key is absent or does not decode.
    ///   - key: the `UserDefaults` key.
    ///   - userDefaults: the store; `nil` publishes the default value and saves nothing.
    init(wrappedValue defaultValue: Value,
         jsonKey key: String,
         userDefaults: UserDefaults?) {
        guard let userDefaults = userDefaults else {
            self.init(initialValue: defaultValue)
            return
        }
        if MisoDefaultsWrapper.Cancellables.userDefaults[userDefaults] == nil {
            MisoDefaultsWrapper.Cancellables.userDefaults[userDefaults] = MisoDefaultsWrapper.Cancellables()
        }
        
        let stored = userDefaults.object(forKey: key)
        let json = stored as? Data
        let decoder: JSONDecoder? = json != nil ? JSONDecoder() : nil
        let decodedJson = try? decoder?.decode(Value.self, from: json!)
        let value = decodedJson ?? defaultValue
        
        self.init(initialValue: value)
        
        // The publisher delivers the initial value first. Saving it would replace stored data that does not decode.
        let isStored = stored != nil
        MisoDefaultsWrapper.Cancellables.userDefaults[userDefaults]?.dict[key] = projectedValue
            .dropFirst(isStored ? 1 : 0)
            .sink { val in
                if !MisoDefaultsWrapper.lockedUserDefaults.contains(userDefaults),
                    let json = try? JSONEncoder().encode(val) {
                    userDefaults.set(json, forKey: key)
                }
            }
    }
}

