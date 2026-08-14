//
//  FullyIterableRepresentativeCases.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation

/// Controls whether `@FullyIterable` emits the parameterless `allCases`
/// convenience.
///
/// Swift macros expand from syntax, not from the type checker. They cannot
/// ask whether an arbitrary associated-value type conforms to
/// ``FullyIterableValue``. This option is the explicit, compile-time policy
/// that replaces that missing semantic query.
public enum FullyIterableRepresentativeCases {
    /// Emit conveniences only when every associated-value type is
    /// *syntactically* known to be representable:
    /// standard-library defaults shipped by this package, collections and
    /// optionals of any element type, tuples of representable types,
    /// function types whose result can be synthesized, metatypes, `Void`,
    /// or a generic parameter of the enum (via a constrained extension).
    ///
    /// Custom nominal types such as `UserProfile` are **not** treated as
    /// representable, even if they conform to ``FullyIterableValue`` in
    /// another file. Use ``enabled`` after you add those conformances.
    case automatic

    /// Always emit conveniences that read ``FullyIterableValue`` witnesses
    /// (and synthesized values for tuples, closures, and metatypes).
    ///
    /// The enum fails to type-check if any required type does not conform
    /// and cannot be synthesized. The explicit `allCases(...)` function is
    /// still generated.
    case enabled

    /// Never emit parameterless `allCases`.
    /// Only the explicit `allCases(...)` function is generated.
    case disabled
}
