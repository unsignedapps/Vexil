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

#if !os(Linux)

import Foundation

/// Provides support for using `UserDefaults` as a `FlagValueSource`
extension UserDefaults: NonSendableFlagValueSource {

    /// A unique identifier for the flag value source.
    ///
    /// There is no way to ask a `UserDefaults` for its suite name, so every instance other than
    /// `.standard` is identified by its object identity.
    public var flagValueSourceID: String {
        self == UserDefaults.standard ? flagValueSourceName : "\(flagValueSourceName).\(ObjectIdentifier(self))"
    }

    /// The name of the Flag Value Source
    public var flagValueSourceName: String {
        "UserDefaults\(self == UserDefaults.standard ? ".standard" : "")"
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

        if value.boxedFlagValue.object == NSNull() {
            set(Data(), forKey: key)
        } else {
            set(value.boxedFlagValue.object, forKey: key)
        }

    }

    /// Emits when this instance is changed from within the app, and whenever the app becomes active, as the values
    /// could have been changed by another app sharing the same suite while we were in the background.
    public func flagValueChanges(keyPathMapper: @Sendable @escaping (String) -> FlagKeyPath) -> AsyncStream<FlagChange> {
        // We use raw notification names below because the class properties are painfully @MainActor
        var notifications: [(name: Notification.Name, object: AnyObject?)] = [
            (UserDefaults.didChangeNotification, self),
        ]

#if os(macOS)
        notifications.append((.init("NSApplicationDidBecomeActiveNotification"), nil))
#elseif !os(watchOS)
        notifications.append((.init("UIApplicationDidBecomeActiveNotification"), nil))
#endif

        return .changes(on: notifications)
    }

}

#endif // !os(Linux)
