//
//  ExpansionTests.swift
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
final class ExpansionTests: XCTestCase {
    func testPlainEnumAddsCaseIterable() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Tab {
                case home
                case profile
                case settings
            }
            """,
            expandedSource: """
            enum Tab {
                case home
                case profile
                case settings
            }

            extension Tab: CaseIterable {
            }
            """,
        )
    }

    func testPlainEnumAlreadyCaseIterableGeneratesNothing() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Tab: CaseIterable {
                case home
                case profile
            }
            """,
            expandedSource: """
            enum Tab: CaseIterable {
                case home
                case profile
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' will not add a 'CaseIterable' conformance because this enum already declares one",
                    line: 1,
                    column: 1,
                    severity: .warning,
                    fixIts: [
                        FixItSpec(message: "remove '@FullyIterable'")
                    ]
                )
            ],
        )
    }

    func testAssociatedValuesWithStdlibTypesGenerateConveniences() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum NetworkState {
                case idle
                case loading(progress: Double)
                case failed(message: String)
            }
            """,
            expandedSource: """
            enum NetworkState {
                case idle
                case loading(progress: Double)
                case failed(message: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    loadingProgress: Double = .allCasesDefaultValue,
                    failedMessage: String = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .idle,
                        .loading(progress: loadingProgress),
                        .failed(message: failedMessage)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension NetworkState: CaseIterable {
            }
            """,
        )
    }

    func testCustomAssociatedTypesDoNotGenerateConveniences() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum ScreenState {
                case loading
                case content(Content)
                case failure(message: String)
            }
            """,
            expandedSource: """
            enum ScreenState {
                case loading
                case content(Content)
                case failure(message: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    content: Content,
                    failureMessage: String = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .loading,
                        .content(content),
                        .failure(message: failureMessage)
                    ]
                }
            }
            """,
        )
    }

    func testEnabledRepresentativeCasesForCustomTypes() {
        assertFullyIterableExpansion(
            """
            @FullyIterable(representativeCases: .enabled)
            enum ScreenState {
                case loading
                case content(Content)
                case failure(message: String)
            }
            """,
            expandedSource: """
            enum ScreenState {
                case loading
                case content(Content)
                case failure(message: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    content: Content = .allCasesDefaultValue,
                    failureMessage: String = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .loading,
                        .content(content),
                        .failure(message: failureMessage)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension ScreenState: CaseIterable {
            }
            """,
        )
    }

    func testDisabledRepresentativeCases() {
        assertFullyIterableExpansion(
            """
            @FullyIterable(representativeCases: .disabled)
            enum NetworkState {
                case idle
                case failed(message: String)
            }
            """,
            expandedSource: """
            enum NetworkState {
                case idle
                case failed(message: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(failedMessage: String) -> [Self] {
                    [
                        .idle,
                        .failed(message: failedMessage)
                    ]
                }
            }
            """,
        )
    }

    func testPublicAccessControl() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            public enum Destination {
                case home
                case article(id: String)
            }
            """,
            expandedSource: """
            public enum Destination {
                case home
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                public static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .home,
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                public static var allCases: [Self] {
                    allCases()
                }
            }

            extension Destination: CaseIterable {
            }
            """,
        )
    }

    func testGenericEnumConstrainedExtension() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Box<T> {
                case empty
                case value(T)
            }
            """,
            expandedSource: """
            enum Box<T> {
                case empty
                case value(T)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(value: T) -> [Self] {
                    [
                        .empty,
                        .value(value)
                    ]
                }
            }

            extension Box: CaseIterable where T: FullyIterableValue {
                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases(value: .allCasesDefaultValue)
                }
            }
            """,
        )
    }

    func testPreservesExistingAllCasesFunction() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination {
                case home
                case article(id: String)

                static func allCases(articleID: String) -> [Destination] {
                    [.home, .article(id: articleID)]
                }
            }
            """,
            expandedSource: """
            enum Destination {
                case home
                case article(id: String)

                static func allCases(articleID: String) -> [Destination] {
                    [.home, .article(id: articleID)]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases(articleID: .allCasesDefaultValue)
                }
            }

            extension Destination: CaseIterable {
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@FullyIterable' will not generate 'allCases(...)' because a function named 'allCases' is already declared",
                    line: 1,
                    column: 1,
                    severity: .warning
                )
            ],
        )
    }

    func testKeywordCaseName() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Keyword {
                case `default`(Int)
            }
            """,
            expandedSource: """
            enum Keyword {
                case `default`(Int)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(`default`: Int = .allCasesDefaultValue) -> [Self] {
                    [
                        .`default`(`default`)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Keyword: CaseIterable {
            }
            """,
        )
    }

    func testOptionalAndCollectionAreAutomaticallyRepresentable() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case none
                case items([UserProfile])
                case maybe(UserProfile?)
            }
            """,
            expandedSource: """
            enum Payload {
                case none
                case items([UserProfile])
                case maybe(UserProfile?)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    items: [UserProfile] = .allCasesDefaultValue,
                    maybe: UserProfile? = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .none,
                        .items(items),
                        .maybe(maybe)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Payload: CaseIterable {
            }
            """,
        )
    }

    func testCustomTypeHasNoDefaultArgument() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination {
                case profile(UserProfile)
            }
            """,
            expandedSource: """
            enum Destination {
                case profile(UserProfile)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(profile: UserProfile) -> [Self] {
                    [
                        .profile(profile)
                    ]
                }
            }
            """,
        )
    }

    func testClassAndExistentialHaveNoDefaultArguments() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Reference {
                case object(SampleClass)
                case existential(any AnyObject)
            }
            """,
            expandedSource: """
            enum Reference {
                case object(SampleClass)
                case existential(any AnyObject)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    object: SampleClass,
                    existential: any AnyObject
                ) -> [Self] {
                    [
                        .object(object),
                        .existential(existential)
                    ]
                }
            }
            """,
        )
    }

    func testRecursiveAssociatedValuesHaveNoDefaultArguments() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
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
        )
    }

    func testTupleContainingCustomTypeHasNoDefaultArgument() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case pair((UserProfile, String))
            }
            """,
            expandedSource: """
            enum Payload {
                case pair((UserProfile, String))

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(pair: (UserProfile, String)) -> [Self] {
                    [
                        .pair(pair)
                    ]
                }
            }
            """,
        )
    }
}
#endif
