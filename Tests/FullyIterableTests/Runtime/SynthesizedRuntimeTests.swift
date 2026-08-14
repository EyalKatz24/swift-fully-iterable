//
//  SynthesizedRuntimeTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import FullyIterable
import XCTest

final class SynthesizedRuntimeTests: XCTestCase {
    func testEmptyEnum() {
        XCTAssert(EmptyFixture.allCases.isEmpty)
    }

    func testVoidPayloads() {
        XCTAssertEqual(EventFixture.allCases.count, 2)
        guard case .ping = EventFixture.allCases[0] else {
            XCTFail("expected ping")
            return
        }
        guard case .pong = EventFixture.allCases[1] else {
            XCTFail("expected pong")
            return
        }
    }

    func testSetRangeAndLabeledTuple() {
        let cases = SpanFixture.allCases
        XCTAssertEqual(cases.count, 4)
        guard case let .unique(values) = cases[0] else {
            XCTFail("expected unique")
            return
        }
        XCTAssert(values.isEmpty)
        guard case let .span(span) = cases[1] else {
            XCTFail("expected span")
            return
        }
        XCTAssert(span.isEmpty)
        guard case let .closed(closed) = cases[2] else {
            XCTFail("expected closed")
            return
        }
        XCTAssertEqual(closed, 0...0)
        guard case let .point(point) = cases[3] else {
            XCTFail("expected point")
            return
        }
        XCTAssertEqual(point.x, 0)
        XCTAssertEqual(point.y, "")
    }

    func testImplicitlyUnwrappedOptional() {
        let cases = IUOFixture.allCases
        XCTAssertEqual(cases.count, 1)
        guard case let .value(value) = cases[0] else {
            XCTFail("expected value")
            return
        }
        XCTAssertNil(value)
    }

    func testNestedAssociatedValueEnum() {
        XCTAssertEqual(
            NestedOuter.Route.allCases, [
                .home,
                .article(id: ""),
            ]
        )
    }

    func testPublicAndFileprivateEnums() {
        XCTAssertEqual(
            PublicDestinationFixture.allCases, [
                .home,
                .article(id: ""),
            ]
        )
        XCTAssertEqual(
            FileprivateDestinationFixture.allCases, [
                .article(id: ""),
            ]
        )
    }

    func testNestedFunctionTypesCompile() {
        let cases = FunctionCollectionFixture.allCases
        XCTAssertEqual(cases.count, 3)
        guard case let .many(many) = cases[0] else {
            XCTFail("expected many")
            return
        }
        XCTAssert(many.isEmpty)
        guard case let .wrapped(wrapped) = cases[1] else {
            XCTFail("expected wrapped")
            return
        }
        XCTAssertNil(wrapped)
        guard case let .lookup(lookup) = cases[2] else {
            XCTFail("expected lookup")
            return
        }
        XCTAssert(lookup.isEmpty)
    }

    func testResultOfVoidTupleAndFunction() {
        let cases = ResultFixture.allCases
        XCTAssertEqual(cases.count, 3)
        guard case let .done(done) = cases[0], case .success = done else {
            XCTFail("expected done success")
            return
        }
        guard case let .pair(pair) = cases[1], case let .success(value) = pair else {
            XCTFail("expected pair success")
            return
        }
        XCTAssertEqual(value.0, 0)
        XCTAssertEqual(value.1, "")
        guard case let .handler(handler) = cases[2], case let .success(closure) = handler else {
            XCTFail("expected handler success")
            return
        }
        closure(0)
    }

    func testReturningClosure() {
        let cases = TransformFixture.allCases
        XCTAssertEqual(cases.count, 1)
        guard case let .transform(transform) = cases[0] else {
            XCTFail("expected transform")
            return
        }
        XCTAssertEqual(transform(0), "")
    }

    func testSendableAndThrowingClosures() throws {
        let cases = ThrowingCallbackFixture.allCases
        XCTAssertEqual(cases.count, 2)
        guard case let .sendable(sendable) = cases[0] else {
            XCTFail("expected sendable")
            return
        }
        sendable(0)
        guard case let .throwing(throwing) = cases[1] else {
            XCTFail("expected throwing")
            return
        }
        try throwing(0)
    }

    func testTwoGenericParameters() {
        XCTAssertEqual(PairFixture<Int, String>.allCases, [.both(0, "")])
        XCTAssertEqual(
            PairFixture<Unconforming, Unconforming>.allCases(
                bothA: Unconforming(),
                bothB: Unconforming()
            ), [
                .both(Unconforming(), Unconforming())
            ]
        )
    }

    func testGenericOptionalAndArrayDoNotRequireConformance() {
        XCTAssertEqual(OptionalBoxFixture<Unconforming>.allCases, [.maybe(nil)])
        XCTAssertEqual(ArrayBoxFixture<Unconforming>.allCases, [.items([])])
    }

    func testRecursiveThroughArrayIsFinite() {
        XCTAssertEqual(ForestFixture.allCases, [.leaf, .children([])])
    }

    func testMixedGenericAndStdlib() {
        XCTAssertEqual(TaggedFixture<Int>.allCases, [.value(0), .tag("")])
        XCTAssertEqual(
            TaggedFixture<Unconforming>.allCases(value: Unconforming()), [
                .value(Unconforming()),
                .tag(""),
            ]
        )
    }

