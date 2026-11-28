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

public struct MisoDefaultsWrapper {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var _lockedUserDefaults = Set<UserDefaults>()

    /// User defaults whose writes are suspended. Access is serialized by a lock.
    public static var lockedUserDefaults: Set<UserDefaults> {
        get { lock.lock(); defer { lock.unlock() }; return _lockedUserDefaults }
        set { lock.lock(); defer { lock.unlock() }; _lockedUserDefaults = newValue }
    }
    
    @available(OSX 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
    public class Cancellables {
        public var dict = [String:AnyCancellable]()

        private static let lock = NSLock()
        nonisolated(unsafe) private static var _userDefaults = [UserDefaults:Cancellables]()

        /// Cancellables per user defaults. Access is serialized by a lock.
        public static var userDefaults: [UserDefaults:Cancellables] {
            get { lock.lock(); defer { lock.unlock() }; return _userDefaults }
            set { lock.lock(); defer { lock.unlock() }; _userDefaults = newValue }
        }
    }
}
