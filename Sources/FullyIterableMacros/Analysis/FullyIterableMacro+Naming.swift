//
//  FullyIterableMacro+Naming.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import SwiftSyntax

/// Deterministic parameter names for generated `allCases(...)`.
///
/// ## Algorithm
///
/// For each associated value, in source-declaration order:
///
/// 1. If the enclosing case has exactly one associated value **and** that
///    value is unlabeled, the parameter name is the case name
///    (`ready(Temperature)` → `ready`).
/// 2. Otherwise the name is the case name concatenated with a capitalized
///    component:
///    - the external label, when present (`article(id:)` → `articleID`)
///    - otherwise a type-derived name (`comparison(Int, Int)` →
///      `comparisonInt`, `comparisonInt2`)
///
/// Suffix capitalization follows Swift API Design Guidelines and treats
/// common acronyms (`id` → `ID`, `url` → `URL`) as a single unit.
///
/// 3. Duplicate names are resolved left-to-right. The first occurrence is
///    kept. Later collisions first try appending a type-derived suffix when
///    that suffix is not already present, then a numeric suffix starting at
///    `2`.
///
/// 4. Swift keywords and reserved names are escaped with backticks after
///    collision resolution.
///
/// The algorithm never inspects protocol conformances. It is stable for a
/// given source declaration: adding a case at the end cannot rename earlier
/// parameters.
enum ParameterNamer {
    struct NamedParameter {
        var value: AssociatedValueModel
        var name: String
        var escapedName: String
        var defaultExpression: String?
    }

    static func nameParameters(_ values: [AssociatedValueModel]) -> [NamedParameter] {
        let seeds = values.enumerated().map { index, value -> String in
            seedName(for: value, allValues: values, index: index)
        }
        let unique = disambiguate(seeds, values: values)
        return zip(values, unique).map { value, name in
            NamedParameter(
                value: value,
                name: name,
                escapedName: SwiftIdentifiers.escape(name),
                defaultExpression: nil
            )
        }
    }

    private static func seedName(
        for value: AssociatedValueModel,
        allValues: [AssociatedValueModel],
        index: Int
    ) -> String {
        let valuesInCase = allValues.enumerated().compactMap { candidateIndex, candidate in
            candidate.caseName == value.caseName ? (candidateIndex, candidate) : nil
        }
        let isOnlyValueInCase = valuesInCase.count == 1
        if isOnlyValueInCase, value.namingLabel == nil {
            return value.caseName
        }

        let component = value.namingLabel ?? typeDerivedName(value.type)
        return concatenate(value.caseName, suffix: capitalizeForSuffix(component))
    }

    static func typeDerivedName(_ type: TypeSyntax) -> String {
        typeDerivedName(TypeAnalysis.stripped(type), depth: 0)
    }

