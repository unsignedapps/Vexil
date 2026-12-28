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

class FlagPoleVisitor: FlagVisitor {

    var lookup: any FlagLookup
    var items = [any FlagPoleItem]()
    var groupStack = [any FlagPoleItemGroup]()
    var keyPathByFlagKeyPath = [FlagKeyPath: AnyKeyPath]()

    init(lookup: any FlagLookup) {
        self.lookup = lookup
    }

    func beginContainer(keyPath: FlagKeyPath, containerType: Any.Type) {
        guard let containerType = containerType as? any FlagContainer.Type else {
            return
        }
        let container = containerType.init(_flagKeyPath: keyPath, _flagLookup: lookup)
        do {
            try record(container.flagKeyPaths)
        } catch {
            // Flag keys must be unique. Two flags that share a key read and write the same
            // stored value, so this is a mistake in how the flags are defined.
            preconditionFailure(error.description)
        }
    }

    /// Records the key path of each flag, throwing if its key has already been recorded.
    func record(_ flagKeyPaths: [(FlagKeyPath, AnyKeyPath)]) throws(DuplicateFlagKey) {
        for (flagKeyPath, keyPath) in flagKeyPaths {
            if let existing = keyPathByFlagKeyPath[flagKeyPath] {
                throw DuplicateFlagKey(key: flagKeyPath.key, flags: [existing, keyPath].map { String(describing: $0) })
            }
            keyPathByFlagKeyPath[flagKeyPath] = keyPath
        }
    }

    func beginGroup(keyPath: FlagKeyPath, wigwag: () -> FlagGroupWigwag<some FlagContainer>) {
        groupStack.append(FlagGroupItem(wigwag()))
    }

    func visitFlag<Value: FlagValue>(
        keyPath: FlagKeyPath,
        value: () -> Value?,
        defaultValue: Value,
        wigwag: () -> FlagWigwag<Value>,
    ) {
        appendToGroupOrRoot(FlagItem(wigwag()))
    }

    func endGroup(keyPath: FlagKeyPath) {
        appendToGroupOrRoot(groupStack.removeLast())
    }

    private func appendToGroupOrRoot(_ newItem: any FlagPoleItem) {
        if groupStack.last != nil {
            groupStack[groupStack.count - 1].items.append(newItem)
        } else {
            items.append(newItem)
        }
    }

}

/// Two flags on the same flag pole resolve to the same key.
struct DuplicateFlagKey: Error, CustomStringConvertible {

    var key: String
    /// The flags that share the key, described by their key paths.
    var flags: [String]

    var description: String {
        let names = flags.sorted().joined(separator: " and ")
        return "Vexillographer found more than one flag with the key \"\(key)\": \(names). Flag keys must be unique."
    }

}

private extension FlagContainer {

    /// The key path of each flag in this container, type-erased and paired with its flag key path.
    var flagKeyPaths: [(FlagKeyPath, AnyKeyPath)] {
        _allFlagKeyPaths.map { ($0.value, $0.key) }
    }

}
