//
//  FullyIterableValue.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation

/// A type that can supply a representative value for ``FullyIterable``-generated
/// case lists.
///
/// Conform associated-value types to this protocol when you want
/// `@FullyIterable` to build parameterless `allCases` without asking for those
/// values at each call site.
///
/// Override ``allCasesDefaultValue`` on types that would crash or do real work
/// in tests or SwiftUI previews (network clients, file handles, force-unwrapped
/// URLs, and so on). The same default is what `allCases` uses everywhere.
///
/// For a specific fixture, call `allCases(...)` and pass the values you want.
///
/// Representative values are **immutable** and **computed**. Mutable `static`
/// protocol requirements cannot be implemented without shared global state,
/// which is a data race under Swift 6 and complete concurrency checking.
///
/// This protocol does **not** require ``Sendable``. Generated APIs never store
/// representative values in shared mutable state; they construct `[Self]`
/// synchronously at the call site.
public protocol FullyIterableValue {
    /// The representative value used by generated `allCases`.
    static var allCasesDefaultValue: Self { get }
}
