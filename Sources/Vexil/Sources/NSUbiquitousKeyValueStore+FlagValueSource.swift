//===----------------------------------------------------------------------===//
//
// This source file is part of the Vexil open source project
//
// Copyright (c) 2026 Unsigned Apps and the open source contributors.
// Licensed under the MIT license
//
// See LICENSE for license information
//
// SPDX-License-Identifier: MIT
//
//===----------------------------------------------------------------------===//

#if !os(Linux) && !os(watchOS)

import Foundation

/// Provides support for using `NSUbiquitousKeyValueStore` as a `NonSendableFlagValueSource`
///
extension NSUbiquitousKeyValueStore: NonSendableFlagValueSource {

    /// A unique identifier for the flag value source.
    public var flagValueSourceID: String {
        flagValueSourceName
    }

    /// The name of the Flag Value Source
    public var flagValueSourceName: String {
        "NSUbiquitousKeyValueStore\(self == NSUbiquitousKeyValueStore.default ? ".default" : "")"
    }

    /// Fetch values for the specified key
    public func flagValue<Value: FlagValue>(key: String) -> Value? {

        guard
            let object = object(forKey: key),
            let boxed = BoxedFlagValue(object: object, typeHint: Value.self)
        else {
            return nil
        }

        return Value(boxedFlagValue: boxed)
    }

    /// Sets the value for the specified key
    public func setFlagValue(_ value: (some FlagValue)?, key: String) throws {
        guard let value else {
            removeObject(forKey: key)
            return
        }

        // NSNull can't be stored, so like `UserDefaults` we save an empty Data to represent an explicit nil
        if value.boxedFlagValue.object == NSNull() {
            set(Data(), forKey: key)
        } else {
            set(value.boxedFlagValue.object, forKey: key)
        }

        // all because we can't set a stored property
        NotificationCenter.default.post(name: Self.didChangeInternallyNotification, object: self)

    }

    static let didChangeInternallyNotification = NSNotification.Name(rawValue: "NSUbiquitousKeyValueStore.didChangeInternallyNotification")

    /// Emits when the store is changed by iCloud, and when a flag value is saved to this instance.
    public func flagValueChanges(keyPathMapper: @Sendable @escaping (String) -> FlagKeyPath) -> AsyncStream<FlagChange> {
        .changes(on: [
            (Self.didChangeExternallyNotification, self),
            (Self.didChangeInternallyNotification, self),
        ])
    }

}

#endif
