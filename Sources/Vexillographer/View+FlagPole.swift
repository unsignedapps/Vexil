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

public extension View {

    func flagPole(
        _ flagPole: FlagPole<some FlagContainer>,
        editableSource: (any FlagValueSource)? = nil,
    ) -> some View {
        modifier(FlagPoleModifier(flagPole: flagPole, editableSource: editableSource))
    }

}

private struct FlagPoleModifier<RootGroup: FlagContainer>: ViewModifier {
    var flagPole: FlagPole<RootGroup>
    var editableSource: (any FlagValueSource)?

    @State
    private var cache = FlagPoleTreeCache()

    func body(content: Content) -> some View {
        let tree = cache.tree(for: flagPole)
        return content
            .transformEnvironment(\.flagPoleContext) {
                $0.items = tree.items
                $0.keyPathByFlagKeyPath = tree.keyPathByFlagKeyPath
                $0.editableSource = editableSource
                $0.streamManager = flagPole.manager
            }
    }
}
