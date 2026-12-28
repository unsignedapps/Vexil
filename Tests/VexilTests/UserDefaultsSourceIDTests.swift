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

@Suite("UserDefaults source IDs")
struct UserDefaultsSourceIDTests {

    @Test
    func `Suites have distinct source IDs`() throws {
        let first = try #require(UserDefaults(suiteName: "vexil-tests-id-first"))
        let second = try #require(UserDefaults(suiteName: "vexil-tests-id-second"))

        #expect(first.flagValueSourceID != second.flagValueSourceID)
    }

    @Test
    func `The ID and names of existing instances do not change`() throws {
        let suite = try #require(UserDefaults(suiteName: "vexil-tests-id-stable"))

        #expect(suite.flagValueSourceID == suite.flagValueSourceID)
        #expect(suite.flagValueSourceName == "UserDefaults")
        #expect(UserDefaults.standard.flagValueSourceID == "UserDefaults.standard")
        #expect(UserDefaults.standard.flagValueSourceName == "UserDefaults.standard")
    }

    @Test
    func `Replacing one suite with another observes the new suite`() async throws {
        let first = try #require(UserDefaults(suiteName: "vexil-tests-swap-first"))
        let second = try #require(UserDefaults(suiteName: "vexil-tests-swap-second"))
        defer {
            first.removePersistentDomain(forName: "vexil-tests-swap-first")
            second.removePersistentDomain(forName: "vexil-tests-swap-second")
        }
        second.set(true, forKey: "flag")

        let pole = FlagPole(hoist: TestFlags.self, sources: [ FlagValueSourceCoordinator(uncheckedSource: first) ])
        let recorder = Recorder(pole.$flag)
        try await recorder.waitUntil { $0.last == false }
        try await Task.sleep(for: .milliseconds(200))

        // Subscribers are told that the sources changed
        pole.updateSources { $0 = [ FlagValueSourceCoordinator(uncheckedSource: second) ] }
        try await recorder.waitUntil { $0.last == true }
        try await Task.sleep(for: .milliseconds(200))

        // And about later changes to the new source
        second.set(false, forKey: "flag")
        try await recorder.waitUntil { $0.last == false }
    }

}

// MARK: - Fixtures

@FlagContainer
private struct TestFlags {

    @Flag("A flag for observing")
    var flag = false

}

#endif
