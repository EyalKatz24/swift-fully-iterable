//
//  FullyIterableMacro+Analysis.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftSyntax

enum RepresentativeCasesPolicy: Equatable {
    case automatic
    case enabled
    case disabled
}

struct ExistingMembers: Equatable {
    var hasAllCasesProperty = false
    var hasAllCasesFunction = false
    var hasCaseIterable = false
}

struct AssociatedValueModel {
    var caseName: String
    /// External argument label used when constructing the enum case, or `nil` if unlabeled.
    var callSiteLabel: String?
    /// Source label used by the naming algorithm, or `nil` if the value is unlabeled.
    var namingLabel: String?
    var type: TypeSyntax

    var typeDescription: String {
        type.trimmedDescription
    }
}

struct CaseModel {
    var name: String
    /// `nil` means the case has no parameter clause (`case home`).
    /// Empty means an empty clause (`case home()`).
    var associatedValues: [AssociatedValueModel]?

    var hasParameterClause: Bool {
        associatedValues != nil
    }
}

struct EnumModel {
    var name: String
    var accessPrefix: String
    var isolationAttribute: String?
    var genericParameterNames: [String]
    var cases: [CaseModel]
    var existing: ExistingMembers

    var genericParameterNameSet: Set<String> {
        Set(genericParameterNames)
    }

    var hasAnyParameterClause: Bool {
        cases.contains { $0.hasParameterClause }
    }

    var associatedValues: [AssociatedValueModel] {
        cases.flatMap { $0.associatedValues ?? [] }
    }
}

enum EnumAnalysis {
    static func parse(_ declaration: EnumDeclSyntax, lexicalContext: [Syntax] = []) -> EnumModel {
        EnumModel(
            name: declaration.name.text,
            accessPrefix: accessPrefix(from: declaration),
            isolationAttribute: isolationAttribute(from: declaration),
            genericParameterNames: genericParameterNames(from: declaration, lexicalContext: lexicalContext),
            cases: cases(from: declaration),
            existing: existingMembers(from: declaration)
        )
    }

    static func policy(from attribute: AttributeSyntax) -> Result<RepresentativeCasesPolicy, FullyIterableDiagnostic> {
        guard let arguments = attribute.arguments else {
            return .success(.automatic)
        }
        guard case let .argumentList(list) = arguments else {
            return .failure(.invalidRepresentativeCasesArgument)
        }
        guard let argument = list.first(where: { $0.label?.text == "representativeCases" }) else {
            return .success(.automatic)
        }
        let description = argument.expression.trimmedDescription
        let lastComponent = description.split(separator: ".").last.map(String.init) ?? description
        switch lastComponent {
        case "automatic":
            return .success(.automatic)
        case "enabled":
            return .success(.enabled)
        case "disabled":
            return .success(.disabled)
        default:
            return .failure(.invalidRepresentativeCasesArgument)
        }
    }

    private static func accessPrefix(from enumDecl: EnumDeclSyntax) -> String {
        let accessKeywords: Set<String> = [
            "open", "public", "package", "internal", "fileprivate", "private",
        ]
        guard let modifier = enumDecl.modifiers.first(where: { accessKeywords.contains($0.name.text) }) else {
            return ""
        }
        switch modifier.name.text {
        case "open", "public":
            return "public "
        case "package":
            return "package "
        case "fileprivate":
            return "fileprivate "
        case "private":
            return "private "
        default:
            return ""
        }
    }

    /// Global-actor attributes that must isolate the generated `CaseIterable`
    /// conformance. Needed so `@MainActor` enums pass Swift 6 isolation checks.
    private static func isolationAttribute(from enumDecl: EnumDeclSyntax) -> String? {
        for attribute in enumDecl.attributes {
            guard let attr = attribute.as(AttributeSyntax.self) else {
                continue
            }
            let name = attr.attributeName.trimmedDescription
            let last = name.split(separator: ".").last.map(String.init) ?? name
            if last == "MainActor" {
                return "@MainActor"
            }
            if attr.arguments == nil, last.hasSuffix("Actor") {
                return "@\(last)"
            }
        }
        return nil
    }

