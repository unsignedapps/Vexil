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

import Vexil

@FlagContainer
struct TestFlags {

    @Flag("Top level flag")
    var topLevel = false

    @Flag(description: "Hidden flag", display: .hidden)
    var secret = false

    @FlagGroup("Nested group")
    var nested: NestedFlags

    @FlagGroup(description: "Section group", display: .section)
    var section: SectionFlags

    @FlagGroup("Explicitly hidden group", display: .hidden)
    var hiddenGroup: HiddenFlags

    @FlagGroup("Group with only hidden flags")
    var emptyLooking: HiddenFlags

}

@FlagContainer
struct NestedFlags {

    @Flag("Nested boolean")
    var nestedBoolean = true

    @Flag("Nested string")
    var nestedString = "x"

}

@FlagContainer
struct SectionFlags {

    @Flag("Section integer")
    var sectionInteger = 1

}

@FlagContainer
struct HiddenFlags {

    @Flag(description: "Never shown", display: .hidden)
    var neverShown = false

}

@FlagContainer
struct AllHiddenFlags {

    @Flag(description: "Never shown", display: .hidden)
    var neverShown = false

}

/// Never hoisted: Vexillographer traps on duplicate keys. Used for its key paths only.
@FlagContainer
struct DuplicateKeyFlags {

    @Flag(keyStrategy: .customKey("shared"), description: "Original flag")
    var original = false

    @Flag(keyStrategy: .customKey("shared"), description: "Renamed flag")
    var renamed = false

}
