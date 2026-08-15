//
//  MacroTestSupport.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if compiler(>=6.0)
import SwiftSyntax
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacros
import SwiftSyntaxMacrosGenericTestSupport

#if canImport(FullyIterableMacros)
@testable import FullyIterableMacros

func assertFullyIterableExpansion(
    _ originalSource: String,
    expandedSource expectedExpandedSource: String,
    diagnostics: [DiagnosticSpec] = [],
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let specs: [String: MacroSpec] = [
        "FullyIterable": MacroSpec(type: FullyIterableMacro.self, conformances: ["CaseIterable"])
    ]
    SwiftSyntaxMacrosGenericTestSupport.assertMacroExpansion(
        originalSource,
        expandedSource: expectedExpandedSource,
        diagnostics: diagnostics,
        macroSpecs: specs,
        indentationWidth: Trivia(),
        failureHandler: { spec in
            XCTFail(spec.message, file: file, line: line)
        }
    )
}
#endif
#endif