    /// Generic names in scope for associated-value analysis: this enum's
    /// parameters, then enclosing types from `lexicalContext` (what the
    /// compiler plugin can see) and parent syntax (what expansion tests
    /// provide). Inner names win when they shadow. Nested enums then match
    /// `enum Kind<T>`. Drop `lexicalContext` / the parent walk to restore
    /// "enum clause only."
    private static func genericParameterNames(
        from enumDecl: EnumDeclSyntax,
        lexicalContext: [Syntax]
    ) -> [String] {
        var names: [String] = []
        var seen: Set<String> = []

        func append(from node: Syntax) {
            guard let clause = genericParameterClause(of: node) else {
                return
            }
            for parameter in clause.parameters {
                let name = parameter.name.text
                if seen.insert(name).inserted {
                    names.append(name)
                }
            }
        }

        append(from: Syntax(enumDecl))
        for node in lexicalContext {
            append(from: node)
        }
        var current = enumDecl.parent
        while let node = current {
            append(from: node)
            current = node.parent
        }
        return names
    }

    private static func genericParameterClause(of node: Syntax) -> GenericParameterClauseSyntax? {
        if let enumDecl = node.as(EnumDeclSyntax.self) {
            return enumDecl.genericParameterClause
        }
        if let structDecl = node.as(StructDeclSyntax.self) {
            return structDecl.genericParameterClause
        }
        if let classDecl = node.as(ClassDeclSyntax.self) {
            return classDecl.genericParameterClause
        }
        if let actorDecl = node.as(ActorDeclSyntax.self) {
            return actorDecl.genericParameterClause
        }
        if let functionDecl = node.as(FunctionDeclSyntax.self) {
            return functionDecl.genericParameterClause
        }
        return nil
    }

    private static func cases(from enumDecl: EnumDeclSyntax) -> [CaseModel] {
        var models: [CaseModel] = []
        for member in enumDecl.memberBlock.members {
            guard let caseDecl = member.decl.as(EnumCaseDeclSyntax.self) else {
                continue
            }
            for element in caseDecl.elements {
                let caseName = element.name.text
                if let parameterClause = element.parameterClause {
                    let values = parameterClause.parameters.map { parameter in
                        associatedValue(caseName: caseName, parameter: parameter)
                    }
                    models.append(CaseModel(name: caseName, associatedValues: values))
                } else {
                    models.append(CaseModel(name: caseName, associatedValues: nil))
                }
            }
        }
        return models
    }

    private static func associatedValue(caseName: String, parameter: EnumCaseParameterSyntax) -> AssociatedValueModel {
        let firstName = parameter.firstName?.text ?? ""
        let isUnlabeled = firstName.isEmpty || firstName == "_"
        return AssociatedValueModel(
            caseName: caseName,
            callSiteLabel: isUnlabeled ? nil : firstName,
            namingLabel: isUnlabeled ? nil : firstName,
            type: parameter.type
        )
    }

    private static func existingMembers(from enumDecl: EnumDeclSyntax) -> ExistingMembers {
        var existing = ExistingMembers()
        existing.hasCaseIterable = inheritsCaseIterable(enumDecl)

        for member in enumDecl.memberBlock.members {
            if let function = member.decl.as(FunctionDeclSyntax.self),
               function.isStatic,
               function.name.text == "allCases" {
                existing.hasAllCasesFunction = true
            }

            if let variable = member.decl.as(VariableDeclSyntax.self), variable.isStatic {
                for binding in variable.bindings {
                    guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else {
                        continue
                    }
                    if name == "allCases" {
                        existing.hasAllCasesProperty = true
                    }
                }
            }
        }
        return existing
    }

    private static func inheritsCaseIterable(_ enumDecl: EnumDeclSyntax) -> Bool {
        guard let inherited = enumDecl.inheritanceClause?.inheritedTypes else {
            return false
        }
        return inherited.contains { inheritedType in
            let description = inheritedType.type.trimmedDescription
            let last = description.split(separator: ".").last.map(String.init) ?? description
            return last == "CaseIterable"
        }
    }
}

