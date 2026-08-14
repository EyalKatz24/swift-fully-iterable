//
//  FullyIterableMacro+MemberMacro.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

extension FullyIterableMacro: MemberMacro {
    /// Swift 5.10's compiler calls this older entry point. The default
    /// implementation throws, which would drop every generated member.
    static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        try expansion(of: node, providingMembersOf: declaration, conformingTo: [], in: context)
    }

    static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        _ = protocols
        guard let enumDecl = declaration.as(EnumDeclSyntax.self) else {
            context.diagnoseNotAnEnum(attribute: node, declaration: declaration)
            return []
        }

        let policy: RepresentativeCasesPolicy
        switch EnumAnalysis.policy(from: node) {
        case let .success(value):
            policy = value
        case let .failure(diagnostic):
            context.diagnose(diagnostic, at: node)
            return []
        }

        let model = EnumAnalysis.parse(enumDecl, lexicalContext: Self.lexicalContext(from: context))
        let plan = ExpansionPlanner.plan(for: model, policy: policy)
        diagnoseCollisionsAndNotes(plan: plan, attribute: node, enumDecl: enumDecl, in: context)

        var members: [DeclSyntax] = []

        if plan.generateFunction {
            members.append(
                FullyIterableCodegen.allCasesFunction(
                    model: plan.model,
                    parameters: plan.parameters
                )
            )
        }

        if plan.conveniencePlacement == .members,
           ExpansionPlanner.shouldEmitConvenience(existing: plan.model.existing) {
            members.append(
                FullyIterableCodegen.representativeProperty(
                    model: plan.model,
                    parameters: plan.parameters,
                    preferEmptyCall: plan.functionHasAllDefaults
                )
            )
        }

        return members.map { member in
            FullyIterableCodegen.indentedAsTypeMember(member, of: enumDecl)
        }
    }

    static func diagnoseCollisionsAndNotes(
        plan: ExpansionPlan,
        attribute: AttributeSyntax,
        enumDecl: EnumDeclSyntax,
        in context: some MacroExpansionContext
    ) {
        let existing = plan.model.existing

        if existing.hasAllCasesProperty, plan.model.hasAnyParameterClause {
            context.diagnose(.preservedAllCasesProperty, at: attribute)
        }
        if existing.hasAllCasesFunction, plan.model.hasAnyParameterClause {
            context.diagnose(.preservedAllCasesFunction, at: attribute)
        }
        if existing.hasCaseIterable, !plan.model.hasAnyParameterClause {
            context.diagnose(
                .redundantCaseIterable,
                at: attribute,
                fixIts: [removeAttributeFixIt(attribute)]
            )
        }
        if existing.hasCaseIterable, plan.model.hasAnyParameterClause, !plan.generatesConveniences {
            context.diagnose(
                .caseIterableWithAssociatedValues,
                at: attribute,
                notes: [
                    Note(node: Syntax(enumDecl), message: FullyIterableNote.useExplicitAllCases),
                    Note(node: Syntax(enumDecl), message: FullyIterableNote.enableRepresentativeCases),
                ]
            )
        }
        if plan.policy == .enabled, plan.hasRecursiveAssociatedTypes {
            context.diagnose(.enabledRepresentativeCasesNote, at: attribute)
        }
    }
}

extension FullyIterableMacro {
    /// Enclosing types and functions. Empty on Swift 5.10, which does not
    /// populate this. Parent syntax still covers expansion tests.
    static func lexicalContext(from context: some MacroExpansionContext) -> [Syntax] {
        #if compiler(>=6.0)
        return context.lexicalContext
        #else
        return []
        #endif
    }

    static func removeAttributeFixIt(_ attribute: AttributeSyntax) -> FixIt {
        FixIt(
            message: FullyIterableFixIt.removeAttribute,
            changes: [
                .replace(
                    oldNode: Syntax(attribute),
                    newNode: Syntax(
                        TokenSyntax(
                            .unknown(""),
                            leadingTrivia: attribute.leadingTrivia,
                            trailingTrivia: Trivia(),
                            presence: .missing
                        )
                    )
                )
            ]
        )
    }
}
