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

import SwiftUI
import Vexil

/// The items Vexillographer displays for a flag pole, built by walking the pole once.
struct FlagPoleTree {

    var items: [any FlagPoleItem]
    var keyPathByFlagKeyPath: [FlagKeyPath: AnyKeyPath]

    init(flagPole: FlagPole<some FlagContainer>) {
        let visitor = FlagPoleVisitor(lookup: flagPole)
        flagPole.walk(visitor: visitor)
        self.items = visitor.items
        self.keyPathByFlagKeyPath = visitor.keyPathByFlagKeyPath
    }

}

/// Remembers the tree for the most recent flag pole so it is not rebuilt on every view update.
///
/// The shape of the tree depends only on the flag pole. Flag values and sources are read live,
/// so the cache only needs to rebuild when it is given a different pole.
@MainActor
final class FlagPoleTreeCache {

    private var cached: (id: ObjectIdentifier, tree: FlagPoleTree)?
    private(set) var walkCount = 0

    func tree(for flagPole: FlagPole<some FlagContainer>) -> FlagPoleTree {
        let id = ObjectIdentifier(flagPole)
        if let cached, cached.id == id {
            return cached.tree
        }
        let tree = FlagPoleTree(flagPole: flagPole)
        walkCount += 1
        cached = (id, tree)
        return tree
    }

}