extension DeclModifierListSyntax {
    fileprivate var containsStatic: Bool {
        contains { $0.name.text == "static" }
    }
}

extension FunctionDeclSyntax {
    fileprivate var isStatic: Bool {
        modifiers.containsStatic
    }
}

extension VariableDeclSyntax {
    fileprivate var isStatic: Bool {
        modifiers.containsStatic
    }
}

enum TypeRepresentability {
    /// Standard-library and Foundation types this package conforms, plus
    /// optionals, collections, tuples, closures, metatypes, `Void`, and
    /// generic parameters of the enum and its enclosing types.
    case automatic
    /// Only representable when the caller opts into `.enabled`.
    case custom
    /// Recursive `Self` / same-enum associated values that cannot be
    /// constructed from representative values alone.
    case recursive
}

enum TypeAnalysis {
    static let knownStdlibTypeNames: Set<String> = [
        "String", "Substring", "Character", "StaticString",
        "Bool",
        "Int", "Int8", "Int16", "Int32", "Int64",
        "UInt", "UInt8", "UInt16", "UInt32", "UInt64",
        "Float", "Double", "CGFloat",
        "Duration",
        "UUID", "Date", "Data", "Decimal", "URL",
        "IndexSet", "IndexPath",
        "Array", "Set", "Dictionary", "ContiguousArray", "Optional",
        "Range", "ClosedRange", "Result",
        "Void",
    ]

    static let knownModules: Set<String> = [
        "Swift", "Foundation", "CoreGraphics", "CoreFoundation", "Darwin",
    ]

    static func representability(
        of type: TypeSyntax,
        enumName: String,
        genericParameters: Set<String>
    ) -> TypeRepresentability {
        representability(
            of: stripped(type),
            enumName: enumName,
            genericParameters: genericParameters,
            depth: 0
        )
    }

    static func isAutomaticallyRepresentable(
        _ type: TypeSyntax,
        enumName: String,
        genericParameters: Set<String>
    ) -> Bool {
        representability(of: type, enumName: enumName, genericParameters: genericParameters) == .automatic
    }

    static func stripped(_ type: TypeSyntax) -> TypeSyntax {
        if let attributed = type.as(AttributedTypeSyntax.self) {
            return stripped(attributed.baseType)
        }
        return type
    }

    private static func representability(
        of type: TypeSyntax,
        enumName: String,
        genericParameters: Set<String>,
        depth: Int
    ) -> TypeRepresentability {
        if depth > 16 {
            return .custom
        }

        if let optional = type.as(OptionalTypeSyntax.self) {
            _ = optional
            return .automatic
        }

        if let iuo = type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
            _ = iuo
            return .automatic
        }

        if let array = type.as(ArrayTypeSyntax.self) {
            _ = array
            return .automatic
        }

        if let dictionary = type.as(DictionaryTypeSyntax.self) {
            _ = dictionary
            return .automatic
        }

        if let tuple = type.as(TupleTypeSyntax.self) {
            if tuple.elements.isEmpty {
                return .automatic
            }
            var worst = TypeRepresentability.automatic
            for element in tuple.elements {
                switch representability(
                    of: stripped(element.type),
                    enumName: enumName,
                    genericParameters: genericParameters,
                    depth: depth + 1
                ) {
                case .recursive:
                    return .recursive
                case .custom:
                    worst = .custom
                case .automatic:
                    break
                }
            }
            return worst
        }

        if let function = type.as(FunctionTypeSyntax.self) {
            return functionResultRepresentability(
                function.returnClause.type,
                enumName: enumName,
                genericParameters: genericParameters,
                depth: depth + 1
            )
        }

        if let metatype = type.as(MetatypeTypeSyntax.self) {
            _ = metatype
            return .automatic
        }

        if type.as(SomeOrAnyTypeSyntax.self) != nil {
            return .custom
        }

