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

public struct Vexillographer: View {

    @State
    private var searchText = ""

    public init() {}

    public var body: some View {
        FlagList(searchText: searchText)
            // Want to make this opt in?
            .searchable(text: $searchText)
    }

}

private struct FlagList: View {

    var searchText: String
    @Environment(\.flagPoleContext)
    private var flagPoleContext
    @Environment(\.isSearching)
    private var isSearching

    var body: some View {
        List {
            switch flagPoleContext.content(searchText: searchText, isSearching: isSearching) {
            case let .items(items):
                ForEach(items, id: \.keyPath, content: \.content)

            case .unattached:
                FlagListMessage(
                    "No Flag Pole",
                    message: "Use Vexillographer(flagPole:editableSource:), or add .flagPole(_:editableSource:) to a parent view.",
                )

            case .noFlags:
                FlagListMessage("No Flags")

            case let .noResults(searchText):
                if #available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *) {
                    ContentUnavailableView.search(text: searchText)
                        .listRowBackground(Color.clear)
                } else {
                    FlagListMessage("No Results")
                }
            }
        }
#if os(iOS)
        .listStyle(.insetGrouped)
#endif
    }

}

/// A centred message shown in place of the flag list.
private struct FlagListMessage: View {

    var title: String
    var message: String?

    init(_ title: String, message: String? = nil) {
        self.title = title
        self.message = message
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.title2.weight(.semibold))
            if let message {
                Text(message)
                    .font(.callout)
                    .foregroundColor(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
    }

}
