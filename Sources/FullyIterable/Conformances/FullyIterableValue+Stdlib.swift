//
//  FullyIterableValue+Stdlib.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation

// MARK: - Text

extension String: FullyIterableValue {
    public static var allCasesDefaultValue: String { "" }
}

extension Substring: FullyIterableValue {
    public static var allCasesDefaultValue: Substring { Substring() }
}

extension Character: FullyIterableValue {
    public static var allCasesDefaultValue: Character { "A" }
}

extension StaticString: FullyIterableValue {
    public static var allCasesDefaultValue: StaticString { "" }
}

extension Unicode.Scalar: FullyIterableValue {
    public static var allCasesDefaultValue: Unicode.Scalar { "A" }
}

// MARK: - Boolean

extension Bool: FullyIterableValue {
    public static var allCasesDefaultValue: Bool { false }
}

// MARK: - Signed integers

extension Int: FullyIterableValue {
    public static var allCasesDefaultValue: Int { 0 }
}

extension Int8: FullyIterableValue {
    public static var allCasesDefaultValue: Int8 { 0 }
}

extension Int16: FullyIterableValue {
    public static var allCasesDefaultValue: Int16 { 0 }
}

extension Int32: FullyIterableValue {
    public static var allCasesDefaultValue: Int32 { 0 }
}

extension Int64: FullyIterableValue {
    public static var allCasesDefaultValue: Int64 { 0 }
}

// MARK: - Unsigned integers

extension UInt: FullyIterableValue {
    public static var allCasesDefaultValue: UInt { 0 }
}

extension UInt8: FullyIterableValue {
    public static var allCasesDefaultValue: UInt8 { 0 }
}

extension UInt16: FullyIterableValue {
    public static var allCasesDefaultValue: UInt16 { 0 }
}

extension UInt32: FullyIterableValue {
    public static var allCasesDefaultValue: UInt32 { 0 }
}

extension UInt64: FullyIterableValue {
    public static var allCasesDefaultValue: UInt64 { 0 }
}

// MARK: - Floating point

extension Float: FullyIterableValue {
    public static var allCasesDefaultValue: Float { 0 }
}

extension Double: FullyIterableValue {
    public static var allCasesDefaultValue: Double { 0 }
}

// MARK: - Time

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Duration: FullyIterableValue {
    public static var allCasesDefaultValue: Duration { .zero }
}
