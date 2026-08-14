//
//  ConcurrencyTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import FullyIterable
import XCTest

final class ConcurrencyTests: XCTestCase {
    func testRepresentativeValuesAreSafeToReadFromManyTasks() async {
        let values = await withTaskGroup(of: [NetworkStateFixture].self) { group in
            for _ in 0..<32 {
                group.addTask {
                    NetworkStateFixture.allCases
                }
            }
            var collected: [[NetworkStateFixture]] = []
            for await value in group {
                collected.append(value)
            }
            return collected
        }

        XCTAssertEqual(values.count, 32)
        for value in values {
            XCTAssertEqual(value, NetworkStateFixture.allCases)
        }
    }

    func testExplicitFunctionIsDeterministicAcrossTasks() async {
        let values = await withTaskGroup(of: [ScreenStateFixture].self) { group in
            for _ in 0..<16 {
                group.addTask {
                    ScreenStateFixture.allCases(
                        content: ContentFixture(title: "Hello"),
                        failureMessage: "Unavailable"
                    )
                }
            }
            var collected: [[ScreenStateFixture]] = []
            for await value in group {
                collected.append(value)
            }
            return collected
        }

        let expected = ScreenStateFixture.allCases(
            content: ContentFixture(title: "Hello"),
            failureMessage: "Unavailable"
        )
        for value in values {
            XCTAssertEqual(value, expected)
        }
    }
}
