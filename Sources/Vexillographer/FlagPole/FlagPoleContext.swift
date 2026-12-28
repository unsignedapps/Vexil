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

struct FlagPoleContext {

    var items: [any FlagPoleItem] = []
    var editableSource: (any FlagValueSource)?
    var streamManager: Lock<StreamManager>?
    var sources: [any FlagValueSource] {
        streamManager?.withLock { $0.sources } ?? []
    }

    var keyPathByFlagKeyPath = [FlagKeyPath: AnyKeyPath]()
    var styles = [AnyHashable: any FlagControlStyle]()

    func items(matching searchText: String) -> [any FlagPoleItem] {
        items.flatMap { $0.items(matching: searchText) }
    }

    @MainActor
    func styledControl<Value: FlagValue>(configuration: FlagControlConfiguration<Value>) -> AnyView? {
        if let keyPath = keyPathByFlagKeyPath[configuration.keyPath], let style = styles[keyPath] {
            style.control(configuration: configuration)
        } else if let style = styles[ObjectIdentifier(Value.self)] {
            style.control(configuration: configuration)
        } else {
            nil
        }
    }

}

/// What the Vexillographer list should display for a given context and search state.
enum FlagListContent {

    /// No flag pole has been attached to the view hierarchy.
    case unattached

    /// The flag pole has no visible flags.
    case noFlags

    /// The search matched no visible flags.
    case noResults(searchText: String)

    /// The items to display.
    case items([any FlagPoleItem])

}

extension FlagPoleContext {

    /// Whether a flag pole has been attached with `flagPole(_:editableSource:)`.
    var isAttached: Bool {
        streamManager != nil
    }

    func content(searchText: String, isSearching: Bool) -> FlagListContent {
        guard isAttached else {
            return .unattached
        }
        let visibleItems = items.filter { $0.isHidden == false }
        guard visibleItems.isEmpty == false else {
            return .noFlags
        }
        guard isSearching else {
            return .items(visibleItems)
        }
        let matchingItems = items(matching: searchText)
        return matchingItems.isEmpty ? .noResults(searchText: searchText) : .items(matchingItems)
    }

}

extension EnvironmentValues {

    @Entry
    var flagPoleContext = FlagPoleContext()

}
