//
//  FullyIterableMacro+Codegen.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftBasicFormat
import SwiftSyntax
import SwiftSyntaxBuilder

/// How generated `CaseIterable` extensions attach global-actor isolation.
///
/// Isolated protocol conformances (`extension Foo: @MainActor CaseIterable`)
/// are Swift 6.2+. Swift 5.10 to 6.1 accept `@MainActor extension Foo: CaseIterable`.
enum IsolationConformanceStyle: Equatable {
    /// Swift 6.2+: `extension Foo: @MainActor CaseIterable`.
    case isolatedProtocol
    /// Swift 5.10 to 6.1: `@MainActor extension Foo: CaseIterable`.
    case isolatedExtension

    static var current: IsolationConformanceStyle {
        #if compiler(>=6.2)
        return .isolatedProtocol
        #else
        return .isolatedExtension
        #endif
    }
}

enum FullyIterableCodegen {
    /// Indent generated members to match existing enum cases. Xcode splices
    /// plugin output as-is. The test harness also indents, so tests pass
    /// `indentationWidth: Trivia()`.
    static func indentedAsTypeMember(_ decl: DeclSyntax, of enumDecl: EnumDeclSyntax) -> DeclSyntax {
        let indent = memberIndent(of: enumDecl)
        guard !indent.isEmpty else {
            return decl
        }
        #if compiler(>=6.0)
        return decl.indented(by: indent, indentFirstLine: true)
        #else
        return indenting(decl, by: indent)
        #endif
    }

    private static func indenting(_ decl: DeclSyntax, by indent: Trivia) -> DeclSyntax {
        let pad = indent.description
        let text = pad + decl.description.split(separator: "\n", omittingEmptySubsequences: false)
            .joined(separator: "\n" + pad)
        return DeclSyntax(stringLiteral: text)
    }

    private static func memberIndent(of enumDecl: EnumDeclSyntax) -> Trivia {
        if let token = enumDecl.memberBlock.members.first?.decl.firstToken(viewMode: .sourceAccurate) {
            let indent = lineIndent(of: token)
            if !indent.isEmpty {
                return indent
            }
        }
        let base = enumDecl.firstToken(viewMode: .sourceAccurate).map(lineIndent(of:)) ?? []
        return Trivia(pieces: base.pieces + [.spaces(4)])
    }

    private static func lineIndent(of token: TokenSyntax) -> Trivia {
        #if compiler(>=6.0)
        return token.indentationOfLine
        #else
        return trailingWhitespace(afterLastNewlineIn: token.leadingTrivia)
        #endif
    }

    private static func trailingWhitespace(afterLastNewlineIn trivia: Trivia) -> Trivia {
        var spaces: [TriviaPiece] = []
        for piece in trivia.pieces {
            switch piece {
            case .newlines, .carriageReturns, .carriageReturnLineFeeds:
                spaces = []
            case .spaces, .tabs, .verticalTabs, .formfeeds:
                spaces.append(piece)
            default:
                spaces = []
            }
        }
        return Trivia(pieces: spaces)
    }

    static func allCasesFunction(model: EnumModel, parameters: [ParameterNamer.NamedParameter]) -> DeclSyntax {
        let access = model.accessPrefix
        let signature: String
        if parameters.isEmpty {
            signature = "\(access)static func allCases() -> [Self]"
        } else if parameters.count == 1, let only = parameters.first {
            signature = "\(access)static func allCases(\(parameterSignature(only))) -> [Self]"
        } else {
            let list = parameters
                .map { "    \(parameterSignature($0))" }
                .joined(separator: ",\n")
            signature = """
            \(access)static func allCases(
            \(list)
            ) -> [Self]
            """
        }

        let usesFunctionType = model.associatedValues.contains {
            containsFunctionType($0.type)
        }
        let body: String
        if usesFunctionType {
            let appends = caseConstructionExpressions(model: model, parameters: parameters)
                .map { "    cases.append(\($0))" }
                .joined(separator: "\n")
            body = """
                var cases: [Self] = []
            \(appends)
                return cases
            """
        } else {
            let elements = caseConstructionElements(model: model, parameters: parameters)
            body = """
                [
            \(elements)
                ]
            """
        }
        return DeclSyntax(
            stringLiteral: """
            /// Returns one instance of every case, using the provided associated values.
            \(signature) {
            \(body)
            }
            """
        )
    }

    static func representativeProperty(
        model: EnumModel,
        parameters: [ParameterNamer.NamedParameter],
        preferEmptyCall: Bool
    ) -> DeclSyntax {
        let access = model.accessPrefix
        let call = representativeCall(parameters: parameters, preferEmptyCall: preferEmptyCall)
        return DeclSyntax(
            stringLiteral: """
            /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
            \(access)static var allCases: [Self] {
                \(call)
            }
            """
        )
    }

