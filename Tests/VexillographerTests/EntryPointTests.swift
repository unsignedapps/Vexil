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

import Foundation
import Testing
import Vexil
@testable import Vexillographer

@MainActor
struct EntryPointTests {

    @Test
    func `Resolves to the pole's own coordinator for the same instance`() throws {
        let defaults = try #require(UserDefaults(suiteName: "vexillographer-tests-match"))
        defer { defaults.removePersistentDomain(forName: "vexillographer-tests-match") }
        let coordinator = FlagValueSourceCoordinator(uncheckedSource: defaults)
        let pole = FlagPole(hoist: TestFlags.self, sources: [coordinator])

        let resolved = pole.editableSource(for: defaults)
        #expect(resolved as? FlagValueSourceCoordinator<UserDefaults> === coordinator)
    }

    @Test
    func `Wraps a source the pole does not have`() throws {
        let defaults = try #require(UserDefaults(suiteName: "vexillographer-tests-wrap"))
        defer { defaults.removePersistentDomain(forName: "vexillographer-tests-wrap") }
        let pole = FlagPole(hoist: TestFlags.self, sources: [])

        let resolved = pole.editableSource(for: defaults)
        #expect(resolved is FlagValueSourceCoordinator<UserDefaults>)
        #expect(resolved.flagValueSourceID == defaults.flagValueSourceID)
    }

    @Test
    func `Edits the suite that was passed when the pole has several suites`() throws {
        let first = try #require(UserDefaults(suiteName: "vexillographer-tests-first"))
        let second = try #require(UserDefaults(suiteName: "vexillographer-tests-second"))
        defer {
            first.removePersistentDomain(forName: "vexillographer-tests-first")
            second.removePersistentDomain(forName: "vexillographer-tests-second")
        }
        let pole = FlagPole(
            hoist: TestFlags.self,
            sources: [
                FlagValueSourceCoordinator(uncheckedSource: first),
                FlagValueSourceCoordinator(uncheckedSource: second),
            ],
        )

        try pole.editableSource(for: second).setFlagValue(true, key: "edited")

        #expect(second.object(forKey: "edited") != nil)
        #expect(first.object(forKey: "edited") == nil)
    }

    @Test
    func `Edits a suite the pole does not have rather than a different suite it does`() throws {
        let inPole = try #require(UserDefaults(suiteName: "vexillographer-tests-in-pole"))
        let scratch = try #require(UserDefaults(suiteName: "vexillographer-tests-scratch"))
        defer {
            inPole.removePersistentDomain(forName: "vexillographer-tests-in-pole")
            scratch.removePersistentDomain(forName: "vexillographer-tests-scratch")
        }
        let pole = FlagPole(hoist: TestFlags.self, sources: [FlagValueSourceCoordinator(uncheckedSource: inPole)])

        try pole.editableSource(for: scratch).setFlagValue(true, key: "edited")

        #expect(scratch.object(forKey: "edited") != nil)
        #expect(inPole.object(forKey: "edited") == nil)
    }

}

// MARK: - Call shapes that must keep compiling

// These are never called. They exist so the build fails if a supported way of
// creating a Vexillographer stops compiling or becomes ambiguous.

@MainActor
private func currentCallShapes(pole: FlagPole<TestFlags>, dictionary: FlagValueDictionary) -> [Vexillographer] {
    [
        Vexillographer(),
        Vexillographer(flagPole: pole),
        Vexillographer(flagPole: pole, editableSource: nil),
        Vexillographer(flagPole: pole, editableSource: dictionary),
        Vexillographer(flagPole: pole, editableSource: UserDefaults.standard),
        Vexillographer(flagPole: pole, editableSource: UserDefaults(suiteName: "group.example")),
    ]
}

/// Marked deprecated so that using the deprecated Vexil 2 labels does not warn here.
@available(*, deprecated)
@MainActor
private func vexil2CallShapes(pole: FlagPole<TestFlags>, dictionary: FlagValueDictionary) -> [Vexillographer] {
    [
        Vexillographer(flagPole: pole, source: nil),
        Vexillographer(flagPole: pole, source: dictionary),
        Vexillographer(flagPole: pole, source: UserDefaults.standard),
        Vexillographer(flagPole: pole, source: UserDefaults(suiteName: "group.example")),
    ]
}
