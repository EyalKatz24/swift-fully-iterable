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
#else
import SwiftDiagnostics
import SwiftParser
#endif

#if canImport(FullyIterableMacros)
@testable import FullyIterableMacros

#if !canImport(SwiftSyntaxMacrosGenericTestSupport)
struct NoteSpec {
    var message: String
    var line: Int
    var column: Int

    init(message: String, line: Int, column: Int) {
        self.message = message
        self.line = line
        self.column = column
    }
}

struct FixItSpec {
    var message: String

    init(message: String) {
        self.message = message
    }
}

struct DiagnosticSpec {
    var message: String
    var line: Int
    var column: Int
    var severity: DiagnosticSeverity
    var notes: [NoteSpec]
    var fixIts: [FixItSpec]

    init(
        message: String,
        line: Int,
        column: Int,
        severity: DiagnosticSeverity = .error,
        notes: [NoteSpec] = [],
        fixIts: [FixItSpec] = []
    ) {
        self.message = message
        self.line = line
        self.column = column
        self.severity = severity
        self.notes = notes
        self.fixIts = fixIts
    }
}
#endif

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
        var received = ""
        for diagnostic in context.diagnostics {
            if !received.isEmpty {
                received += "\n"
            }
            received += diagnostic.message
        }
        XCTFail(
            """
            Expected \(diagnostics.count) diagnostics but received \(context.diagnostics.count):
            \(received)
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
            XCTFail("severity does not match", file: file, line: line)
        }

        var actualNotes: [String] = []
        for note in actualDiagnostic.notes {
            actualNotes.append(note.message)
        }
        var expectedNotes: [String] = []
        for note in expectedDiagnostic.notes {
            expectedNotes.append(note.message)
        }
        if actualNotes != expectedNotes {
            XCTFail("notes do not match: \(actualNotes)", file: file, line: line)
        }

        var actualFixIts: [String] = []
        for fixIt in actualDiagnostic.fixIts {
            actualFixIts.append(fixIt.message.message)
        }
        var expectedFixIts: [String] = []
        for fixIt in expectedDiagnostic.fixIts {
            expectedFixIts.append(fixIt.message)
        }
        if actualFixIts != expectedFixIts {
            XCTFail("Fix-Its do not match: \(actualFixIts)", file: file, line: line)
        }
    }
    #endif
}

#if !canImport(SwiftSyntaxMacrosGenericTestSupport)
private func normalizedExpansionSource(_ source: String) -> String {
    var lines: [String] = []
    source.split(separator: "\n", omittingEmptySubsequences: false).forEach { line in
        lines.append(trimmingWhitespace(String(line)))
    }
    while lines.first == "" {
        lines.removeFirst()
    }
    while lines.last == "" {
        lines.removeLast()
    }
    var collapsed: [String] = []
    for line in lines {
        if line.isEmpty, collapsed.last == "" {
            continue
        }
        collapsed.append(line)
    }
    return collapsed.joined(separator: "\n")
}

private func trimmingWhitespace(_ text: String) -> String {
    var start = text.startIndex
    var end = text.endIndex
    while start < end, text[start].isWhitespace {
        start = text.index(after: start)
    }
    while end > start {
        let previous = text.index(before: end)
        if text[previous].isWhitespace {
            end = previous
        } else {
            break
        }
    }
    return String(text[start..<end])
}
#endif
#endif
