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
import Testing
@testable import Vexil

@Suite("Flag observation", .serialized)
struct FlagObservationTests {

    // MARK: - Single flags

    @Test
    func `A flag only emits when its value changes`() async throws {
        let source = FlagValueDictionary()
        let pole = FlagPole(hoist: TestFlags.self, sources: [ source ])
        let recorder = Recorder(pole.$flag)
        try await recorder.waitUntil { $0 == [ false ] }

        // Neither of these change the value of `flag`
        pole.manager.withLock { $0.stream?.send(.all) }
        try await Task.sleep(for: .milliseconds(100))
        try source.setFlagValue(false, key: "flag")
        try await Task.sleep(for: .milliseconds(100))
        #expect(recorder.values == [ false ])

        try source.setFlagValue(true, key: "flag")
        try await recorder.waitUntil { $0 == [ false, true ] }
    }

    // MARK: - FlagValueDictionary

    @Test
    func `A dictionary is observed again after being removed and added back`() async throws {
        let source = FlagValueDictionary()
        let pole = FlagPole(hoist: TestFlags.self, sources: [ source ])
        let recorder = Recorder(pole.$flag)
        try await recorder.waitUntil { $0 == [ false ] }

        try await Task.sleep(for: .milliseconds(100))
        pole.updateSources { $0 = [] }
        try await Task.sleep(for: .milliseconds(100))
        pole.updateSources { $0 = [ source ] }
        try await Task.sleep(for: .milliseconds(100))

        try source.setFlagValue(true, key: "flag")
        try await recorder.waitUntil { $0 == [ false, true ] }
    }

    @Test
    func `A dictionary can be observed by more than one flag pole`() async throws {
        let source = FlagValueDictionary()
        let first = Recorder(FlagPole(hoist: TestFlags.self, sources: [ source ]).$flag)
        let second = Recorder(FlagPole(hoist: TestFlags.self, sources: [ source ]).$flag)
        try await first.waitUntil { $0 == [ false ] }
        try await second.waitUntil { $0 == [ false ] }

        try await Task.sleep(for: .milliseconds(100))
        try source.setFlagValue(true, key: "flag")
        try await first.waitUntil { $0 == [ false, true ] }
        try await second.waitUntil { $0 == [ false, true ] }
    }

    // MARK: - UserDefaults

#if !os(watchOS)

    @Test
    func `UserDefaults reports changes when the app becomes active`() async throws {
        let defaults = try #require(UserDefaults(suiteName: "vexil-tests-active"))
        let recorder = Recorder(defaults.flagValueChanges(keyPathMapper: { _ in .init("") }))
        try await Task.sleep(for: .milliseconds(100))

#if os(macOS)
        let name = Notification.Name("NSApplicationDidBecomeActiveNotification")
#else
        let name = Notification.Name("UIApplicationDidBecomeActiveNotification")
#endif
        NotificationCenter.default.post(name: name, object: nil)
        try await recorder.waitUntil { $0.contains(.all) }
    }

#endif

    @Test
    func `UserDefaults only reports changes to its own suite`() async throws {
        let first = try #require(UserDefaults(suiteName: "vexil-tests-own-suite"))
        let second = try #require(UserDefaults(suiteName: "vexil-tests-other-suite"))
        defer {
            first.removePersistentDomain(forName: "vexil-tests-own-suite")
            second.removePersistentDomain(forName: "vexil-tests-other-suite")
        }
        let recorder = Recorder(first.flagValueChanges(keyPathMapper: { _ in .init("") }))
        try await Task.sleep(for: .milliseconds(100))

        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: second)
        try await Task.sleep(for: .milliseconds(100))
        #expect(recorder.values.isEmpty)

        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: first)
        try await recorder.waitUntil { $0 == [ .all ] }
    }

    @Test
    func `Replacing one UserDefaults suite with another observes the new suite`() async throws {
        let first = try #require(UserDefaults(suiteName: "vexil-tests-swap-first"))
        let second = try #require(UserDefaults(suiteName: "vexil-tests-swap-second"))
        defer {
            first.removePersistentDomain(forName: "vexil-tests-swap-first")
            second.removePersistentDomain(forName: "vexil-tests-swap-second")
        }
        second.set(true, forKey: "flag")

        let pole = FlagPole(hoist: TestFlags.self, sources: [ FlagValueSourceCoordinator(uncheckedSource: first) ])
        let recorder = Recorder(pole.$flag)
        try await recorder.waitUntil { $0 == [ false ] }

        pole.updateSources { $0 = [ FlagValueSourceCoordinator(uncheckedSource: second) ] }
        try await recorder.waitUntil { $0 == [ false, true ] }

        // Give the new source's subscription a chance to start
        try await Task.sleep(for: .milliseconds(200))
        second.set(false, forKey: "flag")
        try await recorder.waitUntil { $0 == [ false, true, false ] }
    }

    @Test
    func `UserDefaults suites have distinct source IDs`() throws {
        let first = try #require(UserDefaults(suiteName: "vexil-tests-id-first"))
        let second = try #require(UserDefaults(suiteName: "vexil-tests-id-second"))

        #expect(first.flagValueSourceID != second.flagValueSourceID)
        #expect(first.flagValueSourceID == first.flagValueSourceID)
        #expect(UserDefaults.standard.flagValueSourceID == "UserDefaults.standard")
        #expect(first.flagValueSourceName == "UserDefaults")
    }

    // MARK: - NSUbiquitousKeyValueStore

#if !os(watchOS)

    @Test
    func `NSUbiquitousKeyValueStore reports changes from other devices and from this one`() async throws {
        let store = NSUbiquitousKeyValueStore.default
        let recorder = Recorder(store.flagValueChanges(keyPathMapper: { _ in .init("") }))
        try await Task.sleep(for: .milliseconds(100))

        NotificationCenter.default.post(name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: store)
        try await recorder.waitUntil { $0.count == 1 }

        NotificationCenter.default.post(name: NSUbiquitousKeyValueStore.didChangeInternallyNotification, object: store)
        try await recorder.waitUntil { $0.count == 2 }
    }

#endif

}

// MARK: - Fixtures

@FlagContainer
private struct TestFlags {

    @Flag("A flag for observing")
    var flag = false

}

/// Collects everything a sequence emits so that tests can wait for it.
private final class Recorder<Element: Sendable>: Sendable {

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

#endif
