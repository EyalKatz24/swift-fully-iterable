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
import SwiftBasicFormat
import SwiftDiagnostics
import SwiftParser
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
/// Swift 5.10's test harness pretty-prints and trims member trivia even when
/// `formatMode` is `.disabled`. Compare a basic-formatted tree so indent does
/// not fail the suite, then check diagnostics against the same expansion.
private func assertFullyIterableExpansionOnSwift510(
    _ originalSource: String,
    expandedSource expectedExpandedSource: String,
    diagnostics: [DiagnosticSpec],
    file: StaticString,
    line: UInt
) {
    let macros: [String: Macro.Type] = ["FullyIterable": FullyIterableMacro.self]
    let originalFile = Parser.parse(source: originalSource)
    let context = BasicMacroExpansionContext(
        sourceFiles: [originalFile: .init(moduleName: "TestModule", fullFilePath: "test.swift")]
    )
    let expanded = originalFile.expand(
        macros: macros,
        in: context,
        indentationWidth: .spaces(4)
    )

    let actual = canonicalSource(expanded.description)
    let expected = canonicalSource(expectedExpandedSource)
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

    for (actualDiagnostic, spec) in zip(context.diagnostics, diagnostics) {
        assertDiagnostic(actualDiagnostic, in: context, expected: spec, file: file, line: line)
    }
}

private func canonicalSource(_ source: String) -> String {
    Parser.parse(source: source)
        .formatted(using: BasicFormat(indentationWidth: .spaces(4)))
        .description
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

private func assertDiagnostic(
    _ diagnostic: Diagnostic,
    in context: BasicMacroExpansionContext,
    expected spec: DiagnosticSpec,
    file: StaticString,
    line: UInt
) {
    XCTAssertEqual(diagnostic.message, spec.message, "message does not match", file: file, line: line)
    XCTAssertEqual(diagnostic.diagMessage.severity, spec.severity, "severity does not match", file: file, line: line)

    let location = context.location(for: diagnostic.position, anchoredAt: diagnostic.node, fileName: "")
    XCTAssertEqual(location.line, spec.line, "line does not match", file: file, line: line)
    XCTAssertEqual(location.column, spec.column, "column does not match", file: file, line: line)

    if diagnostic.notes.count != spec.notes.count {
        XCTFail(
            """
            Expected \(spec.notes.count) notes but received \(diagnostic.notes.count):
            \(diagnostic.notes.map(\.message).joined(separator: "\n"))
            """,
            file: file,
            line: line
        )
    } else {
        for (note, expectedNote) in zip(diagnostic.notes, spec.notes) {
            XCTAssertEqual(note.message, expectedNote.message, "message of note does not match", file: file, line: line)
            let noteLocation = context.location(for: note.position, anchoredAt: note.node, fileName: "")
            XCTAssertEqual(noteLocation.line, expectedNote.line, "line of note does not match", file: file, line: line)
            XCTAssertEqual(noteLocation.column, expectedNote.column, "column of note does not match", file: file, line: line)
        }
    }

    if diagnostic.fixIts.count != spec.fixIts.count {
        XCTFail(
            """
            Expected \(spec.fixIts.count) Fix-Its but received \(diagnostic.fixIts.count):
            \(diagnostic.fixIts.map(\.message.message).joined(separator: "\n"))
            """,
            file: file,
            line: line
        )
    } else {
        for (fixIt, expectedFixIt) in zip(diagnostic.fixIts, spec.fixIts) {
            XCTAssertEqual(
                fixIt.message.message,
                expectedFixIt.message,
                "message of Fix-It does not match",
                file: file,
                line: line
            )
        }
    }
}
#endif
#endif
