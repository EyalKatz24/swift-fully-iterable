//
//  FullyIterableValue+Foundation.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

#if canImport(Foundation)
import Foundation

extension UUID: FullyIterableValue {
    public static var allCasesDefaultValue: UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
    }
}

extension Date: FullyIterableValue {
    public static var allCasesDefaultValue: Date {
        Date(timeIntervalSince1970: 0)
    }
}

extension Data: FullyIterableValue {
    public static var allCasesDefaultValue: Data { Data() }
}

extension Decimal: FullyIterableValue {
    public static var allCasesDefaultValue: Decimal { 0 }
}

extension URL: FullyIterableValue {
    public static var allCasesDefaultValue: URL {
        URL(string: "https://example.com") ?? URL(fileURLWithPath: "/")
    }
}

extension IndexSet: FullyIterableValue {
    public static var allCasesDefaultValue: IndexSet { IndexSet() }
}

extension IndexPath: FullyIterableValue {
    public static var allCasesDefaultValue: IndexPath { IndexPath() }
}
#endif

#if canImport(CoreGraphics)
import CoreGraphics

extension CGFloat: FullyIterableValue {
    public static var allCasesDefaultValue: CGFloat { 0 }
}
#endif
