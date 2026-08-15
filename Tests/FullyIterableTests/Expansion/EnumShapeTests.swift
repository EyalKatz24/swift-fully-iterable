//
//  EnumShapeTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if compiler(>=6.0) && canImport(FullyIterableMacros)
final class EnumShapeTests: XCTestCase {
    func testRawValueEnumAddsCaseIterable() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Tab: String {
                case home
                case profile
            }
            """,
            expandedSource: """
            enum Tab: String {
                case home
                case profile
            }

            extension Tab: CaseIterable {
            }
            """
        )
    }

    func testIgnoresNonCaseMembers() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Tab {
                case home
                case article(id: String)

                var title: String { "Home" }
                func log() {}
                struct Nested {}
            }
            """,
            expandedSource: """
            enum Tab {
                case home
                case article(id: String)

                var title: String { "Home" }
                func log() {}
                struct Nested {}

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .home,
                        .article(id: articleID)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Tab: CaseIterable {
            }
            """
        )
    }

    func testSendableEnumWithAssociatedValues() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Destination: Sendable {
                case article(id: String)
            }
            """,
            expandedSource: """
            enum Destination: Sendable {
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
}
#endif
