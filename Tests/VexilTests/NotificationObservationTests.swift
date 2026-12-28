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

@Suite("Observing sources that use notifications", .serialized)
struct NotificationObservationTests {

    // MARK: - UserDefaults

#if !os(watchOS)

    @Test
    func `UserDefaults reports changes when the app becomes active`() async throws {
        let defaults = try #require(UserDefaults(suiteName: "vexil-tests-active"))
        let pole = FlagPole(hoist: TestFlags.self, sources: [ FlagValueSourceCoordinator(uncheckedSource: defaults) ])
        let recorder = try await startRecording(pole)

#if os(macOS)
        let name = Notification.Name("NSApplicationDidBecomeActiveNotification")
#else
        let name = Notification.Name("UIApplicationDidBecomeActiveNotification")
#endif
        NotificationCenter.default.post(name: name, object: nil)
        try await recorder.waitUntil { $0 == [ .all, .all ] }
    }

#endif

    @Test
    func `UserDefaults only reports changes to its own instance`() async throws {
        let first = try #require(UserDefaults(suiteName: "vexil-tests-own-suite"))
        let second = try #require(UserDefaults(suiteName: "vexil-tests-other-suite"))
        let pole = FlagPole(hoist: TestFlags.self, sources: [ FlagValueSourceCoordinator(uncheckedSource: first) ])
        let recorder = try await startRecording(pole)

        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: second)
        try await Task.sleep(for: .milliseconds(100))
        #expect(recorder.values == [ .all ])

        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: first)
        try await recorder.waitUntil { $0 == [ .all, .all ] }
    }

    // MARK: - NSUbiquitousKeyValueStore

#if !os(watchOS)

    @Test
    func `NSUbiquitousKeyValueStore reports changes from other devices`() async throws {
        let store = NSUbiquitousKeyValueStore.default
        let pole = FlagPole(hoist: TestFlags.self, sources: [ FlagValueSourceCoordinator(uncheckedSource: store) ])
        let recorder = try await startRecording(pole)

        NotificationCenter.default.post(name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: store)
        try await recorder.waitUntil { $0 == [ .all, .all ] }
    }

    @Test
    func `NSUbiquitousKeyValueStore reports values saved on this device`() async throws {
        let source = FlagValueSourceCoordinator(uncheckedSource: NSUbiquitousKeyValueStore.default)
        defer { try? source.setFlagValue(Bool?.none, key: "vexil-tests-flag") }
        let pole = FlagPole(hoist: TestFlags.self, sources: [ source ])
        let recorder = try await startRecording(pole)

        try source.setFlagValue(true, key: "vexil-tests-flag")
        try await recorder.waitUntil { $0 == [ .all, .all ] }
    }

#endif

    // MARK: - Helpers

    /// Starts recording changes, returning once the initial `.all` was received and the sources are being observed.
    private func startRecording(_ pole: FlagPole<TestFlags>) async throws -> Recorder<FlagChange> {
        let recorder = Recorder(pole.changes)
        try await recorder.waitUntil { $0 == [ .all ] }
        try await Task.sleep(for: .milliseconds(200))
        return recorder
    }

}

// MARK: - Fixtures

@FlagContainer
private struct TestFlags {}

#endif
