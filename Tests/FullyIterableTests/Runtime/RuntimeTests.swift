//
//  RuntimeTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import FullyIterable
import XCTest
#if canImport(CoreGraphics)
import CoreGraphics
#endif

final class RuntimeTests: XCTestCase {
    func testPlainEnumCaseIterable() {
        XCTAssertEqual(TabFixture.allCases, [.home, .profile, .settings])
    }

    func testStdlibAssociatedValues() {
        XCTAssertEqual(
            NetworkStateFixture.allCases, [
                .idle,
                .loading(progress: Double.allCasesDefaultValue),
                .failed(message: String.allCasesDefaultValue),
            ]
        )
        XCTAssertEqual(
            NetworkStateFixture.allCases(loadingProgress: 0.25, failedMessage: "nope"), [
                .idle,
                .loading(progress: 0.25),
                .failed(message: "nope"),
            ]
        )
        XCTAssertEqual(
            NetworkStateFixture.allCases(failedMessage: "nope"), [
                .idle,
                .loading(progress: Double.allCasesDefaultValue),
                .failed(message: "nope"),
            ]
        )
    }

    func testCustomConformanceAndEnabledConveniences() {
        XCTAssertEqual(
            ScreenStateFixture.allCases, [
                .loading,
                .content(.allCasesDefaultValue),
                .failure(message: .allCasesDefaultValue),
            ]
        )
        XCTAssertEqual(
            ScreenStateFixture.allCases(
                content: ContentFixture(title: "Hello")
            ).map(\.title), ["loading", "Hello", ""]
        )
    }

    func testNonConformingAssociatedTypeStaysRequired() {
        let profile = UserProfileFixture(name: "Ada")
        XCTAssertEqual(
            DestinationFixture.allCases(profile: profile), [
                .home,
                .profile(profile),
                .article(id: .allCasesDefaultValue),
            ]
        )
        XCTAssertEqual(
            DestinationFixture.allCases(
                profile: profile,
                articleID: "hello"
            ), [
                .home,
                .profile(profile),
                .article(id: "hello"),
            ]
        )
    }

    func testGenericEnumConstrainedAllCases() {
        XCTAssertEqual(BoxFixture<Int>.allCases, [.empty, .value(0)])
        XCTAssertEqual(
            BoxFixture<Unconforming>.allCases(value: Unconforming()), [
                .empty,
                .value(Unconforming()),
            ]
        )
    }

    func testCollectionsOptionalsAndTuples() {
        let cases = CollectionFixture.allCases
        XCTAssertEqual(cases.count, 5)
        guard case let .items(items) = cases[1] else {
            XCTFail("expected items")
            return
        }
        XCTAssert(items.isEmpty)
        guard case let .maybe(value) = cases[2] else {
            XCTFail("expected maybe")
            return
        }
        XCTAssertEqual(value, nil)
        guard case let .pair(pair) = cases[3] else {
            XCTFail("expected pair")
            return
        }
        XCTAssertEqual(pair.0, 0)
        XCTAssertEqual(pair.1, "")
        guard case let .lookup(lookup) = cases[4] else {
            XCTFail("expected lookup")
            return
        }
        XCTAssert(lookup.isEmpty)
    }

    func testMetatypes() {
        let cases = MetatypeFixture.allCases
        XCTAssertEqual(cases.count, 1)
        guard case let .metatype(type) = cases[0] else {
            XCTFail("expected metatype")
            return
        }
        XCTAssert(type == Int.self)
    }

    func testClosures() {
        let cases = ClosureFixture.allCases(handler: { _ in })
        XCTAssertEqual(cases.count, 1)
        guard case let .handler(handler) = cases[0] else {
            XCTFail("expected handler")
            return
        }
        handler(0)
    }

    func testClassAndProtocolExistentialExplicitFunction() {
        let object = SampleClass()
        let child = SampleSubclass()
        let cases = ReferenceFixture.allCases(
            object: object,
            child: child,
            existential: object
        )
        XCTAssertEqual(cases.count, 3)
    }

    func testIndirectEnumExplicitFunction() {
        let tree = TreeFixture.allCases(
            leaf: 1,
            nodeTreeFixture: .leaf(0),
            nodeTreeFixture2: .leaf(2)
        )
        XCTAssertEqual(tree.count, 2)
    }

    func testNestedEnumAccess() {
        XCTAssertEqual(Outer.Inner.allCases, [.a, .b])
    }

