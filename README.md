# FullyIterable

[![Swift](https://img.shields.io/badge/Swift-5.10+-orange.svg)](https://swift.org)
[![SPM](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**Enum + associated values + CaseIterable = FullyIterable ✨**

`CaseIterable` does not synthesize once a case carries a payload. `@FullyIterable` restores that surface: a typed `allCases(...)` factory for every associated-value enum, and a `CaseIterable` witness when representative values are available.

Use it in tests and fixtures when you want every case, without a handwritten array that drifts from the type.

```swift
import FullyIterable

@FullyIterable(representativeCases: .enabled)
enum Forecast {
    case pending
    case ready(Temperature)
    case unavailable(message: String)
}

Forecast.allCases(
    ready: Temperature(celsius: 22),
    unavailableMessage: "No data"
)
```

`Forecast.allCases` is the `CaseIterable` property. `Forecast.allCases(ready:)` is the factory. They share a name on purpose and do not collide.

## Install 📦

Xcode: **File → Add Package Dependencies...** and paste

`https://github.com/EyalKatz24/swift-fully-iterable.git`

Add **FullyIterable** to the target.

```swift
dependencies: [
    .package(url: "https://github.com/EyalKatz24/swift-fully-iterable.git", from: "1.0.0")
]
```

```swift
.product(name: "FullyIterable", package: "swift-fully-iterable")
```

Swift 5.10+ toolchain. iOS 13+, macOS 10.15+, tvOS 13+, watchOS 6+, Mac Catalyst 13+.

Copy [`AGENTS.md`](AGENTS.md) into app agent rules if you use coding assistants, so they do not invent `allCases` for custom associated types.

Already listing every case by hand? See [Migrating handwritten `allCases`](#migrating-handwritten-allcases).

## Payload-free enums

The macro adds `CaseIterable` and stops. The compiler synthesizes `allCases`.

```swift
@FullyIterable
enum Season {
    case spring, summer, autumn, winter
}

Season.allCases // [.spring, .summer, .autumn, .winter]
```

## Associated-value enums

Every payload enum gets `static func allCases(...)`. Parameters are every associated value needed to build one instance of every case, in source order.

```swift
@FullyIterable
enum Report {
    case summary
    case detail(Temperature)
    case station(id: StationID)
    case region(name: RegionName)
    case error(message: String, retryCount: Int)
}

Report.allCases(
    detail: weather,
    stationID: stationID,
    regionName: regionName,
    errorMessage: "Failed",
    errorRetryCount: 0
)
```

Case labels stay on the construction site. Function parameter names follow the [naming algorithm](#naming) so collisions stay stable. Adding a case at the end never renames earlier parameters.

Representable parameters get `= .allCasesDefaultValue`, so you can override only what matters:

```swift
Forecast.allCases(ready: Temperature(celsius: 22))
```

Custom classes, existentials, recursive `Self`, and generic parameters stay required. That keeps `Box<Unconforming>.allCases(value:)` valid. Pass `representativeCases: .disabled` if every argument should be required.

## Parameterless `allCases` ✨

When every associated type is syntactically representable (stdlib defaults this package ships, collections, optionals, tuples, closures, metatypes, `Void`, or a generic parameter), you also get the `CaseIterable` property:

```swift
@FullyIterable
enum Condition {
    case clear
    case raining(millimeters: Double)
    case unavailable(message: String)
}

Condition.allCases
// [.clear, .raining(millimeters: 0), .unavailable(message: "")]
```

The factory is still there when you need a real fixture.

## Custom types 🧩

Macros expand from syntax. They cannot ask the type checker whether `Temperature` conforms to `FullyIterableValue`. After you add the conformance, opt in:

```swift
struct Temperature: FullyIterableValue {
    var celsius: Double

    static var allCasesDefaultValue: Temperature {
        Temperature(celsius: 0)
    }
}

@FullyIterable(representativeCases: .enabled)
enum Forecast {
    case pending
    case ready(Temperature)
    case unavailable(message: String)
}
```

`allCasesDefaultValue` is the only witness. Override it on types that would crash or do real work (network clients, file handles, force-unwrapped URLs).

Without the conformance, that associated value stays required. Representable siblings still get defaults:

```swift
@FullyIterable
enum Observation {
    case pending
    case recorded(Station)
    case tagged(id: String)
}

Observation.allCases(recorded: Station(name: "Ada"))
// [.pending, .recorded(Station(name: "Ada")), .tagged(id: "")]
```

`String`, `Bool`, the standard integer and floating-point types, `Character`, and the usual Foundation stand-ins already conform. Collections and optionals conform unconditionally (`[]`, `[:]`, `nil`) even when the element type does not.

You cannot replace this package's `String` or `Int` conformance in another module. That is the orphan rule. Pass the value you want to `allCases(...)`.

### Policy

| `representativeCases` | `allCases` property |
| --- | --- |
| `.automatic` (default) | Only when every associated type is syntactically representable |
| `.enabled` | Always, using `FullyIterableValue` witnesses. The enum fails to type-check if a type does not conform. |
| `.disabled` | Never. Factory only. |

## Migrating handwritten `allCases` ♻️

If the enum already has a homemade `CaseIterable` / `allCases` array, you do not keep both. Attach the macro, then **delete** the handwritten list. Leaving it makes the macro warn and skip generation.

**Before**

```swift
enum Forecast: CaseIterable {
    case pending
    case ready(Temperature)
    case unavailable(message: String)

    static var allCases: [Forecast] {
        [
            .pending,
            .ready(.placeholder),
            .unavailable(message: "")
        ]
    }
}
```

**After**

```swift
import FullyIterable

extension Temperature: FullyIterableValue {
    static var allCasesDefaultValue: Temperature { .placeholder }
}

@FullyIterable(representativeCases: .enabled)
enum Forecast {
    case pending
    case ready(Temperature)
    case unavailable(message: String)
}
```

`Forecast.allCases` still works. Dummy values from the old array become `allCasesDefaultValue` (or an argument to `allCases(...)` when you have a real fixture).

Do this yourself in a few minutes, or have an assistant do the repo:

1. Add FullyIterable and `import FullyIterable`.
2. Put `@FullyIterable` on each associated-value enum that was listing cases by hand.
3. Remove the handwritten `allCases` / `CaseIterable` / `static let all` helper.
4. Conform your payload types to `FullyIterableValue` when you still want parameterless `allCases`. Then pass `representativeCases: .enabled`.
5. Point tests and fixtures at `allCases` or `allCases(...)`.

Skip enums whose list is a **subset** on purpose, or whose order is product-defined and not source order. Keep those as a differently named property.

Paste [`MIGRATION.md`](MIGRATION.md) into Cursor (or your agent rules) and ask it to migrate. That file is the full prompt.

## Generics

```swift
extension Box: CaseIterable where T: FullyIterableValue
```

`T` stays required on the factory, so `Box<Unconforming>.allCases(value:)` still type-checks.

Nested enums that capture an enclosing generic follow the same rule on Swift 6+ (`struct Wrapper<T> { enum Kind { case value(T) } }`). Swift 5.10 does not give macros lexical context for the outer `T`. Put the generic on the enum, or call `allCases(...)`.

An enum nested in `extension Wrapper` cannot see those parameters in syntax. File-level `typealias`es and parameter packs are not special-cased.

## Tests 🧪

Same APIs everywhere. There is no XCTest environment switch.

```swift
XCTAssertEqual(
    Forecast.allCases(
        ready: Temperature(celsius: 22),
        unavailableMessage: "No data"
    ).map(\.label),
    ["pending", "22°C", "No data"]
)
```

Override `allCasesDefaultValue` on types that would crash in a test. For one fixture, pass it to `allCases(...)`.

## Concurrency 🔒

`FullyIterableValue` is get-only. Representative values are computed at the call site and are not cached. The protocol does not require `Sendable`, so ordinary classes remain valid associated types.

Generated members are synchronous and deterministic. No force-unwraps, locks, or `@unchecked Sendable`. A mutable `static var` witness would be a Swift 6 data race, and is not part of the API.

## Isolation

`@MainActor` and other global-actor enums isolate the `CaseIterable` conformance to match the type:

| Client compiler | Generated conformance |
| --- | --- |
| Swift 5.10 ..< 6.2 | `@MainActor extension Foo: CaseIterable` |
| Swift 6.2+ | `extension Foo: @MainActor CaseIterable` |

The public API does not change. Do not mark generated `allCases` `nonisolated`. Constructing a global-actor `Self` from a nonisolated context does not type-check. The macro only sees attributes you wrote. It does not invent `@MainActor` from inferred default isolation.

## Naming

For each associated value, in source order:

1. One unlabeled value uses the case name. `ready(Temperature)` becomes `ready`.
2. Otherwise the name is the case name plus a capitalized component. The external label wins (`station(id:)` → `stationID`). Otherwise the type is used (`comparison(Int, Int)` → `comparisonInt`, `comparisonInt2`).
3. `id`, `url`, and other common acronyms stay acronyms (`stationID`, not `stationId`).
4. Duplicates resolve left to right. Keep the first name, then a type suffix, then `2`, `3`, and so on.
5. Keywords are escaped after collision resolution. `default(Int)` → `` allCases(`default`:) ``.

## Collisions

| Already on the enum | What happens |
| --- | --- |
| `CaseIterable` on a payload-free enum | Warning. Nothing generated. |
| `CaseIterable` on a payload enum | Warning. `allCases(...)` is still generated. |
| `static var allCases` | Warning. Your property is kept. |
| `static func allCases(...)` | Warning. Your function is kept. |

The macro never emits a duplicate declaration.

## Access control

Generated members copy the enum's access: `public`, `package`, `fileprivate`, `private`, or implicit `internal`.

The macro cannot see the access of associated-value types. A `public enum` with an internal associated type will not type-check. Narrow the enum or widen the associated type.

## What synthesizes without `FullyIterableValue`

- Optionals → `nil`
- Arrays, sets, dictionaries → empty
- `Void` / `()` → `()`
- Metatypes → `Type.self`
- Function types whose result is `Void` or representable → a no-op or constant closure (`@escaping`, matching enum storage)
- Tuples of representable types
- The enum's generic parameters, via a constrained extension

`any P`, protocol compositions, and recursive `Self` are not synthesized. Use `allCases(...)`.

## Requirements

The plugin builds with Swift 5.10+. Generated members are Swift 5.9 syntax (`package` access included). Isolated `CaseIterable` spelling is chosen from the **app** compiler.

| Client compiler | What you get |
| --- | --- |
| **Swift 5.10 ..< 6.0** | Full API. `@MainActor` uses an isolated extension. |
| **Swift 6.0 ..< 6.2** | Same API and the same `@MainActor` extension shape. |
| **Swift 6.2+** | Same API. Isolated conformance: `extension Foo: @MainActor CaseIterable`. |

swift-syntax `"510.0.0"..<"600.0.0"` on Swift 5.10, `"600.0.0"..<"610.0.0"` on Swift 6.

## Why it is this shape

A macro cannot emit `static var allCases` that reads `.allCasesDefaultValue` unless every associated type is known to conform **from syntax**. `where Temperature: FullyIterableValue` on a non-generic extension is not legal Swift. Same-type generic tricks fail when the constraint is unsatisfiable, and they fail in the Swift 6 language mode even when it is.

So the factory is always generated. The property is generated when types are syntactically representable, when you pass `.enabled`, or behind `where T: FullyIterableValue` for generics.

Stdlib defaults cannot be overridden from another module. There is no compile-time XCTest flag worth wiring up.

## License

MIT
