//
//  NamingExpansionTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if compiler(>=6.0) && canImport(FullyIterableMacros)
final class NamingExpansionTests: XCTestCase {
    func testUnlabeledUnderscoreUsesCaseName() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case value(_ number: Int)
            }
            """,
            expandedSource: """
            enum Payload {
                case value(_ number: Int)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(value: Int = .allCasesDefaultValue) -> [Self] {
                    [
                        .value(value)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Payload: CaseIterable {
            }
            """
        )
    }

    func testTypeKeywordIsEscaped() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case type(String)
            }
            """,
            expandedSource: """
            enum Payload {
                case type(String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(`type`: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .`type`(`type`)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Payload: CaseIterable {
            }
            """
        )
    }

    func testHttpAndUUIDAcronyms() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Request {
                case fetch(http: String, uuid: UUID)
            }
            """,
            expandedSource: """
            enum Request {
                case fetch(http: String, uuid: UUID)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    fetchHTTP: String = .allCasesDefaultValue,
                    fetchUUID: UUID = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .fetch(http: fetchHTTP, uuid: fetchUUID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Request: CaseIterable {
            }
            """
        )
    }

    func testTripleUnlabeledCollision() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Comparison {
                case compare(Int, Int, Int)
            }
            """,
            expandedSource: """
            enum Comparison {
                case compare(Int, Int, Int)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    compareInt: Int = .allCasesDefaultValue,
                    compareInt2: Int = .allCasesDefaultValue,
                    compareInt3: Int = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .compare(compareInt, compareInt2, compareInt3)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Comparison: CaseIterable {
            }
            """
        )
    }

    func testAddingACaseAtTheEndDoesNotRenameEarlierParameters() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination {
                case profile(UserProfile)
                case article(id: String)
            }
            """,
            expandedSource: """
            enum Destination {
                case profile(UserProfile)
                case article(id: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    profile: UserProfile,
                    articleID: String = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .profile(profile),
                        .article(id: articleID)
                    ]
                }
            }
            """
        )
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination {
                case profile(UserProfile)
                case article(id: String)
                case settings(section: String)
            }
            """,
            expandedSource: """
            enum Destination {
                case profile(UserProfile)
                case article(id: String)
                case settings(section: String)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    profile: UserProfile,
                    articleID: String = .allCasesDefaultValue,
                    settingsSection: String = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .profile(profile),
                        .article(id: articleID),
                        .settings(section: settingsSection)
                    ]
                }
            }
            """
        )
    }
}
#endif