    func testStdlibDefaultValues() {
        XCTAssertEqual(String.allCasesDefaultValue, "")
        XCTAssert(Substring.allCasesDefaultValue.isEmpty)
        XCTAssertEqual(Character.allCasesDefaultValue, "A")
        XCTAssertEqual("\(StaticString.allCasesDefaultValue)", "")
        let asciiA: Unicode.Scalar = "A"
        XCTAssertEqual(Unicode.Scalar.allCasesDefaultValue, asciiA)
        XCTAssertEqual(Int.allCasesDefaultValue, 0)
        XCTAssertEqual(Int8.allCasesDefaultValue, 0)
        XCTAssertEqual(Int16.allCasesDefaultValue, 0)
        XCTAssertEqual(Int32.allCasesDefaultValue, 0)
        XCTAssertEqual(Int64.allCasesDefaultValue, 0)
        XCTAssertEqual(UInt.allCasesDefaultValue, 0)
        XCTAssertEqual(UInt8.allCasesDefaultValue, 0)
        XCTAssertEqual(UInt16.allCasesDefaultValue, 0)
        XCTAssertEqual(UInt32.allCasesDefaultValue, 0)
        XCTAssertEqual(UInt64.allCasesDefaultValue, 0)
        XCTAssertEqual(Bool.allCasesDefaultValue, false)
        XCTAssertEqual(Float.allCasesDefaultValue, 0)
        XCTAssertEqual(Double.allCasesDefaultValue, 0)
        #if canImport(CoreGraphics)
        XCTAssertEqual(CGFloat.allCasesDefaultValue, 0)
        #endif
        XCTAssertEqual(Optional<Int>.allCasesDefaultValue, nil)
        XCTAssertEqual([Int].allCasesDefaultValue, [])
        XCTAssertEqual(Set<String>.allCasesDefaultValue, [])
        XCTAssertEqual([String: Int].allCasesDefaultValue, [:])
        XCTAssert(ContiguousArray<Int>.allCasesDefaultValue.isEmpty)
        XCTAssertEqual(Array<Int>.allCasesDefaultValue, [])
        XCTAssertEqual(Dictionary<String, Int>.allCasesDefaultValue, [:])
        XCTAssert(Range<Int>.allCasesDefaultValue.isEmpty)
        XCTAssertEqual(ClosedRange<Int>.allCasesDefaultValue, 0...0)
        guard case let .success(value) = Result<Int, Error>.allCasesDefaultValue else {
            XCTFail("expected success")
            return
        }
        XCTAssertEqual(value, 0)
    }

    func testFoundationDefaultValues() {
        XCTAssertEqual(UUID.allCasesDefaultValue, UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)))
        XCTAssertEqual(Date.allCasesDefaultValue, Date(timeIntervalSince1970: 0))
        XCTAssert(Data.allCasesDefaultValue.isEmpty)
        XCTAssertEqual(Decimal.allCasesDefaultValue, 0)
        XCTAssertEqual(URL.allCasesDefaultValue, URL(string: "https://example.com"))
        XCTAssert(IndexSet.allCasesDefaultValue.isEmpty)
        XCTAssertEqual(IndexPath.allCasesDefaultValue, IndexPath())
    }

    func testDurationDefaultValue() {
        if #available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *) {
            XCTAssertEqual(Duration.allCasesDefaultValue, .zero)
        }
    }
}

@FullyIterable
enum TabFixture {
    case home
    case profile
    case settings
}

@FullyIterable
enum NetworkStateFixture: Equatable {
    case idle
    case loading(progress: Double)
    case failed(message: String)
}

struct ContentFixture: Equatable, FullyIterableValue {
    var title: String

    static var allCasesDefaultValue: ContentFixture {
        ContentFixture(title: "")
    }
}

@FullyIterable(representativeCases: .enabled)
enum ScreenStateFixture: Equatable {
    case loading
    case content(ContentFixture)
    case failure(message: String)

    var title: String {
        switch self {
        case .loading:
            return "loading"
        case let .content(content):
            return content.title
        case let .failure(message):
            return message
        }
    }
}

@FullyIterable
enum BoxFixture<T: Equatable>: Equatable {
    case empty
    case value(T)
}

struct Unconforming: Equatable {}

struct UserProfileFixture: Equatable {
    var name: String
}

@FullyIterable
enum DestinationFixture: Equatable {
    case home
    case profile(UserProfileFixture)
    case article(id: String)
}

@FullyIterable
enum CollectionFixture {
    case idle
    case items([String])
    case maybe(Int?)
    case pair((Int, String))
    case lookup([String: Int])
}

@FullyIterable
enum MetatypeFixture {
    case metatype(Int.Type)
}

@FullyIterable
enum ClosureFixture {
    case handler((Int) -> Void)
}

class SampleClass {}
final class SampleFinalClass: SampleClass {}
class SampleSubclass: SampleClass {}

@FullyIterable
enum ReferenceFixture {
    case object(SampleClass)
    case child(SampleSubclass)
    case existential(any AnyObject)
}

@FullyIterable
indirect enum TreeFixture: Equatable {
    case leaf(Int)
    case node(TreeFixture, TreeFixture)
}

enum Outer {
    @FullyIterable
    enum Inner: Equatable {
        case a
        case b
    }
}
