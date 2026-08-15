//
//  MacroTestSupport.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftSyntax
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacros
import XCTest

#if canImport(SwiftSyntaxMacrosGenericTestSupport)
import SwiftSyntaxMacrosGenericTestSupport
#elseif canImport(SwiftSyntaxMacrosTestSupport)
import SwiftSyntaxMacrosTestSupport
#endif

#if canImport(FullyIterableMacros)
@testable import FullyIterableMacros

func assertFullyIterableExpansion(
    _ originalSource: String,
    expandedSource expectedExpandedSource: String,
    diagnostics: [DiagnosticSpec] = [],
    file: StaticString = #filePath,
    line: UInt = #line
) {
    #if canImport(SwiftSyntaxMacrosGenericTestSupport)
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
    #else
    SwiftSyntaxMacrosTestSupport.assertMacroExpansion(
        originalSource,
        expandedSource: expectedExpandedSource,
        diagnostics: diagnostics,
        macros: ["FullyIterable": FullyIterableMacro.self],
        indentationWidth: .spaces(4),
        file: file,
        line: line
    )
    #endif
}
#endif