    private static func typeDerivedName(_ type: TypeSyntax, depth: Int) -> String {
        if depth > 16 {
            return "value"
        }

        if let optional = type.as(OptionalTypeSyntax.self) {
            return typeDerivedName(TypeAnalysis.stripped(optional.wrappedType), depth: depth + 1)
        }
        if let iuo = type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
            return typeDerivedName(TypeAnalysis.stripped(iuo.wrappedType), depth: depth + 1)
        }
        if let array = type.as(ArrayTypeSyntax.self) {
            return concatenate(typeDerivedName(TypeAnalysis.stripped(array.element), depth: depth + 1), suffix: "Array")
        }
        if let dictionary = type.as(DictionaryTypeSyntax.self) {
            let key = typeDerivedName(TypeAnalysis.stripped(dictionary.key), depth: depth + 1)
            let value = typeDerivedName(TypeAnalysis.stripped(dictionary.value), depth: depth + 1)
            return concatenate(concatenate(key, suffix: capitalizeForSuffix(value)), suffix: "Dictionary")
        }
        if let tuple = type.as(TupleTypeSyntax.self) {
            if tuple.elements.isEmpty {
                return "void"
            }
            let parts = tuple.elements.map {
                typeDerivedName(TypeAnalysis.stripped($0.type), depth: depth + 1)
            }
            return parts.dropFirst().reduce(parts[0]) { concatenate($0, suffix: capitalizeForSuffix($1)) }
        }
        if type.as(FunctionTypeSyntax.self) != nil {
            return "closure"
        }
        if let metatype = type.as(MetatypeTypeSyntax.self) {
            return concatenate(
                typeDerivedName(TypeAnalysis.stripped(metatype.baseType), depth: depth + 1),
                suffix: "Type"
            )
        }
        if let someOrAny = type.as(SomeOrAnyTypeSyntax.self) {
            return typeDerivedName(TypeAnalysis.stripped(someOrAny.constraint), depth: depth + 1)
        }
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return identifierDerivedName(identifier, depth: depth)
        }
        if let member = type.as(MemberTypeSyntax.self) {
            return lowerCamelPreservingAcronyms(member.name.text)
        }
        return "value"
    }

    private static func identifierDerivedName(_ identifier: IdentifierTypeSyntax, depth: Int) -> String {
        let name = identifier.name.text
        if name == "Optional", let argument = identifier.genericArgumentClause?.arguments.first {
            return typeDerivedName(TypeAnalysis.typeFromGenericArgument(argument), depth: depth + 1)
        }
        if name == "Array" || name == "ContiguousArray" || name == "Set",
           let argument = identifier.genericArgumentClause?.arguments.first {
            let element = typeDerivedName(TypeAnalysis.typeFromGenericArgument(argument), depth: depth + 1)
            let suffix = name == "Set" ? "Set" : "Array"
            return concatenate(element, suffix: suffix)
        }
        if name == "Dictionary", let clause = identifier.genericArgumentClause {
            let arguments = Array(clause.arguments)
            if arguments.count >= 2 {
                let key = typeDerivedName(TypeAnalysis.typeFromGenericArgument(arguments[0]), depth: depth + 1)
                let value = typeDerivedName(TypeAnalysis.typeFromGenericArgument(arguments[1]), depth: depth + 1)
                return concatenate(concatenate(key, suffix: capitalizeForSuffix(value)), suffix: "Dictionary")
            }
        }
        return lowerCamelPreservingAcronyms(name)
    }

    private static func disambiguate(_ seeds: [String], values: [AssociatedValueModel]) -> [String] {
        var used: Set<String> = []
        var result: [String] = []
        for (seed, value) in zip(seeds, values) {
            var candidate = seed
            if used.contains(candidate) {
                let typeSuffix = capitalizeForSuffix(typeDerivedName(value.type))
                let withType = concatenate(seed, suffix: typeSuffix)
                let alreadyIncludesType = seed.lowercased().hasSuffix(typeSuffix.lowercased())
                if !alreadyIncludesType, !used.contains(withType), withType != seed {
                    candidate = withType
                } else {
                    var number = 2
                    var numbered = seed + String(number)
                    while used.contains(numbered) {
                        number += 1
                        numbered = seed + String(number)
                    }
                    candidate = numbered
                }
            }
            used.insert(candidate)
            result.append(candidate)
        }
        return result
    }

    static func concatenate(_ base: String, suffix: String) -> String {
        if suffix.isEmpty {
            return base
        }
        if base.isEmpty {
            return lowerCamelPreservingAcronyms(suffix)
        }
        return base + suffix
    }

    static func capitalizeForSuffix(_ component: String) -> String {
        let trimmed = trimmedWhitespace(component)
        guard let first = trimmed.first else {
            return ""
        }
        if let acronym = acronymForm(trimmed) {
            return acronym
        }
        if trimmed.allSatisfy(\.isUppercase) {
            return trimmed
        }
        return first.uppercased() + trimmed.dropFirst()
    }

    static func lowerCamelPreservingAcronyms(_ identifier: String) -> String {
        let trimmed = trimmedWhitespace(identifier)
        guard let first = trimmed.first else {
            return "value"
        }
        if let acronym = acronymForm(trimmed) {
            return acronym.lowercased()
        }
        if trimmed.allSatisfy(\.isUppercase) {
            return trimmed.lowercased()
        }
        return first.lowercased() + trimmed.dropFirst()
    }

    private static func trimmedWhitespace(_ text: String) -> String {
        String(
            text.drop(while: \.isWhitespace)
                .reversed()
                .drop(while: \.isWhitespace)
                .reversed()
        )
    }

    private static let acronyms: [String: String] = [
        "id": "ID",
        "url": "URL",
        "uuid": "UUID",
        "http": "HTTP",
        "https": "HTTPS",
        "api": "API",
        "html": "HTML",
        "json": "JSON",
        "xml": "XML",
        "sql": "SQL",
        "utf": "UTF",
        "ascii": "ASCII",
        "ui": "UI",
        "cg": "CG",
        "ns": "NS",
    ]

    private static func acronymForm(_ component: String) -> String? {
        acronyms[component.lowercased()]
    }
}

enum SwiftIdentifiers {
    static let keywords: Set<String> = [
        "associatedtype", "class", "deinit", "enum", "extension", "fileprivate",
        "func", "import", "init", "inout", "internal", "let", "open", "operator",
        "private", "precedencegroup", "protocol", "public", "rethrows", "static",
        "struct", "subscript", "typealias", "var", "break", "case", "catch",
        "continue", "default", "defer", "do", "else", "fallthrough", "for",
        "guard", "if", "in", "repeat", "return", "throw", "switch", "where",
        "while", "as", "any", "false", "is", "nil", "self", "Self", "super",
        "throws", "true", "try", "async", "await", "borrow", "consuming",
        "nonisolated", "isolated", "package", "some", "Type", "Protocol",
        "actor", "macro", "each", "repeat", "type",
    ]

    static func escape(_ name: String) -> String {
        if keywords.contains(name) {
            return "`\(name)`"
        }
        return name
    }

    static func escapeCaseName(_ name: String) -> String {
        escape(name)
    }
}
