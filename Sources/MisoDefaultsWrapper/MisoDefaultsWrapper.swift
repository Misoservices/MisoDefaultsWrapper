//
//  MisoDefaultsWrapper.swift
//  MisoDefaultsWrapper
//
//  Created by Michel Donais on 2019-12-01.
//  Copyright © 2019-2020 Misoservices Inc. All rights reserved.
//  [BSL-1.0] This package is Licensed under the Boost Software License - Version 1.0
//

import Foundation
import Combine

/// The namespace of the settings shared by ``Defaults`` and the `Published` initializers of this package.
///
/// You do not create a value of this type; use its static members.
///
/// ## Topics
///
/// ### Suspending writes
/// - ``lockedUserDefaults``
///
/// ### Managing the subscriptions of published values
/// - ``Cancellables``
public struct MisoDefaultsWrapper {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var _lockedUserDefaults = Set<UserDefaults>()

    /// The stores that ``Defaults`` and the `Published` initializers of this package do not write to. Empty at first.
    ///
    /// ```swift
    /// struct SyncSettings {
    ///     @Defaults(key: "sync.interval") var interval = 15
    /// }
    ///
    /// var settings = SyncSettings()
    /// MisoDefaultsWrapper.lockedUserDefaults.insert(.standard)
    /// settings.interval = 30  // changed in memory, not saved
    ///
    /// MisoDefaultsWrapper.lockedUserDefaults.remove(.standard)
    /// settings.interval = 60  // saved
    /// ```
    ///
    /// A value set while its store is locked is not saved when the store is unlocked: set the property again to save
    /// it. Reading is not affected, and neither is code that writes to `UserDefaults` directly.
    ///
    /// A store is recognized by instance, not by suite name. Two calls to `UserDefaults(suiteName:)` give two different
    /// stores, so insert the same instance that you gave to the wrapper.
    ///
    /// You can use this property from any thread. A lock protects each read and each write, but `insert` and `remove`
    /// are a read followed by a write: when two threads change the set at the same time, one change can be lost.
    public static var lockedUserDefaults: Set<UserDefaults> {
        get { lock.lock(); defer { lock.unlock() }; return _lockedUserDefaults }
        set { lock.lock(); defer { lock.unlock() }; _lockedUserDefaults = newValue }
    }
    
    /// Holds the Combine subscriptions that save the `Published` properties of one `UserDefaults`.
    ///
    /// The `Published` initializers create and fill these objects. You need them only to stop saving a key:
    ///
    /// ```swift
    /// final class DraftModel: ObservableObject {
    ///     @Published(key: "draft.text") var text = ""
    /// }
    ///
    /// let model = DraftModel()
    /// model.text = "Hello"  // saved
    ///
    /// MisoDefaultsWrapper.Cancellables.userDefaults[.standard]?.dict["draft.text"] = nil
    /// model.text = "Hello, world"  // published, no longer saved
    /// ```
    ///
    /// ## Topics
    ///
    /// ### Finding the subscriptions of a store
    /// - ``userDefaults``
    /// - ``dict``
    @available(OSX 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
    public class Cancellables {
        /// The saving subscription of each `UserDefaults` key.
        ///
        /// A second `Published` on the same key and store replaces the first, which then stops saving. Removing an
        /// entry stops saving that key. An entry stays here after the object that owns the `Published` property is
        /// gone.
        ///
        /// Not synchronized: create the `Published` properties of one store, and change this dictionary, from one actor
        /// or thread at a time.
        public var dict = [String:AnyCancellable]()

        private static let lock = NSLock()
        nonisolated(unsafe) private static var _userDefaults = [UserDefaults:Cancellables]()

        /// The subscriptions of each store, by `UserDefaults` instance.
        ///
        /// A store appears here when the first `Published` property is created on it, and stays until you remove it.
        /// Removing a store stops saving all its `Published` properties. A lock protects each read and each write of
        /// this property, not a read followed by a write.
        public static var userDefaults: [UserDefaults:Cancellables] {
            get { lock.lock(); defer { lock.unlock() }; return _userDefaults }
            set { lock.lock(); defer { lock.unlock() }; _userDefaults = newValue }
        }
    }
}
