//
//  FullyIterable.swift
//  FullyIterable
//
//  Created by Eyal Katz on 14/08/2026.
//

import Foundation

/// Makes an enum iterable even when some cases have associated values.
///
/// ## Enums without associated values
///
/// `@FullyIterable` adds a normal ``CaseIterable`` conformance and lets the
/// compiler synthesize `allCases`. No extra members are generated.
///
/// ```swift
/// @FullyIterable
/// enum Season {
///     case spring, summer, autumn, winter
/// }
///
/// Season.allCases // [.spring, .summer, .autumn, .winter]
/// ```
///
/// ## Enums with associated values
///
/// The macro always generates an explicit factory whose parameters are every
/// associated value needed to construct one instance of every case.
/// Representable parameters get a default of ``FullyIterableValue/allCasesDefaultValue``,
/// so you can override only the values you care about:
///
/// ```swift
/// @FullyIterable(representativeCases: .enabled)
/// enum Forecast {
///     case pending
///     case ready(Temperature)
///     case unavailable(message: String)
/// }
///
/// Forecast.allCases(ready: Temperature(celsius: 22))
/// ```
///
/// When every associated-value type can supply a ``FullyIterableValue``
/// (or a value the macro can synthesize), the macro also generates a
/// parameterless `allCases` property for ``CaseIterable``. That property
/// calls `allCases()` and does not collide with the factory.
///
/// Swift cannot hide `allCases` behind a protocol-conformance check. See
/// ``FullyIterableRepresentativeCases`` for the supported policy.
///
/// - Parameter representativeCases: Whether to emit the parameterless
///   `allCases` convenience. The default is
///   ``FullyIterableRepresentativeCases/automatic``.
@attached(
    member,
    names: named(allCases)
)
@attached(
    extension,
    conformances: CaseIterable,
    names: named(allCases)
)
public macro FullyIterable(
    representativeCases: FullyIterableRepresentativeCases = .automatic
) = #externalMacro(module: "FullyIterableMacros", type: "FullyIterableMacro")
