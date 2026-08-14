//
//  FullyIterableMacro+Diagnostics.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

enum FullyIterableDiagnostic: Error {
    case notAnEnum
    case invalidRepresentativeCasesArgument
    case preservedAllCasesProperty
    case preservedAllCasesFunction
    case redundantCaseIterable
    case caseIterableWithAssociatedValues
    case enabledRepresentativeCasesNote
}

extension FullyIterableDiagnostic: DiagnosticMessage {
    var severity: DiagnosticSeverity {
        switch self {
        case .notAnEnum, .invalidRepresentativeCasesArgument:
            return .error
        case .preservedAllCasesProperty, .preservedAllCasesFunction,
             .redundantCaseIterable, .caseIterableWithAssociatedValues,
             .enabledRepresentativeCasesNote:
            return .warning
        }
    }

    var diagnosticID: MessageID {
        MessageID(domain: "FullyIterableMacros", id: "FullyIterable.\(self)")
    }

    var message: String {
        switch self {
        case .notAnEnum:
            return "'@FullyIterable' can only be attached to an enum"
        case .invalidRepresentativeCasesArgument:
            return "'representativeCases' must be '.automatic', '.enabled', or '.disabled'"
        case .preservedAllCasesProperty:
            return "'@FullyIterable' will not generate 'allCases' because it is already declared"
        case .preservedAllCasesFunction:
            return "'@FullyIterable' will not generate 'allCases(...)' because a function named 'allCases' is already declared"
        case .redundantCaseIterable:
            return "'@FullyIterable' will not add a 'CaseIterable' conformance because this enum already declares one"
        case .caseIterableWithAssociatedValues:
            return "this enum declares 'CaseIterable' but has associated values; '@FullyIterable' cannot synthesize 'CaseIterable' unless representative-value conveniences are generated"
        case .enabledRepresentativeCasesNote:
            return "'@FullyIterable' cannot generate 'allCases' for recursive associated values, even when 'representativeCases' is '.enabled'"
        }
    }

    func diagnose(at node: some SyntaxProtocol, fixIts: [FixIt] = []) -> Diagnostic {
        Diagnostic(node: Syntax(node), message: self, fixIts: fixIts)
    }
}

enum FullyIterableFixIt: FixItMessage {
    case removeAttribute

    var message: String {
        switch self {
        case .removeAttribute:
            return "remove '@FullyIterable'"
        }
    }

    var fixItID: MessageID {
        MessageID(domain: "FullyIterableMacros", id: "FullyIterable.FixIt.\(self)")
    }
}

enum FullyIterableNote: NoteMessage {
    case attachToEnum
    case useExplicitAllCases
    case enableRepresentativeCases

    var message: String {
        switch self {
        case .attachToEnum:
            return "'@FullyIterable' expands members and a 'CaseIterable' conformance for enum types only"
        case .useExplicitAllCases:
            return "use the generated 'allCases(...)' function and pass associated values explicitly"
        case .enableRepresentativeCases:
            return "add 'FullyIterableValue' conformances and pass 'representativeCases: .enabled' to generate 'allCases'"
        }
    }

    var noteID: MessageID {
        MessageID(domain: "FullyIterableMacros", id: "FullyIterable.Note.\(self)")
    }
}

extension MacroExpansionContext {
    func diagnose(
        _ diagnostic: FullyIterableDiagnostic,
        at node: some SyntaxProtocol,
        notes: [Note] = [],
        fixIts: [FixIt] = []
    ) {
        diagnose(
            Diagnostic(
                node: Syntax(node),
                message: diagnostic,
                notes: notes,
                fixIts: fixIts
            )
        )
    }

    func diagnoseNotAnEnum(attribute: AttributeSyntax, declaration: some DeclGroupSyntax) {
        diagnose(
            .notAnEnum,
            at: attribute,
            notes: [
                Note(node: Syntax(declaration), message: FullyIterableNote.attachToEnum)
            ],
            fixIts: [FullyIterableMacro.removeAttributeFixIt(attribute)]
        )
    }
}