    static func constrainedConvenienceExtension(
        type: some TypeSyntaxProtocol,
        model: EnumModel,
        parameters: [ParameterNamer.NamedParameter],
        constraints: [String],
        includeCaseIterable: Bool,
        preferEmptyCall: Bool
    ) throws -> ExtensionDeclSyntax {
        let whereClause: String
        if constraints.isEmpty {
            whereClause = ""
        } else {
            let requirement = constraints
                .map { "\($0): FullyIterableValue" }
                .joined(separator: ", ")
            whereClause = " where \(requirement)"
        }

        let conformance = isolatedConformance(isolationAttribute: model.isolationAttribute, includeCaseIterable: includeCaseIterable)
        let properties: String
        if ExpansionPlanner.shouldEmitConvenience(existing: model.existing) {
            let access = model.accessPrefix
            let call = representativeCall(parameters: parameters, preferEmptyCall: preferEmptyCall)
            properties = """
                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                \(access)static var allCases: [Self] {
                    \(call)
                }
            """
        } else {
            properties = ""
        }

        return try ExtensionDeclSyntax(
            """
            \(raw: extensionIsolationPrefix(isolationAttribute: model.isolationAttribute))extension \(type.trimmed)\(raw: conformance)\(raw: whereClause) {
            \(raw: properties)
            }
            """
        )
    }

    static func caseIterableExtension(type: some TypeSyntaxProtocol, model: EnumModel) throws -> ExtensionDeclSyntax {
        let conformance = isolatedConformance(isolationAttribute: model.isolationAttribute, includeCaseIterable: true)
        return try ExtensionDeclSyntax(
            """
            \(raw: extensionIsolationPrefix(isolationAttribute: model.isolationAttribute))extension \(type.trimmed)\(raw: conformance) {
            }
            """
        )
    }

    /// Isolated conformances (`extension Foo: @MainActor CaseIterable`) are
    /// Swift 6.2+. Older compilers get `@MainActor extension Foo: CaseIterable`.
    static func isolatedConformance(
        isolationAttribute: String?,
        includeCaseIterable: Bool,
        style: IsolationConformanceStyle = .current
    ) -> String {
        guard includeCaseIterable else {
            return ""
        }
        if style == .isolatedProtocol, let isolation = isolationAttribute {
            return ": \(isolation) CaseIterable"
        }
        return ": CaseIterable"
    }

    static func extensionIsolationPrefix(isolationAttribute: String?, style: IsolationConformanceStyle = .current) -> String {
        guard style == .isolatedExtension, let isolation = isolationAttribute else {
            return ""
        }
        return "\(isolation)\n"
    }

    private static func parameterSignature(_ parameter: ParameterNamer.NamedParameter) -> String {
        let type = parameterTypeDescription(parameter.value.type)
        if let defaultExpression = parameter.defaultExpression {
            return "\(parameter.escapedName): \(type) = \(defaultExpression)"
        }
        return "\(parameter.escapedName): \(type)"
    }

    /// Function types stored in enum cases are `@escaping`. Optional or
    /// tuple-wrapped functions are values, not parameters, so they must not
    /// be marked `@escaping` or the generated signature will not type-check.
    private static func parameterTypeDescription(_ type: TypeSyntax) -> String {
        let description = type.trimmedDescription
        let stripped = TypeAnalysis.stripped(type)
        if stripped.as(FunctionTypeSyntax.self) != nil, !description.contains("@escaping") {
            return "@escaping \(description)"
        }
        return description
    }

    /// Array literals of stored function types can crash SILGen. Walk the whole
    /// type so nested forms like `[(Int) -> Void]` and `Optional<(Int) -> Void>`
    /// still use `append`.
    private static func containsFunctionType(_ type: TypeSyntax) -> Bool {
        containsFunctionType(Syntax(type))
    }

    private static func containsFunctionType(_ node: Syntax) -> Bool {
        if node.is(FunctionTypeSyntax.self) {
            return true
        }
        return node.children(viewMode: .sourceAccurate).contains { child in
            containsFunctionType(child)
        }
    }

