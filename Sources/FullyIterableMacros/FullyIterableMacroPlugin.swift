//
//  FullyIterableMacroPlugin.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct FullyIterableMacroPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        FullyIterableMacro.self,
    ]
}
