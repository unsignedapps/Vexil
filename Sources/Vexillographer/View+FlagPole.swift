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

    /// Attaches a flag pole to this view so that ``Vexillographer`` and ``FlagControl`` views
    /// inside it can display and edit its flags.
    ///
    /// - Parameters:
    ///   - flagPole:           The `FlagPole` whose flags should be displayed.
    ///   - editableSource:     The `FlagValueSource` that edits are saved to. If `nil` the flags are displayed read-only.
    ///
    func flagPole(
        _ flagPole: FlagPole<some FlagContainer>,
        editableSource: (any FlagValueSource)? = nil,
    ) -> some View {
        modifier(FlagPoleModifier(flagPole: flagPole, editableSource: editableSource))
    }

    /// Attaches a flag pole to this view so that ``Vexillographer`` and ``FlagControl`` views
    /// inside it can display and edit its flags.
    ///
    /// Use this when your editable source is not `Sendable`, such as `UserDefaults`. If the flag pole
    /// already has a source wrapping the same instance, that one is used. Otherwise the source is
    /// wrapped without checking that it is safe to use from other threads, so only pass sources
    /// that are, like `UserDefaults`.
    ///
    /// - Parameters:
    ///   - flagPole:           The `FlagPole` whose flags should be displayed.
    ///   - editableSource:     The source that edits are saved to.
    ///
    func flagPole(
        _ flagPole: FlagPole<some FlagContainer>,
        editableSource: (some NonSendableFlagValueSource)?,
    ) -> some View {
        self.flagPole(flagPole, editableSource: editableSource.map { flagPole.editableSource(for: $0) })
    }

}

extension FlagPole {

    /// Finds the `FlagValueSource` to edit for a source that is not itself `Sendable`.
    ///
    /// Prefers the flag pole's own coordinator for that exact source instance, so that edits go
    /// through the same coordinator the flag pole reads from. Otherwise the source is wrapped in
    /// a new coordinator.
    func editableSource<Source: NonSendableFlagValueSource>(for source: Source) -> any FlagValueSource {
        for case let coordinator as FlagValueSourceCoordinator<Source> in _sources where coordinator.wraps(source) {
            return coordinator
        }
        return FlagValueSourceCoordinator(uncheckedSource: source)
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
