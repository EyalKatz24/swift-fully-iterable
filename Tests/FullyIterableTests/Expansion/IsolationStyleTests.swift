//
//  IsolationStyleTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if canImport(FullyIterableMacros)
@testable import FullyIterableMacros

/// These tests call both isolation styles on every compiler so Swift 5.10 and
/// Swift 6.2+ codegen stays covered without a second toolchain.
final class IsolationStyleTests: XCTestCase {
    func testSwift510Through61UsesIsolatedExtension() {
        XCTAssertEqual(
            FullyIterableCodegen.extensionIsolationPrefix(isolationAttribute: "@MainActor", style: .isolatedExtension),
            "@MainActor\n"
        )
        XCTAssertEqual(
            FullyIterableCodegen.isolatedConformance(
                isolationAttribute: "@MainActor",
                includeCaseIterable: true,
                style: .isolatedExtension
            ),
            ": CaseIterable"
        )
    }

    func testSwift62AndLaterUsesIsolatedProtocol() {
        XCTAssertEqual(
            FullyIterableCodegen.extensionIsolationPrefix(isolationAttribute: "@MainActor", style: .isolatedProtocol),
            ""
        )
        XCTAssertEqual(
            FullyIterableCodegen.isolatedConformance(
                isolationAttribute: "@MainActor",
                includeCaseIterable: true,
                style: .isolatedProtocol
            ),
            ": @MainActor CaseIterable"
        )
    }

    func testCustomGlobalActorFollowsTheSameSplit() {
        XCTAssertEqual(
            FullyIterableCodegen.extensionIsolationPrefix(isolationAttribute: "@TestActor", style: .isolatedExtension),
            "@TestActor\n"
        )
        XCTAssertEqual(
            FullyIterableCodegen.isolatedConformance(
                isolationAttribute: "@TestActor",
                includeCaseIterable: true,
                style: .isolatedProtocol
            ),
            ": @TestActor CaseIterable"
        )
    }

    func testNoIsolationAttributeEmitsAPlainConformance() {
        XCTAssertEqual(
            FullyIterableCodegen.extensionIsolationPrefix(isolationAttribute: nil, style: .isolatedExtension),
            ""
        )
        XCTAssertEqual(
            FullyIterableCodegen.extensionIsolationPrefix(isolationAttribute: nil, style: .isolatedProtocol),
            ""
        )
        XCTAssertEqual(
            FullyIterableCodegen.isolatedConformance(
                isolationAttribute: nil,
                includeCaseIterable: true,
                style: .isolatedProtocol
            ),
            ": CaseIterable"
        )
        XCTAssertEqual(
            FullyIterableCodegen.isolatedConformance(
                isolationAttribute: "@MainActor",
                includeCaseIterable: false,
                style: .isolatedProtocol
            ),
            ""
        )
    }

    func testCurrentStyleMatchesThisCompiler() {
        #if compiler(>=6.2)
        XCTAssertEqual(IsolationConformanceStyle.current, .isolatedProtocol)
        #else
        XCTAssertEqual(IsolationConformanceStyle.current, .isolatedExtension)
        #endif
    }
}
#endif
