//
//  FullyIterableValue+Collections.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation

extension Optional: FullyIterableValue {
    public static var allCasesDefaultValue: Wrapped? { nil }
}

extension Array: FullyIterableValue {
    public static var allCasesDefaultValue: [Element] { [] }
}

extension Set: FullyIterableValue {
    public static var allCasesDefaultValue: Set<Element> { [] }
}

extension Dictionary: FullyIterableValue {
    public static var allCasesDefaultValue: [Key: Value] { [:] }
}

extension ContiguousArray: FullyIterableValue {
    public static var allCasesDefaultValue: ContiguousArray<Element> { [] }
}

extension Result: FullyIterableValue where Success: FullyIterableValue {
    public static var allCasesDefaultValue: Result<Success, Failure> {
        .success(Success.allCasesDefaultValue)
    }
}

extension Range: FullyIterableValue where Bound: FullyIterableValue {
    public static var allCasesDefaultValue: Range<Bound> {
        let value = Bound.allCasesDefaultValue
        return value..<value
    }
}

extension ClosedRange: FullyIterableValue where Bound: FullyIterableValue {
    public static var allCasesDefaultValue: ClosedRange<Bound> {
        let value = Bound.allCasesDefaultValue
        return value...value
    }
}
