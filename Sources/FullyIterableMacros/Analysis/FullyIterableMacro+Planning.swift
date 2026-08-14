//
//  FullyIterableMacro+Planning.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftSyntax

enum ConveniencePlacement: Equatable {
    case none
    case members
    case constrainedExtension
}

struct ExpansionPlan {
    var model: EnumModel
    var policy: RepresentativeCasesPolicy
    var parameters: [ParameterNamer.NamedParameter]
    var generateFunction: Bool
    var conveniencePlacement: ConveniencePlacement
    var constraints: [String]
    var includeCaseIterableConformance: Bool
    var hasCustomAssociatedTypes: Bool
    var hasRecursiveAssociatedTypes: Bool

    var generatesConveniences: Bool {
        conveniencePlacement != .none
    }

    /// True when this expansion emits `allCases(...)` with a default for every
    /// parameter, so the `allCases` property can call `allCases()`.
    var functionHasAllDefaults: Bool {
        generateFunction && parameters.allSatisfy { $0.defaultExpression != nil }
    }
}

enum ExpansionPlanner {
    static func plan(for model: EnumModel, policy: RepresentativeCasesPolicy) -> ExpansionPlan {
        let genericParameters = model.genericParameterNameSet
        var parameters = ParameterNamer.nameParameters(model.associatedValues)
        parameters = parameters.map { parameter in
            var parameter = parameter
            parameter.defaultExpression = defaultExpression(
                for: parameter.value.type,
                policy: policy,
                enumName: model.name,
                genericParameters: genericParameters
            )
            return parameter
        }

        let representabilities = model.associatedValues.map {
            TypeAnalysis.representability(
                of: $0.type,
                enumName: model.name,
                genericParameters: genericParameters
            )
        }
        let hasCustom = representabilities.contains(.custom)
        let hasRecursive = representabilities.contains(.recursive)

        let wantsConveniences: Bool
        switch policy {
        case .disabled:
            wantsConveniences = false
        case .enabled:
            wantsConveniences = model.hasAnyParameterClause && !hasRecursive
        case .automatic:
            wantsConveniences = model.hasAnyParameterClause && !hasCustom && !hasRecursive
        }

        let constraints = uniqueConstraints(
            for: model.associatedValues,
            genericParameters: genericParameters
        )

        let placement: ConveniencePlacement
        if !wantsConveniences {
            placement = .none
        } else if !constraints.isEmpty {
            placement = .constrainedExtension
        } else {
            placement = .members
        }

        let generateFunction = model.hasAnyParameterClause && !model.existing.hasAllCasesFunction

        let includeCaseIterable: Bool
        if !model.hasAnyParameterClause {
            includeCaseIterable = !model.existing.hasCaseIterable
        } else if placement == .none {
            includeCaseIterable = false
        } else {
            includeCaseIterable = !model.existing.hasCaseIterable
        }

        return ExpansionPlan(
            model: model,
            policy: policy,
            parameters: parameters,
            generateFunction: generateFunction,
            conveniencePlacement: placement,
            constraints: constraints,
            includeCaseIterableConformance: includeCaseIterable,
            hasCustomAssociatedTypes: hasCustom,
            hasRecursiveAssociatedTypes: hasRecursive
        )
    }

    static func shouldEmitConvenience(existing: ExistingMembers) -> Bool {
        !existing.hasAllCasesProperty
    }

    /// A default argument is only safe on the member function when it type-checks
    /// without extra generic constraints. Generic associated values — including
    /// parameters captured from an enclosing type — stay required so
    /// `Box<Unconforming>.allCases(value:)` and `Wrapper<Unconforming>.Kind.allCases(value:)`
    /// remain valid.
    ///
    /// Macros cannot see protocol conformances. Unknown nominal types are treated
    /// as **not** `FullyIterableValue` unless `representativeCases: .enabled`.
    /// Collections and optionals *do* conform unconditionally, so they still get
    /// a default (`[]`, `[:]`, or `nil`).
    static func defaultExpression(
        for type: TypeSyntax,
        policy: RepresentativeCasesPolicy,
        enumName: String,
        genericParameters: Set<String>
    ) -> String? {
        switch policy {
        case .disabled:
            return nil
        case .automatic, .enabled:
            break
        }

        switch TypeAnalysis.representability(
            of: type,
            enumName: enumName,
            genericParameters: genericParameters
        ) {
        case .recursive:
            return nil
        case .custom:
            guard policy == .enabled else {
                return nil
            }
        case .automatic:
            break
        }

        if !constraintSubjects(
            in: TypeAnalysis.stripped(type),
            genericParameters: genericParameters
        ).isEmpty {
            return nil
        }

        return FullyIterableCodegen.representativeExpression(for: type)
    }

    private static func uniqueConstraints(for values: [AssociatedValueModel], genericParameters: Set<String>) -> [String] {
        var seen: Set<String> = []
        var result: [String] = []
        for value in values {
            for subject in constraintSubjects(in: TypeAnalysis.stripped(value.type), genericParameters: genericParameters) {
                if seen.insert(subject).inserted {
                    result.append(subject)
                }
            }
        }
        return result
    }

    /// Generic parameters that the generated leading-dot representative
    /// expression actually needs to conform to `FullyIterableValue`.
    private static func constraintSubjects(in type: TypeSyntax, genericParameters: Set<String>) -> [String] {
        if TypeAnalysis.isVoid(type) {
            return []
        }
        if let tuple = type.as(TupleTypeSyntax.self) {
            return tuple.elements.flatMap {
                constraintSubjects(in: TypeAnalysis.stripped($0.type), genericParameters: genericParameters)
            }
        }
        if let function = type.as(FunctionTypeSyntax.self) {
            return constraintSubjects(
                in: TypeAnalysis.stripped(function.returnClause.type),
                genericParameters: genericParameters
            )
        }
        if type.as(MetatypeTypeSyntax.self) != nil {
            return []
        }
        if type.as(OptionalTypeSyntax.self) != nil
            || type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) != nil
            || type.as(ArrayTypeSyntax.self) != nil
            || type.as(DictionaryTypeSyntax.self) != nil {
            return []
        }
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            let name = identifier.name.text
            if genericParameters.contains(name) {
                return [name]
            }
            if name == "Optional" || name == "Array" || name == "Set"
                || name == "Dictionary" || name == "ContiguousArray" {
                return []
            }
            if name == "Range" || name == "ClosedRange" || name == "Result",
               let first = identifier.genericArgumentClause?.arguments.first {
                return constraintSubjects(
                    in: TypeAnalysis.stripped(TypeAnalysis.typeFromGenericArgument(first)),
                    genericParameters: genericParameters
                )
            }
            return []
        }
        if let member = type.as(MemberTypeSyntax.self) {
            if let base = member.baseType.as(IdentifierTypeSyntax.self),
               genericParameters.contains(base.name.text) {
                return [member.trimmedDescription]
            }
            return []
        }
        return []
    }
}
