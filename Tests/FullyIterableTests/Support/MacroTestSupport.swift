//
//  MacroTestSupport.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftParser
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
    assertFullyIterableExpansionOnSwift510(
        originalSource,
        expandedSource: expectedExpandedSource,
        diagnostics: diagnostics,
        file: file,
        line: line
    )
    #endif
}

#if !canImport(SwiftSyntaxMacrosGenericTestSupport)
/// Swift 5.10's harness trims each member then re-indents. Compare the tokens,
/// not the leading spaces, so a first-line trim cannot fail the suite.
private func assertFullyIterableExpansionOnSwift510(
    _ originalSource: String,
    expandedSource expectedExpandedSource: String,
    diagnostics: [DiagnosticSpec],
    file: StaticString,
    line: UInt
) {
    let originalFile = Parser.parse(source: originalSource)
    let context = BasicMacroExpansionContext(
        sourceFiles: [originalFile: .init(moduleName: "TestModule", fullFilePath: "test.swift")]
    )
    let expanded = originalFile.expand(
        macros: ["FullyIterable": FullyIterableMacro.self],
        in: context,
        indentationWidth: .spaces(4)
    )
    let actual = normalizedExpansionSource(expanded.description)
    let expected = normalizedExpansionSource(expectedExpandedSource)
    if actual != expected {
        XCTFail(
            """
            Macro expansion did not produce the expected expanded source
            Actual expanded source:
            \(expanded.description)
            """,
            file: file,
            line: line
        )
    }

    if context.diagnostics.count != diagnostics.count {
        XCTFail(
            """
            Expected \(diagnostics.count) diagnostics but received \(context.diagnostics.count):
            \(context.diagnostics.map(\.message).joined(separator: "\n"))
            """,
            file: file,
            line: line
        )
        return
    }

    for (actualDiagnostic, expectedDiagnostic) in zip(context.diagnostics, diagnostics) {
        if actualDiagnostic.message != expectedDiagnostic.message {
            XCTFail(
                "message does not match: \(actualDiagnostic.message)",
                file: file,
                line: line
            )
        }
        if actualDiagnostic.diagMessage.severity != expectedDiagnostic.severity {
            XCTFail(
                "severity does not match",
                file: file,
                line: line
            )
        }
        let actualNotes = actualDiagnostic.notes.map(\.message)
        let expectedNotes = expectedDiagnostic.notes.map(\.message)
        if actualNotes != expectedNotes {
            XCTFail(
                "notes do not match: \(actualNotes)",
                file: file,
                line: line
            )
        }
        let actualFixIts = actualDiagnostic.fixIts.map(\.message.message)
        let expectedFixIts = expectedDiagnostic.fixIts.map(\.message)
        if actualFixIts != expectedFixIts {
            XCTFail(
                "Fix-Its do not match: \(actualFixIts)",
                file: file,
                line: line
            )
        }
    }
}

private func normalizedExpansionSource(_ source: String) -> String {
    source
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .split(separator: "\n", omittingEmptySubsequences: false)
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .joined(separator: "\n")
}
#endif
#endif
