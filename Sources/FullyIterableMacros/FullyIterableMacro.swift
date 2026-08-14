//
//  FullyIterableMacro.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftSyntaxMacros

/// Implementation of the `@FullyIterable` attached macro.
struct FullyIterableMacro {
    #if compiler(>=6.0)
    /// Keep the trivia we emit. `.auto` pretty-prints members at column zero,
    /// which is the same indent as a file-level type in Xcode's expansion view.
    static var formatMode: FormatMode { .disabled }
    #endif
}
