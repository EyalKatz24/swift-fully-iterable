//
//  AccessControlTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if compiler(>=6.0) && canImport(FullyIterableMacros)
final class AccessControlTests: XCTestCase {
    func testPackageEnum() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            package enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            package enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                package static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                package static var allCases: [Self] {
                    allCases()
                }
            }

            extension Destination: CaseIterable {
            }
            """
        )
    }

    func testPrivateEnum() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            private enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            private enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                private static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                private static var allCases: [Self] {
                    allCases()
                }
            }

            extension Destination: CaseIterable {
            }
            """
        )
    }

    func testFileprivateEnum() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            fileprivate enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            fileprivate enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                fileprivate static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                fileprivate static var allCases: [Self] {
                    allCases()
                }
            }

            extension Destination: CaseIterable {
            }
            """
        )
    }

    func testInternalEnumOmitsAccessModifier() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            internal enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            internal enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Destination: CaseIterable {
            }
            """
        )
    }

    func testMainActorEnumIsolatesCaseIterable() {
        #if compiler(>=6.2)
        let caseIterableExtension = """
            extension Destination: @MainActor CaseIterable {
            }
            """
        #else
        let caseIterableExtension = """
            @MainActor
            extension Destination: CaseIterable {
            }
            """
        #endif
        assertFullyIterableExpansion(
            """
            @MainActor
            @FullyIterable
            enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            @MainActor
            enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            \(caseIterableExtension)
            """
        )
    }

    func testFullyIterableBeforeMainActorStillIsolates() {
        #if compiler(>=6.2)
        let caseIterableExtension = """
            extension Destination: @MainActor CaseIterable {
            }
            """
        #else
        let caseIterableExtension = """
            @MainActor
            extension Destination: CaseIterable {
            }
            """
        #endif
        assertFullyIterableExpansion(
            """
            @FullyIterable
            @MainActor
            enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            @MainActor
            enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            \(caseIterableExtension)
            """
        )
    }

    func testSwiftQualifiedMainActorIsolatesCaseIterable() {
        #if compiler(>=6.2)
        let caseIterableExtension = """
            extension Destination: @MainActor CaseIterable {
            }
            """
        #else
        let caseIterableExtension = """
            @MainActor
            extension Destination: CaseIterable {
            }
            """
        #endif
        assertFullyIterableExpansion(
            """
            @Swift.MainActor
            @FullyIterable
            enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            @Swift.MainActor
            enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            \(caseIterableExtension)
            """
        )
    }

    func testFrozenPublicEnum() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            @frozen public enum Destination {
                case article(id: String)
            }
            """,
            expandedSource: """
            @frozen public enum Destination {
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                public static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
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
            """
        )
    }
}
#endif
