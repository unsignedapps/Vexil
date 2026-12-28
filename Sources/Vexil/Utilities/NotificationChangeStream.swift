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

extension AsyncStream<FlagChange> {

    /// Creates a stream that emits ``FlagChange/all`` whenever any of the provided notifications are posted.
    ///
    /// Notifications carry no information about which flags changed, so bursts of them are collapsed
    /// into a single element if the consumer has not caught up.
    ///
    /// - Parameters:
    ///   - notifications:      The names of the notifications to observe, and the object that must have posted
    ///                         them. If the object is `nil` then notifications from any object are included.
    ///
    static func changes(on notifications: [(name: Notification.Name, object: AnyObject?)]) -> AsyncStream<FlagChange> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let observers = notifications.map { notification in
                NotificationCenter.default.addObserver(forName: notification.name, object: notification.object, queue: nil) { _ in
                    continuation.yield(.all)
                }
            }

            let lock = Lock(uncheckedState: observers)
            continuation.onTermination = { _ in
                lock.withLockUnchecked { observers in
                    observers.forEach(NotificationCenter.default.removeObserver)
                    observers = []
                }
            }
        }
    }

}

#endif