        if type.as(CompositionTypeSyntax.self) != nil {
            return .custom
        }

        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return identifierRepresentability(
                identifier,
                enumName: enumName,
                genericParameters: genericParameters,
                depth: depth
            )
        }

        if let member = type.as(MemberTypeSyntax.self) {
            return memberRepresentability(
                member,
                enumName: enumName,
                genericParameters: genericParameters,
                depth: depth
            )
        }

        return .custom
    }

    private static func functionResultRepresentability(
        _ returnType: TypeSyntax,
        enumName: String,
        genericParameters: Set<String>,
        depth: Int
    ) -> TypeRepresentability {
        let strippedReturn = stripped(returnType)
        if isVoid(strippedReturn) {
            return .automatic
        }
        return representability(
            of: strippedReturn,
            enumName: enumName,
            genericParameters: genericParameters,
            depth: depth
        )
    }

    private static func identifierRepresentability(
        _ identifier: IdentifierTypeSyntax,
        enumName: String,
        genericParameters: Set<String>,
        depth: Int
    ) -> TypeRepresentability {
        let name = identifier.name.text
        if name == "Self" || name == enumName {
            return .recursive
        }
        if genericParameters.contains(name) {
            return .automatic
        }
        if name == "Optional" || name == "Array" || name == "Set"
            || name == "Dictionary" || name == "ContiguousArray" {
            return .automatic
        }
        if name == "Range" || name == "ClosedRange" {
            return genericArgumentRepresentability(
                identifier.genericArgumentClause,
                argumentIndex: 0,
                enumName: enumName,
                genericParameters: genericParameters,
                depth: depth
            )
        }
        if name == "Result" {
            return genericArgumentRepresentability(
                identifier.genericArgumentClause,
                argumentIndex: 0,
                enumName: enumName,
                genericParameters: genericParameters,
                depth: depth
            )
        }
        if isKnownStdlibName(name) {
            return .automatic
        }
        return .custom
    }

    private static func memberRepresentability(
        _ member: MemberTypeSyntax,
        enumName: String,
        genericParameters: Set<String>,
        depth: Int
    ) -> TypeRepresentability {
        let name = member.name.text
        if name == "Scalar", member.baseType.trimmedDescription.hasSuffix("Unicode") {
            return .automatic
        }
        if isKnownStdlibName(name), let base = member.baseType.as(IdentifierTypeSyntax.self),
           knownModules.contains(base.name.text) {
            if name == "Optional" || name == "Array" || name == "Set"
                || name == "Dictionary" || name == "ContiguousArray" {
                return .automatic
            }
            if name == "Range" || name == "ClosedRange" || name == "Result" {
                return genericArgumentRepresentability(
                    member.genericArgumentClause,
                    argumentIndex: 0,
                    enumName: enumName,
                    genericParameters: genericParameters,
                    depth: depth
                )
            }
            return .automatic
        }
        return .custom
    }

    private static func genericArgumentRepresentability(
        _ clause: GenericArgumentClauseSyntax?,
        argumentIndex: Int,
        enumName: String,
        genericParameters: Set<String>,
        depth: Int
    ) -> TypeRepresentability {
        guard let clause else {
            return .custom
        }
        let arguments = Array(clause.arguments)
        guard arguments.indices.contains(argumentIndex) else {
            return .custom
        }
        return representability(
            of: stripped(typeFromGenericArgument(arguments[argumentIndex])),
            enumName: enumName,
            genericParameters: genericParameters,
            depth: depth + 1
        )
    }

    private static func isKnownStdlibName(_ name: String) -> Bool {
        knownStdlibTypeNames.contains(name)
    }

    static func isVoid(_ type: TypeSyntax) -> Bool {
        if let identifier = type.as(IdentifierTypeSyntax.self), identifier.name.text == "Void" {
            return true
        }
        if let tuple = type.as(TupleTypeSyntax.self), tuple.elements.isEmpty {
            return true
        }
        return false
    }
}

extension TypeAnalysis {
    static func typeFromGenericArgument(_ argument: GenericArgumentSyntax) -> TypeSyntax {
        #if compiler(<6.0)
        return argument.argument
        #else
        var text = argument.trimmedDescription
        while text.last == "," {
            text.removeLast()
        }
        return TypeSyntax(stringLiteral: text)
        #endif
    }
}
