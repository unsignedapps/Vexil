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

/// A searchable list of every flag on a flag pole, with controls to edit their values.
///
/// Vexillographer provides its own list and search field, so place it directly inside a
/// navigation container rather than inside a `Form` or `List`:
///
/// ```swift
/// NavigationStack {
///     Vexillographer(flagPole: flagPole, editableSource: UserDefaults.standard)
/// }
/// ```
///
public struct Vexillographer: View {

    @State
    private var searchText = ""

    /// Attaches the flag pole passed to an initialiser, if there was one.
    private var attachFlagPole: ((AnyView) -> AnyView)?

    // MARK: - Initialisation

    /// Initialises a new `Vexillographer` that displays the flag pole attached to a parent view.
    ///
    /// A parent view must attach the flag pole with the `flagPole(_:editableSource:)` modifier.
    /// Use this when you also display your own ``FlagControl`` views for the same flag pole.
    ///
    public init() {}

    /// Initialises a new `Vexillographer` instance with the provided FlagPole and source
    ///
    /// - Parameters:
    ///   - flagPole:           A `FlagPole` instance manages the flag and source hierarchy we want to display
    ///   - editableSource:     An optional `FlagValueSource` for editing the flag values in. If `nil` the flag values are displayed read-only
    ///
    public init(flagPole: FlagPole<some FlagContainer>, editableSource: (any FlagValueSource)? = nil) {
        self.attachFlagPole = { AnyView($0.flagPole(flagPole, editableSource: editableSource)) }
    }

    /// Initialises a new `Vexillographer` instance with the provided FlagPole and a source that
    /// is not `Sendable`, such as `UserDefaults`.
    ///
    /// If the flag pole already has a source wrapping the same instance, that one is used. Otherwise
    /// the source is wrapped without checking that it is safe to use from other threads, so only pass
    /// sources that are, like `UserDefaults`.
    ///
    /// - Parameters:
    ///   - flagPole:           A `FlagPole` instance manages the flag and source hierarchy we want to display
    ///   - editableSource:     The source for editing the flag values in.
    ///
    public init(flagPole: FlagPole<some FlagContainer>, editableSource: (some NonSendableFlagValueSource)?) {
        self.init(flagPole: flagPole, editableSource: editableSource.map { flagPole.editableSource(for: $0) })
    }

    /// Initialises a new `Vexillographer` instance using the Vexil 2 parameter label.
    @available(*, deprecated, renamed: "init(flagPole:editableSource:)")
    public init(flagPole: FlagPole<some FlagContainer>, source: (any FlagValueSource)?) {
        self.init(flagPole: flagPole, editableSource: source)
    }

    /// Initialises a new `Vexillographer` instance using the Vexil 2 parameter label.
    @available(*, deprecated, renamed: "init(flagPole:editableSource:)")
    public init(flagPole: FlagPole<some FlagContainer>, source: (some NonSendableFlagValueSource)?) {
        self.init(flagPole: flagPole, editableSource: source)
    }

    // MARK: - Body

    public var body: some View {
        let list = FlagList(searchText: searchText)
            // Want to make this opt in?
            .searchable(text: $searchText)
        if let attachFlagPole {
            attachFlagPole(AnyView(list))
        } else {
            list
        }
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
