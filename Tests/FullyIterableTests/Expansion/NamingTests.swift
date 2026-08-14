//
//  NamingTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import SwiftSyntax
import XCTest

#if canImport(FullyIterableMacros)
@testable import FullyIterableMacros

final class NamingTests: XCTestCase {
    func testSingleUnlabeledUsesCaseName() {
        let names = names(
            ("profile", nil, "UserProfile"),
            ("article", "id", "ArticleID"),
            ("settings", "section", "SettingsSection"),
            ("error", "message", "String"),
            ("error", "retryCount", "Int")
        )
        XCTAssertEqual(names, [
            "profile",
            "articleID",
            "settingsSection",
            "errorMessage",
            "errorRetryCount",
        ])
    }

    func testCollisionExamples() {
        let names = names(
            ("user", nil, "User"),
            ("userID", nil, "User.ID"),
            ("details", "user", "User"),
            ("details", "id", "User.ID"),
            ("comparison", nil, "Int"),
            ("comparison", nil, "Int"),
            ("values", "value", "Int"),
            ("values", "value2", "Int")
        )
        XCTAssertEqual(names, [
            "user",
            "userID",
            "detailsUser",
            "detailsID",
            "comparisonInt",
            "comparisonInt2",
            "valuesValue",
            "valuesValue2",
        ])
    }

    func testKeywordEscaping() {
        XCTAssertEqual(SwiftIdentifiers.escape("default"), "`default`")
        XCTAssertEqual(SwiftIdentifiers.escape("profile"), "profile")
        XCTAssertEqual(ParameterNamer.capitalizeForSuffix("id"), "ID")
        XCTAssertEqual(ParameterNamer.capitalizeForSuffix("url"), "URL")
        XCTAssertEqual(ParameterNamer.capitalizeForSuffix("message"), "Message")
        XCTAssertEqual(ParameterNamer.capitalizeForSuffix("uuid"), "UUID")
        XCTAssertEqual(ParameterNamer.capitalizeForSuffix("http"), "HTTP")
        XCTAssertEqual(ParameterNamer.capitalizeForSuffix("https"), "HTTPS")
        XCTAssertEqual(ParameterNamer.lowerCamelPreservingAcronyms("UserProfile"), "userProfile")
        XCTAssertEqual(ParameterNamer.lowerCamelPreservingAcronyms("ID"), "id")
        XCTAssertEqual(SwiftIdentifiers.escape("type"), "`type`")
    }

    func testTripleCollisionUsesNumericSuffix() {
        let names = names(
            ("compare", nil, "Int"),
            ("compare", nil, "Int"),
            ("compare", nil, "Int")
        )
        XCTAssertEqual(names, [
            "compareInt",
            "compareInt2",
            "compareInt3",
        ])
    }

    func testAddingAValueAtTheEndDoesNotRenameEarlierParameters() {
        let original = names(
            ("profile", nil, "UserProfile"),
            ("article", "id", "String")
        )
        let extended = names(
            ("profile", nil, "UserProfile"),
            ("article", "id", "String"),
            ("settings", "section", "String")
        )
        XCTAssertEqual(original, ["profile", "articleID"])
        XCTAssertEqual(Array(extended.prefix(2)), original)
        XCTAssertEqual(extended, ["profile", "articleID", "settingsSection"])
    }

    func testUnlabeledUnderscoreIsTreatedAsUnlabeled() {
        let names = names(
            ("value", nil, "Int")
        )
        XCTAssertEqual(names, ["value"])
    }

    private func names(_ items: (String, String?, String)...) -> [String] {
        let values = items.map { item in
            AssociatedValueModel(
                caseName: item.0,
                callSiteLabel: item.1,
                namingLabel: item.1,
                type: typeSyntax(item.2)
            )
        }
        return ParameterNamer.nameParameters(values).map(\.name)
    }

    private func typeSyntax(_ description: String) -> TypeSyntax {
        let parts = description.split(separator: ".").map(String.init)
        if parts.count == 2 {
            return TypeSyntax(
                MemberTypeSyntax(
                    baseType: IdentifierTypeSyntax(name: .identifier(parts[0])),
                    name: .identifier(parts[1])
                )
            )
        }
        return TypeSyntax(IdentifierTypeSyntax(name: .identifier(description)))
    }
}
#endif