    private static func caseConstructionExpressions(model: EnumModel, parameters: [ParameterNamer.NamedParameter]) -> [String] {
        var parameterIndex = 0
        return model.cases.map { enumCase in
            let name = SwiftIdentifiers.escapeCaseName(enumCase.name)
            guard let associatedValues = enumCase.associatedValues else {
                return ".\(name)"
            }
            if associatedValues.isEmpty {
                return ".\(name)()"
            }
            let slice = parameters[parameterIndex..<(parameterIndex + associatedValues.count)]
            parameterIndex += associatedValues.count
            let arguments = slice.map { parameter in
                if let label = parameter.value.callSiteLabel {
                    return "\(SwiftIdentifiers.escape(label)): \(parameter.escapedName)"
                }
                return parameter.escapedName
            }
            if arguments.count == 1 {
                return ".\(name)(\(arguments[0]))"
            }
            return ".\(name)(\(arguments.joined(separator: ", ")))"
        }
    }

    private static func caseConstructionElements(model: EnumModel, parameters: [ParameterNamer.NamedParameter]) -> String {
        caseConstructionExpressions(model: model, parameters: parameters)
            .map { "        \($0)" }
            .joined(separator: ",\n")
    }

    static func representativeCall(parameters: [ParameterNamer.NamedParameter], preferEmptyCall: Bool) -> String {
        if parameters.isEmpty || preferEmptyCall {
            return "allCases()"
        }
        let arguments = parameters
            .map { parameter in
                let value = representativeExpression(for: parameter.value.type)
                return "\(parameter.escapedName): \(value)"
            }
            .joined(separator: ", ")
        return "allCases(\(arguments))"
    }

    static func representativeExpression(for type: TypeSyntax) -> String {
        representativeExpression(TypeAnalysis.stripped(type), depth: 0)
    }

    private static func representativeExpression(_ type: TypeSyntax, depth: Int) -> String {
        if depth > 16 {
            return ".allCasesDefaultValue"
        }

        if TypeAnalysis.isVoid(type) {
            return "()"
        }

        if type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) != nil {
            return "nil"
        }

        if let tuple = type.as(TupleTypeSyntax.self) {
            let elements = tuple.elements.map { element -> String in
                let expression = representativeExpression(
                    TypeAnalysis.stripped(element.type),
                    depth: depth + 1
                )
                if let label = element.firstName, !label.text.isEmpty, label.text != "_" {
                    return "\(label.text): \(expression)"
                }
                return expression
            }
            return "(\(elements.joined(separator: ", ")))"
        }

        if let function = type.as(FunctionTypeSyntax.self) {
            return synthesizedClosure(function, depth: depth)
        }

        if let metatype = type.as(MetatypeTypeSyntax.self) {
            return "\(metatype.baseType.trimmedDescription).self"
        }

        if let attributed = type.as(AttributedTypeSyntax.self) {
            return representativeExpression(attributed.baseType, depth: depth)
        }

        if shouldSynthesizeResult(type), let success = firstGenericArgument(type) {
            let expression = representativeExpression(
                TypeAnalysis.stripped(success),
                depth: depth + 1
            )
            return ".success(\(expression))"
        }

        return ".allCasesDefaultValue"
    }

    /// `Result` of tuples, functions, metatypes, or `Void` does not conform to
    /// `FullyIterableValue`. Synthesize `.success(...)` so those expansions type-check.
    private static func shouldSynthesizeResult(_ type: TypeSyntax) -> Bool {
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return identifier.name.text == "Result"
        }
        if let member = type.as(MemberTypeSyntax.self), member.name.text == "Result" {
            if let base = member.baseType.as(IdentifierTypeSyntax.self) {
                return TypeAnalysis.knownModules.contains(base.name.text)
            }
        }
        return false
    }

    private static func firstGenericArgument(_ type: TypeSyntax) -> TypeSyntax? {
        let clause: GenericArgumentClauseSyntax?
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            clause = identifier.genericArgumentClause
        } else if let member = type.as(MemberTypeSyntax.self) {
            clause = member.genericArgumentClause
        } else {
            clause = nil
        }
        guard let first = clause?.arguments.first else {
            return nil
        }
        return TypeAnalysis.typeFromGenericArgument(first)
    }

    private static func synthesizedClosure(_ function: FunctionTypeSyntax, depth: Int) -> String {
        let parameterCount = function.parameters.count
        let wildcards = (0..<parameterCount).map { _ in "_" }.joined(separator: ", ")
        let returnType = TypeAnalysis.stripped(function.returnClause.type)
        if TypeAnalysis.isVoid(returnType) {
            if parameterCount == 0 {
                return "{ }"
            }
            return "{ \(wildcards) in }"
        }
        let result = representativeExpression(returnType, depth: depth + 1)
        if parameterCount == 0 {
            return "{ \(result) }"
        }
        return "{ \(wildcards) in \(result) }"
    }
}