    func testFoundationAssociatedValues() {
        let cases = FoundationFixture.allCases
        XCTAssertEqual(cases.count, 5)
        guard case let .id(id) = cases[0] else {
            XCTFail("expected id")
            return
        }
        XCTAssertEqual(id, UUID.allCasesDefaultValue)
        guard case let .when(date) = cases[1] else {
            XCTFail("expected when")
            return
        }
        XCTAssertEqual(date, Date.allCasesDefaultValue)
        guard case let .blob(data) = cases[2] else {
            XCTFail("expected blob")
            return
        }
        XCTAssert(data.isEmpty)
        guard case let .link(url) = cases[3] else {
            XCTFail("expected link")
            return
        }
        XCTAssertEqual(url, URL.allCasesDefaultValue)
        guard case let .path(path) = cases[4] else {
            XCTFail("expected path")
            return
        }
        XCTAssertEqual(path, IndexPath.allCasesDefaultValue)
    }

    func testModuleQualifiedTypes() {
        XCTAssertEqual(
            QualifiedFixture.allCases, [
                .text(""),
                .identifier(UUID.allCasesDefaultValue),
            ]
        )
    }

    @MainActor
    func testMainActorEnum() {
        XCTAssertEqual(MainActorFixture.allCases, [.value(0)])
    }

    func testCustomGlobalActorEnum() async {
        let cases = await testActorFixtureCases()
        XCTAssertEqual(cases, [.value(0)])
    }

    func testKeywordTypeParameter() {
        XCTAssertEqual(TypeKeywordFixture.allCases, [.type("")])
    }

    func testNestedEnumCapturesEnclosingGeneric() {
        XCTAssertEqual(
            WrapperFixture<Int>.Kind.allCases(value: 0),
            [.value(0), .tag("")]
        )
        XCTAssertEqual(
            WrapperFixture<Unconforming>.Kind.allCases(value: Unconforming()),
            [.value(Unconforming()), .tag("")]
        )
        #if compiler(>=6.2)
        let cases: [WrapperFixture<Int>.Kind] = WrapperFixture<Int>.Kind.allCases
        XCTAssertEqual(cases, [.value(0), .tag("")])
        #endif
    }

    func testIndirectCaseExplicitFunction() {
        let tree = IndirectCaseFixture.allCases(
            leaf: 1,
            node: .leaf(0)
        )
        XCTAssertEqual(tree, [.leaf(1), .node(.leaf(0))])
    }
}

@FullyIterable
enum EmptyFixture {}

@FullyIterable
enum EventFixture {
    case ping(Void)
    case pong(())
}

@FullyIterable
enum SpanFixture {
    case unique(Set<String>)
    case span(Range<Int>)
    case closed(ClosedRange<Int>)
    case point((x: Int, y: String))
}

@FullyIterable
enum IUOFixture {
    case value(Int!)
}

enum NestedOuter {
    @FullyIterable
    enum Route: Equatable {
        case home
        case article(id: String)
    }
}

@FullyIterable
public enum PublicDestinationFixture: Equatable {
    case home
    case article(id: String)
}

@FullyIterable
fileprivate enum FileprivateDestinationFixture: Equatable {
    case article(id: String)
}

@FullyIterable
enum FunctionCollectionFixture {
    case many([(Int) -> Void])
    case wrapped(Optional<(Int) -> Void>)
    case lookup([String: (Int) -> Void])
}

@FullyIterable
enum ResultFixture {
    case done(Result<Void, Error>)
    case pair(Result<(Int, String), Error>)
    case handler(Result<(Int) -> Void, Error>)
}

@FullyIterable
enum TransformFixture {
    case transform((Int) -> String)
}

@FullyIterable
enum ThrowingCallbackFixture {
    case sendable(@Sendable (Int) -> Void)
    case throwing((Int) throws -> Void)
}

@FullyIterable
enum PairFixture<A: Equatable, B: Equatable>: Equatable {
    case both(A, B)
}

@FullyIterable
enum OptionalBoxFixture<T: Equatable>: Equatable {
    case maybe(T?)
}

@FullyIterable
enum ArrayBoxFixture<T: Equatable>: Equatable {
    case items([T])
}

@FullyIterable
indirect enum ForestFixture: Equatable {
    case leaf
    case children([ForestFixture])
}

@FullyIterable
enum TaggedFixture<T: Equatable>: Equatable {
    case value(T)
    case tag(String)
}

@FullyIterable
enum FoundationFixture {
    case id(UUID)
    case when(Date)
    case blob(Data)
    case link(URL)
    case path(IndexPath)
}

@FullyIterable
enum QualifiedFixture: Equatable {
    case text(Swift.String)
    case identifier(Foundation.UUID)
}

@MainActor
@FullyIterable
enum MainActorFixture: Equatable {
    case value(Int)
}

@globalActor
actor TestActor {
    static let shared = TestActor()
}

@TestActor
@FullyIterable
enum TestActorFixture: Equatable {
    case value(Int)
}

@TestActor
private func testActorFixtureCases() -> [TestActorFixture] {
    TestActorFixture.allCases
}

@FullyIterable
enum TypeKeywordFixture: Equatable {
    case type(String)
}

struct WrapperFixture<T: Equatable>: Equatable {
    @FullyIterable
    enum Kind: Equatable {
        case value(T)
        case tag(String)
    }
}

@FullyIterable
enum IndirectCaseFixture: Equatable {
    case leaf(Int)
    indirect case node(IndirectCaseFixture)
}
