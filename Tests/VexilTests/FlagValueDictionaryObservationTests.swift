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

import Testing
@testable import Vexil

@Suite("Observing a FlagValueDictionary")
struct FlagValueDictionaryObservationTests {

    @Test
    func `Is observed again after being removed and added back`() async throws {
        let source = FlagValueDictionary()
        let pole = FlagPole(hoist: TestFlags.self, sources: [ source ])
        let recorder = Recorder(pole.$flag)
        try await recorder.waitUntil { $0.last == false }
        try await Task.sleep(for: .milliseconds(200))

        pole.updateSources { $0 = [] }
        try await Task.sleep(for: .milliseconds(200))
        pole.updateSources { $0 = [ source ] }
        try await Task.sleep(for: .milliseconds(200))

        try source.setFlagValue(true, key: "flag")
        try await recorder.waitUntil { $0.last == true }
    }

    @Test
    func `Can be observed by more than one flag pole`() async throws {
        let source = FlagValueDictionary()
        let firstPole = FlagPole(hoist: TestFlags.self, sources: [ source ])
        let secondPole = FlagPole(hoist: TestFlags.self, sources: [ source ])
        let first = Recorder(firstPole.$flag)
        let second = Recorder(secondPole.$flag)
        try await first.waitUntil { $0.last == false }
        try await second.waitUntil { $0.last == false }
        try await Task.sleep(for: .milliseconds(200))

        try source.setFlagValue(true, key: "flag")
        try await first.waitUntil { $0.last == true }
        try await second.waitUntil { $0.last == true }
    }

    @Test
    func `Changes made before it is observed are sent to the first observer`() async throws {
        let source = FlagValueDictionary()
        try source.setFlagValue(true, key: "flag")

        let recorder = Recorder(source.flagValueChanges { FlagKeyPath($0) })
        try await recorder.waitUntil { $0 == [ .some([ FlagKeyPath("flag") ]) ] }
    }

}

// MARK: - Fixtures

@FlagContainer
private struct TestFlags {

    @Flag("A flag for observing")
    var flag = false

}
