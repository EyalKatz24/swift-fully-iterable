//
//  DiagnosticTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if canImport(SwiftSyntaxMacrosGenericTestSupport)
import SwiftSyntaxMacrosGenericTestSupport
#elseif canImport(SwiftSyntaxMacrosTestSupport)
import SwiftSyntaxMacrosTestSupport
#endif

#if canImport(FullyIterableMacros)
final class DiagnosticTests: XCTestCase {
    func testNotAnEnumOnStruct() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            struct User {
            }
            """,
            expandedSource: """
            struct User {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' can only be attached to an enum",
                    line: 1,
                    column: 1,
                    severity: .error,
                    notes: [
                        NoteSpec(
                            message: "'@FullyIterable' expands members and a 'CaseIterable' conformance for enum types only",
                            line: 1,
                            column: 1
                        )
                    ],
                    fixIts: [
                        FixItSpec(message: "remove '@FullyIterable'")
                    ]
                )
            ],
        )
    }

    func testNotAnEnumOnClass() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            class Service {
            }
            """,
            expandedSource: """
            class Service {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' can only be attached to an enum",
                    line: 1,
                    column: 1,
                    severity: .error,
                    notes: [
                        NoteSpec(
                            message: "'@FullyIterable' expands members and a 'CaseIterable' conformance for enum types only",
                            line: 1,
                            column: 1
                        )
                    ],
                    fixIts: [
                        FixItSpec(message: "remove '@FullyIterable'")
                    ]
                )
            ],
        )
    }

    func testInvalidRepresentativeCasesArgument() {
        assertFullyIterableExpansion(
            """
            @FullyIterable(representativeCases: .sometimes)
            enum Destination {
                case home
            }
            """,
            expandedSource: """
            enum Destination {
                case home
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'representativeCases' must be '.automatic', '.enabled', or '.disabled'",
                    line: 1,
                    column: 1,
                    severity: .error
                )
            ],
        )
    }

    func testCaseIterableWithAssociatedValues() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination: CaseIterable {
                case home
                case profile(UserProfile)
            }
            """,
            expandedSource: """
            enum Destination: CaseIterable {
                case home
                case profile(UserProfile)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(profile: UserProfile) -> [Self] {
                    [
                        .home,
                        .profile(profile)
                    ]
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "this enum declares 'CaseIterable' but has associated values; '@FullyIterable' cannot synthesize 'CaseIterable' unless representative-value conveniences are generated",
                    line: 1,
                    column: 1,
                    severity: .warning,
                    notes: [
                        NoteSpec(
                            message: "use the generated 'allCases(...)' function and pass associated values explicitly",
                            line: 1,
                            column: 1
                        ),
                        NoteSpec(
                            message: "add 'FullyIterableValue' conformances and pass 'representativeCases: .enabled' to generate 'allCases'",
                            line: 1,
                            column: 1
                        )
                    ]
                )
            ],
        )
    }

    func testPreservedAllCasesProperty() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination {
                case home
                case article(id: String)

                static var allCases: [Destination] {
                    [.home]
                }
            }
            """,
            expandedSource: """
            enum Destination {
                case home
                case article(id: String)

                static var allCases: [Destination] {
                    [.home]
                }

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .home,
                        .article(id: articleID)
                    ]
                }
            }

            extension Destination: CaseIterable {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' will not generate 'allCases' because it is already declared",
                    line: 1,
                    column: 1,
                    severity: .warning
                )
            ],
        )
    }

    func testNotAnEnumOnActor() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            actor Service {
            }
            """,
            expandedSource: """
            actor Service {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' can only be attached to an enum",
                    line: 1,
                    column: 1,
                    severity: .error,
                    notes: [
                        NoteSpec(
                            message: "'@FullyIterable' expands members and a 'CaseIterable' conformance for enum types only",
                            line: 1,
                            column: 1
                        )
                    ],
                    fixIts: [
                        FixItSpec(message: "remove '@FullyIterable'")
                    ]
                )
            ],
        )
    }

    func testNotAnEnumOnProtocol() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            protocol Routable {
            }
            """,
            expandedSource: """
            protocol Routable {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' can only be attached to an enum",
                    line: 1,
                    column: 1,
                    severity: .error,
                    notes: [
                        NoteSpec(
                            message: "'@FullyIterable' expands members and a 'CaseIterable' conformance for enum types only",
                            line: 1,
                            column: 1
                        )
                    ],
                    fixIts: [
                        FixItSpec(message: "remove '@FullyIterable'")
                    ]
                )
            ],
        )
    }

    func testEnabledRepresentativeCasesOnRecursiveEnum() {
        assertFullyIterableExpansion(
            """
            @FullyIterable(representativeCases: .enabled)
            indirect enum Tree {
                case leaf
                case node(Tree)
            }
            """,
            expandedSource: """
            indirect enum Tree {
                case leaf
                case node(Tree)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(node: Tree) -> [Self] {
                    [
                        .leaf,
                        .node(node)
                    ]
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' cannot generate 'allCases' for recursive associated values, even when 'representativeCases' is '.enabled'",
                    line: 1,
                    column: 1,
                    severity: .warning
                )
            ],
        )
    }
}
#endif
