//
//  GenericAndRecursiveTests.swift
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
final class GenericAndRecursiveTests: XCTestCase {
    func testTwoGenericParameters() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Pair<A, B> {
                case both(A, B)
            }
            """,
            expandedSource: """
            enum Pair<A, B> {
                case both(A, B)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    bothA: A,
                    bothB: B
                ) -> [Self] {
                    [
                        .both(bothA, bothB)
                    ]
                }
            }

            extension Pair: CaseIterable where A: FullyIterableValue, B: FullyIterableValue {
                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases(bothA: .allCasesDefaultValue, bothB: .allCasesDefaultValue)
                }
            }
            """
        )
    }

    func testMixedGenericAndStdlibParameter() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Box<T> {
                case value(T)
                case tag(String)
            }
            """,
            expandedSource: """
            enum Box<T> {
                case value(T)
                case tag(String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    value: T,
                    tag: String = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .value(value),
                        .tag(tag)
                    ]
                }
            }

            extension Box: CaseIterable where T: FullyIterableValue {
                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases(value: .allCasesDefaultValue, tag: .allCasesDefaultValue)
                }
            }
            """
        )
    }

    func testEnabledDoesNotGenerateAllCasesForRecursiveAssociatedValues() {
        assertFullyIterableExpansion(
            """
            @FullyIterable(representativeCases: .enabled)
            indirect enum Tree {
                case leaf(Int)
                case node(Tree, Tree)
            }
            """,
            expandedSource: """
            indirect enum Tree {
                case leaf(Int)
                case node(Tree, Tree)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    leaf: Int = .allCasesDefaultValue,
                    nodeTree: Tree,
                    nodeTree2: Tree
                ) -> [Self] {
                    [
                        .leaf(leaf),
                        .node(nodeTree, nodeTree2)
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
            ]
        )
    }

    func testNestedEnumCapturesEnclosingGenericParameter() {
        assertFullyIterableExpansion(
            """
            struct Wrapper<T> {
                @FullyIterable
                enum Kind {
                    case value(T)
                    case tag(String)
                }
            }
            """,
            expandedSource: nestedKindExpandedSource
        )
    }

    func testEnabledNestedEnumDoesNotUnconstrainEnclosingGeneric() {
        assertFullyIterableExpansion(
            """
            struct Wrapper<T> {
                @FullyIterable(representativeCases: .enabled)
                enum Kind {
                    case value(T)
                }
            }
            """,
            expandedSource: nestedEnabledKindExpandedSource
        )
    }

    func testNestedEnumWithOwnAndEnclosingGenerics() {
        assertFullyIterableExpansion(
            """
            struct Wrapper<T> {
                @FullyIterable
                enum Kind<U> {
                    case pair(T, U)
                }
            }
            """,
            expandedSource: nestedKindWithOwnGenericExpandedSource
        )
    }

    func testIndirectCaseIsTreatedAsRecursive() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Tree {
                case leaf(Int)
                indirect case node(Tree, Tree)
            }
            """,
            expandedSource: """
            enum Tree {
                case leaf(Int)
                indirect case node(Tree, Tree)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    leaf: Int = .allCasesDefaultValue,
                    nodeTree: Tree,
                    nodeTree2: Tree
                ) -> [Self] {
                    [
                        .leaf(leaf),
                        .node(nodeTree, nodeTree2)
                    ]
                }
            }
            """
        )
    }
}

#if compiler(>=6.0)
private let nestedKindExpandedSource = """
struct Wrapper<T> {
    enum Kind {
        case value(T)
        case tag(String)

            /// Returns one instance of every case, using the provided associated values.
            static func allCases(
                value: T,
                tag: String = .allCasesDefaultValue
            ) -> [Self] {
                [
                    .value(value),
                    .tag(tag)
                ]
            }
    }
}

extension Wrapper.Kind: CaseIterable where T: FullyIterableValue {
    /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
    static var allCases: [Self] {
        allCases(value: .allCasesDefaultValue, tag: .allCasesDefaultValue)
    }
}
"""

private let nestedEnabledKindExpandedSource = """
struct Wrapper<T> {
    enum Kind {
        case value(T)

            /// Returns one instance of every case, using the provided associated values.
            static func allCases(value: T) -> [Self] {
                [
                    .value(value)
                ]
            }
    }
}

extension Wrapper.Kind: CaseIterable where T: FullyIterableValue {
    /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
    static var allCases: [Self] {
        allCases(value: .allCasesDefaultValue)
    }
}
"""

private let nestedKindWithOwnGenericExpandedSource = """
struct Wrapper<T> {
    enum Kind<U> {
        case pair(T, U)

            /// Returns one instance of every case, using the provided associated values.
            static func allCases(
                pairT: T,
                pairU: U
            ) -> [Self] {
                [
                    .pair(pairT, pairU)
                ]
            }
    }
}

extension Wrapper.Kind: CaseIterable where T: FullyIterableValue, U: FullyIterableValue {
    /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
    static var allCases: [Self] {
        allCases(pairT: .allCasesDefaultValue, pairU: .allCasesDefaultValue)
    }
}
"""
#else
private let nestedKindExpandedSource = """
struct Wrapper<T> {
    enum Kind {
        case value(T)
        case tag(String)

        /// Returns one instance of every case, using the provided associated values.
        static func allCases(
            value: T,
            tag: String = .allCasesDefaultValue
        ) -> [Self] {
            [
                .value(value),
                .tag(tag)
            ]
        }
    }
}

extension Wrapper.Kind: CaseIterable where T: FullyIterableValue {
    /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
    static var allCases: [Self] {
        allCases(value: .allCasesDefaultValue, tag: .allCasesDefaultValue)
    }
}
"""

private let nestedEnabledKindExpandedSource = """
struct Wrapper<T> {
    enum Kind {
        case value(T)

        /// Returns one instance of every case, using the provided associated values.
        static func allCases(value: T) -> [Self] {
            [
                .value(value)
            ]
        }
    }
}

extension Wrapper.Kind: CaseIterable where T: FullyIterableValue {
    /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
    static var allCases: [Self] {
        allCases(value: .allCasesDefaultValue)
    }
}
"""

private let nestedKindWithOwnGenericExpandedSource = """
struct Wrapper<T> {
    enum Kind<U> {
        case pair(T, U)

        /// Returns one instance of every case, using the provided associated values.
        static func allCases(
            pairT: T,
            pairU: U
        ) -> [Self] {
            [
                .pair(pairT, pairU)
            ]
        }
    }
}

extension Wrapper.Kind: CaseIterable where T: FullyIterableValue, U: FullyIterableValue {
    /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
    static var allCases: [Self] {
        allCases(pairT: .allCasesDefaultValue, pairU: .allCasesDefaultValue)
    }
}
"""
#endif
#endif
