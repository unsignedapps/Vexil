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
import Testing
import Vexil
@testable import Vexillographer

@MainActor
struct FlagTextFieldTests {

    @Test
    func `Does not save text that matches the current value`() {
        var saved = [String]()
        let value = Binding(get: { "Current" }, set: { saved.append($0) })

        FlagTextField<String>.save("Current", to: value, formatted: \.self)
        #expect(saved.isEmpty)
    }

    @Test
    func `Saves text that is different to the current value`() {
        var saved = [String]()
        let value = Binding(get: { "Current" }, set: { saved.append($0) })

        FlagTextField<String>.save("Changed", to: value, formatted: \.self)
        #expect(saved == [ "Changed" ])
    }

    @Test
    func `Saves an empty string when the text was cleared`() {
        var saved = [String]()
        let value = Binding(get: { "Current" }, set: { saved.append($0) })

        FlagTextField<String>.save("", to: value, formatted: \.self)
        #expect(saved == [ "" ])
    }

}
