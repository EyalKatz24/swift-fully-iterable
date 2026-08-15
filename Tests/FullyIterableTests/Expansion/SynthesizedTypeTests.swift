//
//  SynthesizedTypeTests.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation
import XCTest

#if compiler(>=6.0) && canImport(FullyIterableMacros)
final class SynthesizedTypeTests: XCTestCase {
    func testEmptyEnumAddsCaseIterable() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Empty {
            }
            """,
            expandedSource: """
            enum Empty {
            }

            extension Empty: CaseIterable {
            }
            """
        )
    }

    func testEmptyParameterClause() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Flag {
                case ready()
                case value(Int)
            }
            """,
            expandedSource: """
            enum Flag {
                case ready()
                case value(Int)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(value: Int = .allCasesDefaultValue) -> [Self] {
                    [
                        .ready(),
                        .value(value)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Flag: CaseIterable {
            }
            """
        )
    }

    func testVoidAndEmptyTuple() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Event {
                case ping(Void)
                case pong(())
            }
            """,
            expandedSource: """
            enum Event {
                case ping(Void)
                case pong(())

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    ping: Void = (),
                    pong: () = ()
                ) -> [Self] {
                    [
                        .ping(ping),
                        .pong(pong)
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Event: CaseIterable {
            }
            """
        )
    }

    func testLabeledTupleSetResultAndRange() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case point((x: Int, y: String))
                case unique(Set<String>)
                case outcome(Result<Int, Error>)
                case span(Range<Int>)
                case closed(ClosedRange<Int>)
            }
            """,
            expandedSource: """
            enum Payload {
                case point((x: Int, y: String))
                case unique(Set<String>)
                case outcome(Result<Int, Error>)
                case span(Range<Int>)
                case closed(ClosedRange<Int>)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    point: (x: Int, y: String) = (x: .allCasesDefaultValue, y: .allCasesDefaultValue),
                    unique: Set<String> = .allCasesDefaultValue,
                    outcome: Result<Int, Error> = .success(.allCasesDefaultValue),
                    span: Range<Int> = .allCasesDefaultValue,
                    closed: ClosedRange<Int> = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .point(point),
                        .unique(unique),
                        .outcome(outcome),
                        .span(span),
                        .closed(closed)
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

    func testEscapingClosureAndOptionalClosure() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Callbacks {
                case handler((Int) -> Void)
                case transform((Int) -> String)
                case optionalHandler(((Int) -> Void)?)
            }
            """,
            expandedSource: """
            enum Callbacks {
                case handler((Int) -> Void)
                case transform((Int) -> String)
                case optionalHandler(((Int) -> Void)?)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    handler: @escaping (Int) -> Void = { _ in },
                    transform: @escaping (Int) -> String = { _ in .allCasesDefaultValue },
                    optionalHandler: ((Int) -> Void)? = .allCasesDefaultValue
                ) -> [Self] {
                    var cases: [Self] = []
                    cases.append(.handler(handler))
                    cases.append(.transform(transform))
                    cases.append(.optionalHandler(optionalHandler))
                    return cases
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Callbacks: CaseIterable {
            }
            """
        )
    }

    func testImplicitlyUnwrappedOptionalUsesNil() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case value(Int!)
            }
            """,
            expandedSource: """
            enum Payload {
                case value(Int!)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(value: Int! = nil) -> [Self] {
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

    func testModuleQualifiedStdlibAndFoundationTypes() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case text(Swift.String)
                case identifier(Foundation.UUID)
            }
            """,
            expandedSource: """
            enum Payload {
                case text(Swift.String)
                case identifier(Foundation.UUID)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    text: Swift.String = .allCasesDefaultValue,
                    identifier: Foundation.UUID = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .text(text),
                        .identifier(identifier)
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

    func testDictionaryAndContiguousArray() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case lookup([String: UserProfile])
                case buffer(ContiguousArray<Int>)
            }
            """,
            expandedSource: """
            enum Payload {
                case lookup([String: UserProfile])
                case buffer(ContiguousArray<Int>)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    lookup: [String: UserProfile] = .allCasesDefaultValue,
                    buffer: ContiguousArray<Int> = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .lookup(lookup),
                        .buffer(buffer)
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

    func testSomeAndCompositionHaveNoDefaults() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case existential(any Hashable)
                case composition(any Hashable & Sendable)
            }
            """,
            expandedSource: """
            enum Payload {
                case existential(any Hashable)
                case composition(any Hashable & Sendable)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    existential: any Hashable,
                    composition: any Hashable & Sendable
                ) -> [Self] {
                    [
                        .existential(existential),
                        .composition(composition)
                    ]
                }
            }
            """
        )
    }

    func testNestedFunctionTypesUseAppendAndSkipEscapingOnWrappers() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Callbacks {
                case many([(Int) -> Void])
                case wrapped(Optional<(Int) -> String>)
                case lookup([String: (Int) -> Void])
            }
            """,
            expandedSource: """
            enum Callbacks {
                case many([(Int) -> Void])
                case wrapped(Optional<(Int) -> String>)
                case lookup([String: (Int) -> Void])

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    many: [(Int) -> Void] = .allCasesDefaultValue,
                    wrapped: Optional<(Int) -> String> = .allCasesDefaultValue,
                    lookup: [String: (Int) -> Void] = .allCasesDefaultValue
                ) -> [Self] {
                    var cases: [Self] = []
                    cases.append(.many(many))
                    cases.append(.wrapped(wrapped))
                    cases.append(.lookup(lookup))
                    return cases
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Callbacks: CaseIterable {
            }
            """
        )
    }

    func testResultOfVoidTupleAndFunctionSynthesizesSuccess() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case done(Result<Void, Error>)
                case pair(Result<(Int, String), Error>)
                case handler(Result<(Int) -> Void, Error>)
                case qualified(Swift.Result<Int, Error>)
            }
            """,
            expandedSource: """
            enum Payload {
                case done(Result<Void, Error>)
                case pair(Result<(Int, String), Error>)
                case handler(Result<(Int) -> Void, Error>)
                case qualified(Swift.Result<Int, Error>)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    done: Result<Void, Error> = .success(()),
                    pair: Result<(Int, String), Error> = .success((.allCasesDefaultValue, .allCasesDefaultValue)),
                    handler: Result<(Int) -> Void, Error> = .success({ _ in }),
                    qualified: Swift.Result<Int, Error> = .success(.allCasesDefaultValue)
                ) -> [Self] {
                    var cases: [Self] = []
                    cases.append(.done(done))
                    cases.append(.pair(pair))
                    cases.append(.handler(handler))
                    cases.append(.qualified(qualified))
                    return cases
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

    func testSendableAndThrowingClosures() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Callbacks {
                case sendable(@Sendable (Int) -> Void)
                case throwing((Int) throws -> Void)
            }
            """,
            expandedSource: """
            enum Callbacks {
                case sendable(@Sendable (Int) -> Void)
                case throwing((Int) throws -> Void)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    sendable: @escaping @Sendable (Int) -> Void = { _ in },
                    throwing: @escaping (Int) throws -> Void = { _ in }
                ) -> [Self] {
                    var cases: [Self] = []
                    cases.append(.sendable(sendable))
                    cases.append(.throwing(throwing))
                    return cases
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Callbacks: CaseIterable {
            }
            """
        )
    }

    func testEmptyAssociatedValueOnly() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Flag {
                case ready()
            }
            """,
            expandedSource: """
            enum Flag {
                case ready()

                /// Returns one instance of every case, using the provided associated values.
                static func allCases() -> [Self] {
                    [
                        .ready()
                    ]
                }

                /// Every case of this enum, using each associated type's `FullyIterableValue.allCasesDefaultValue`.
                static var allCases: [Self] {
                    allCases()
                }
            }

            extension Flag: CaseIterable {
            }
            """
        )
    }

    func testOneLineMixedCases() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Tab {
                case home, article(id: String), settings
            }
            """,
            expandedSource: """
            enum Tab {
                case home, article(id: String), settings

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(articleID: String = .allCasesDefaultValue) -> [Self] {
                    [
                        .home,
                        .article(id: articleID),
                        .settings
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

    func testIdentifierGenericCollections() {
        assertFullyIterableExpansion(
            """
            @FullyIterable
            enum Payload {
                case items(Array<Int>)
                case unique(Set<String>)
                case lookup(Dictionary<String, Int>)
            }
            """,
            expandedSource: """
            enum Payload {
                case items(Array<Int>)
                case unique(Set<String>)
                case lookup(Dictionary<String, Int>)

                /// Returns one instance of every case, using the provided associated values.
                static func allCases(
                    items: Array<Int> = .allCasesDefaultValue,
                    unique: Set<String> = .allCasesDefaultValue,
                    lookup: Dictionary<String, Int> = .allCasesDefaultValue
                ) -> [Self] {
                    [
                        .items(items),
                        .unique(unique),
                        .lookup(lookup)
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
}
#endif
