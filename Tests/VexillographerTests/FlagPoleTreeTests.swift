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
struct FlagPoleTreeTests {

    @Test
    func `Builds one item per top-level flag and group`() {
        let tree = FlagPoleTree(flagPole: FlagPole(hoist: TestFlags.self, sources: []))
        #expect(tree.items.count == 6)
        #expect(tree.keyPathByFlagKeyPath.isEmpty == false)
    }

    @Test
    func `Hides hidden flags, hidden groups and groups with no visible flags`() {
        let tree = FlagPoleTree(flagPole: FlagPole(hoist: TestFlags.self, sources: []))
        #expect(tree.items.count(where: { $0.isHidden == false }) == 3)
    }

    @Test
    func `Groups carry their children`() {
        let tree = FlagPoleTree(flagPole: FlagPole(hoist: TestFlags.self, sources: []))
        let groups = tree.items.compactMap { $0 as? any FlagPoleItemGroup }
        #expect(groups.count == 4)
        #expect(groups.map(\.items.count).sorted() == [1, 1, 1, 2])
    }

    @Test
    func `Builds a tree when two flags share a key`() {
        let tree = FlagPoleTree(flagPole: FlagPole(hoist: DuplicateKeyFlags.self, sources: []))
        #expect(tree.items.count == 2)
    }

    @Test
    func `Cache walks a pole once`() {
        let cache = FlagPoleTreeCache()
        let pole = FlagPole(hoist: TestFlags.self, sources: [])
        _ = cache.tree(for: pole)
        _ = cache.tree(for: pole)
        #expect(cache.walkCount == 1)
    }

    @Test
    func `Cache rebuilds for a different pole`() {
        let cache = FlagPoleTreeCache()
        _ = cache.tree(for: FlagPole(hoist: TestFlags.self, sources: []))
        let other = cache.tree(for: FlagPole(hoist: AllHiddenFlags.self, sources: []))
        #expect(cache.walkCount == 2)
        #expect(other.items.count == 1)
    }

}
