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

@testable import Vexil

/// Collects everything a sequence emits so that tests can wait for it.
final class Recorder<Element: Sendable>: Sendable {

    private struct TimedOut: Error, CustomStringConvertible {
        var description: String
    }

    private let storage: Lock<[Element]>
    private let task: Task<Void, Never>

    init<S: AsyncSequence & Sendable>(_ sequence: S) where S.Element == Element, S.AsyncIterator: SendableMetatype {
        let storage = Lock<[Element]>(uncheckedState: [])
        self.storage = storage
        self.task = Task {
            do {
                for try await element in sequence {
                    storage.withLock { $0.append(element) }
                }
            } catch {
                // Nothing to record
            }
        }
    }

    deinit {
        task.cancel()
    }

    var values: [Element] {
        storage.withLock { $0 }
    }

    /// Polls until the recorded values match, failing if they do not within five seconds.
    func waitUntil(_ condition: ([Element]) -> Bool) async throws {
        for _ in 0 ..< 500 {
            if condition(values) {
                return
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        throw TimedOut(description: "Timed out waiting, recorded: \(values)")
    }

}
