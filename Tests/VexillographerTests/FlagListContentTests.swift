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
import Vexil
@testable import Vexillographer

@MainActor
struct FlagListContentTests {

    @Test
    func `Default context is unattached`() {
        guard case .unattached = FlagPoleContext().content(searchText: "", isSearching: false) else {
            Issue.record("expected .unattached")
            return
        }
    }

    @Test
    func `Lists visible top-level items when not searching`() {
        let content = context(for: FlagPole(hoist: TestFlags.self, sources: [])).content(searchText: "", isSearching: false)
        guard case let .items(items) = content else {
            Issue.record("expected .items")
            return
        }
        #expect(items.count == 3)
    }

    @Test
    func `A pole with only hidden flags has no flags`() {
        let content = context(for: FlagPole(hoist: AllHiddenFlags.self, sources: [])).content(searchText: "", isSearching: false)
        guard case .noFlags = content else {
            Issue.record("expected .noFlags")
            return
        }
    }

    @Test
    func `Searching with empty text lists every visible flag flat`() {
        let content = context(for: FlagPole(hoist: TestFlags.self, sources: [])).content(searchText: "", isSearching: true)
        guard case let .items(items) = content else {
            Issue.record("expected .items")
            return
        }
        // topLevel, nestedBoolean, nestedString, sectionInteger
        #expect(items.count == 4)
    }

    @Test
    func `Searching matches case-insensitively inside groups`() {
        let content = context(for: FlagPole(hoist: TestFlags.self, sources: [])).content(searchText: "BOOLEAN", isSearching: true)
        guard case let .items(items) = content else {
            Issue.record("expected .items")
            return
        }
        #expect(items.count == 1)
    }

    @Test
    func `Searching never finds hidden flags`() {
        let content = context(for: FlagPole(hoist: TestFlags.self, sources: [])).content(searchText: "never", isSearching: true)
        guard case let .noResults(searchText) = content else {
            Issue.record("expected .noResults")
            return
        }
        #expect(searchText == "never")
    }

}

/// Builds a context the same way the `flagPole` modifier does.
@MainActor
private func context(for flagPole: FlagPole<some FlagContainer>) -> FlagPoleContext {
    let tree = FlagPoleTree(flagPole: flagPole)
    var context = FlagPoleContext()
    context.items = tree.items
    context.keyPathByFlagKeyPath = tree.keyPathByFlagKeyPath
    context.streamManager = flagPole.manager
    return context
}
