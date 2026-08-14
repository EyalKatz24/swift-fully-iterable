//
//  FullyIterableMacro+ExtensionMacro.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftSyntax
import SwiftSyntaxMacros

extension FullyIterableMacro: ExtensionMacro {
    static func expansion(
        of node: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [ExtensionDeclSyntax] {
        guard let enumDecl = declaration.as(EnumDeclSyntax.self) else {
            return []
        }

        let policy: RepresentativeCasesPolicy
        switch EnumAnalysis.policy(from: node) {
        case let .success(value):
            policy = value
        case .failure:
            return []
        }

        let model = EnumAnalysis.parse(enumDecl, lexicalContext: Self.lexicalContext(from: context))
        let plan = ExpansionPlanner.plan(for: model, policy: policy)
        let wantsCaseIterable = protocols.contains { protocolType in
            let description = protocolType.trimmedDescription
            let last = description.split(separator: ".").last.map(String.init) ?? description
            return last == "CaseIterable"
        } || plan.includeCaseIterableConformance

        switch plan.conveniencePlacement {
        case .constrainedExtension:
            let emitConvenience = ExpansionPlanner.shouldEmitConvenience(existing: plan.model.existing)
            guard emitConvenience || (wantsCaseIterable && plan.includeCaseIterableConformance) else {
                return []
            }
            return [
                try FullyIterableCodegen.constrainedConvenienceExtension(
                    type: type,
                    model: plan.model,
                    parameters: plan.parameters,
                    constraints: plan.constraints,
                    includeCaseIterable: plan.includeCaseIterableConformance && wantsCaseIterable,
                    preferEmptyCall: plan.functionHasAllDefaults
                )
            ]

        case .members, .none:
            guard plan.includeCaseIterableConformance, wantsCaseIterable else {
                return []
            }
            return [try FullyIterableCodegen.caseIterableExtension(type: type, model: plan.model)]
        }
    }
}
