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
import Combine
#endif

import Foundation

/// A simple dictionary-backed FlagValueSource that can be useful for testing
/// and other purposes.
///
public final class FlagValueDictionary: Identifiable, ExpressibleByDictionaryLiteral, Codable, Sendable {

    // MARK: - Properties

    /// A Unique Identifier for this FlagValueDictionary
    public let id: String

    /// The name of our `FlagValueSource`
    public var flagValueSourceName: String {
        "\(String(describing: Self.self)): \(id)"
    }

    /// Our internal dictionary type
    public typealias DictionaryType = [String: BoxedFlagValue]

    let storage: Lock<DictionaryType>

    let changes = KeyChanges()


    // MARK: - Initialisation

    /// Private (but for @testable) memeberwise initialiser
    init(id: String, storage: DictionaryType) {
        self.id = id
        self.storage = .init(initialState: storage)
    }

    /// Initialises an empty `FlagValueDictionary`
    public init() {
        self.id = UUID().uuidString
        self.storage = .init(initialState: [:])
    }

    /// Initialises a `FlagValueDictionary` with the specified dictionary
    public init(_ sequence: some Sequence<(key: String, value: BoxedFlagValue)>) {
        self.id = UUID().uuidString
        self.storage = .init(initialState: sequence.reduce(into: [:]) { dict, pair in
            dict.updateValue(pair.value, forKey: pair.key)
        })
    }

    /// Initialises a `FlagValueDictionary` using a dictionary literal
    public init(dictionaryLiteral elements: (String, BoxedFlagValue)...) {
        self.id = UUID().uuidString
        self.storage = .init(initialState: elements.reduce(into: [:]) { dict, pair in
            dict.updateValue(pair.1, forKey: pair.0)
        })
    }

    // MARK: - Dictionary Access

    /// Returns a copy of the current values in this source
    public var allValues: DictionaryType {
        storage.withLock { $0 }
    }

    // MARK: - Codable Support

    enum CodingKeys: String, CodingKey {
        case id
        case storage
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.storage = try .init(initialState: container.decode(DictionaryType.self, forKey: .storage))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(storage.withLock { $0 }, forKey: .storage)
    }

}

// MARK: - Change Streams

extension FlagValueDictionary {

    /// Sends the keys that have changed to every subscriber.
    ///
    /// Each subscriber gets its own `AsyncStream`, as they can't be shared or iterated again after being cancelled.
    ///
    final class KeyChanges: Sendable {

        private struct State {
            var continuations = [UUID: AsyncStream<String>.Continuation]()

            /// Keys that changed while there were no subscribers, which are sent to the next one.
            var pending = Set<String>()
        }

        private let state = Lock<State>(initialState: State())

        func send(_ key: String) {
            let continuations = state.withLock { state in
                if state.continuations.isEmpty {
                    state.pending.insert(key)
                }
                return Array(state.continuations.values)
            }
            for continuation in continuations {
                continuation.yield(key)
            }
        }

        func makeStream() -> AsyncStream<String> {
            let id = UUID()
            let (stream, continuation) = AsyncStream<String>.makeStream()
            continuation.onTermination = { [weak self] _ in
                self?.state.withLock { _ = $0.continuations.removeValue(forKey: id) }
            }

            let pending = state.withLock { state in
                defer {
                    state.pending = []
                }
                state.continuations[id] = continuation
                return state.pending
            }
            for key in pending {
                continuation.yield(key)
            }
            return stream
        }

    }

}
