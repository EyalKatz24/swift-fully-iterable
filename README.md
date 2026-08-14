# FullyIterable

[![Swift](https://img.shields.io/badge/Swift-5.10+-orange.svg)](https://swift.org)
[![SPM](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](https://swift.org/package-manager)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**Enum + associated values + CaseIterable = FullyIterable ✨**

Swift’s `CaseIterable` only works when every case is a bare name. A single associated value takes the whole enum off the table. `@FullyIterable` restores an iterable API without reflection, without runtime tricks, and without asking you to maintain a handwritten list.

```swift
import FullyIterable

@FullyIterable
enum ScreenState {
    case loading
    case content(Content)
    case failure(message: String)
}

ScreenState.allCases(
    content: previewContent,
    failureMessage: "Unavailable"
)
```

## Requirements

- **Swift 5.10+** toolchain (macros). Apps on 5.10, 6.0, and 6.2+ all resolve and compile this package.
- **Platforms:** iOS 13+, macOS 10.15+, tvOS 13+, watchOS 6+, Mac Catalyst 13+

| Client compiler | What you get |
| --- | --- |
| **Swift 5.10 ..< 6.0** | Full API. `CaseIterable` is a normal extension. `@MainActor` enums get `@MainActor extension Foo: CaseIterable`. |
| **Swift 6.0 ..< 6.2** | Same API and the same `@MainActor` extension shape as 5.10. Swift 6 isolation checking applies to *your* code, not to extra package diagnostics. |
| **Swift 6.2+** | Same API. `@MainActor` enums get an isolated conformance: `extension Foo: @MainActor CaseIterable`. |

The public API does not change across these versions. The macro picks the `CaseIterable` spelling that the **app’s** compiler accepts, so 5.10 projects are not forced onto 6.2 syntax and 6.2+ projects are not left with a `CaseIterable` isolation error.

Generated members otherwise use Swift 5.9 syntax (`package` access, `allCases` / `allCases(...)`).

## Install

1. **File → Add Package Dependencies...**
2. Paste `https://github.com/EyalKatz24/swift-fully-iterable.git`
3. Add **FullyIterable** to your target

Or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/EyalKatz24/swift-fully-iterable.git", from: "1.0.0")
]
```

```swift
.product(name: "FullyIterable", package: "swift-fully-iterable")
```

### Using with AI coding assistants

Copy [`AGENTS.md`](AGENTS.md) into your app’s agent rules so assistants do not invent `allCases` for custom associated types or suggest mutable `FullyIterableValue` witnesses.

## 1. Normal `CaseIterable` enums

If the enum has no associated values, `@FullyIterable` adds a normal `CaseIterable` conformance and stops there. The compiler synthesizes `allCases` exactly as if you had written it yourself.

```swift
@FullyIterable
enum Tab {
    case home, profile, settings
}

Tab.allCases // [.home, .profile, .settings]
```

No extra members are generated.

## 2. Associated-value enums

If any case has a parameter clause, the macro always generates an explicit factory. Parameters are every associated value needed to construct one instance of every case, in source order.

```swift
@FullyIterable
enum ScreenDestination {
    case home
    case profile(UserProfile)
    case article(id: ArticleID)
    case settings(section: SettingsSection)
    case error(message: String, retryCount: Int)
}

ScreenDestination.allCases(
    profile: profile,
    articleID: articleID,
    settingsSection: section,
    errorMessage: "Failed",
    errorRetryCount: 0
)
```

## 3. Explicit `allCases(...)`

The generated function is always available, even when representative values are not. Pass real values for previews, tests, or production snapshots.

Parameters whose types are treated as `FullyIterableValue` (stdlib defaults, collections, optionals, or custom types with `representativeCases: .enabled`) get `= .allCasesDefaultValue`. Custom classes, existentials, recursive `Self`, and generic parameters (including those captured from an enclosing type) stay required so the expansion type-checks. You can override only the arguments you care about:

```swift
ScreenState.allCases(content: previewContent)
```

That does not collide with the `allCases` property. `ScreenState.allCases` is the `CaseIterable` witness; `ScreenState.allCases(content:)` is the factory. Generic associated values stay required so `Box<Unconforming>.allCases(value:)` still type-checks. Pass `representativeCases: .disabled` if you want every argument required.

Labels on the enum cases are preserved at the construction site. The *function* parameter names follow the [naming algorithm](#naming-algorithm) so collisions stay readable and stable.

## 4. Automatic representative values

When every associated-value type can supply a value — either a `FullyIterableValue` this package can see syntactically, or a value the macro can synthesize — you also get parameterless `allCases`:

```swift
@FullyIterable
enum NetworkState {
    case idle
    case loading(progress: Double)
    case failed(message: String)
}

NetworkState.allCases
// [.idle, .loading(progress: 0), .failed(message: "")]
```

The explicit function remains available so you can override any value.

## 5. Custom `FullyIterableValue` conformances

```swift
struct Content: FullyIterableValue {
    var title: String

    static var allCasesDefaultValue: Content {
        Content(title: "")
    }
}

@FullyIterable(representativeCases: .enabled)
enum ScreenState {
    case loading
    case content(Content)
    case failure(message: String)
}
```

`allCasesDefaultValue` is the only witness. Override it on types that would crash or do real work when `allCases` is read in tests or SwiftUI previews.

Macros cannot see conformances of arbitrary types. After you add `FullyIterableValue` to a custom type, pass `representativeCases: .enabled` so parameterless `allCases` is generated. See [limitations](#limitations-and-design-decisions).

Without that conformance, the associated value stays required. Representable parameters still get defaults:

```swift
struct UserProfile {
    var name: String
}

@FullyIterable
enum Destination {
    case home
    case profile(UserProfile)
    case article(id: String)
}

Destination.allCases(profile: UserProfile(name: "Ada"))
// [.home, .profile(UserProfile(name: "Ada")), .article(id: "")]
```

## 6. Standard-library defaults

`String`, `Bool`, every standard integer and floating-point type, `Character`, and other safe standard-library types already conform. Common enums work immediately.

Collections and optionals conform without requiring their element type to conform: the default is `[]`, `[:]`, or `nil`.

You **cannot** replace this package’s conformance for `String` or `Int` in another module. That is a Swift orphan-rule limitation, not a missing feature. Customize those values by passing them to `allCases(...)`.

## 7. Tests and SwiftUI previews

Tests and previews use the same APIs as everything else: `allCases` when representative values are enough, or `allCases(...)` when you have fixtures.

```swift
#expect(
    ScreenState.allCases(
        content: Content(title: "Hello"),
        failureMessage: "Unavailable"
    ).map(\.title) == ["loading", "Hello", "Unavailable"]
)
```

```swift
#Preview("every screen") {
    ForEach(Array(ScreenState.allCases.enumerated()), id: \.offset) { _, state in
        ScreenView(state: state)
    }
}
```

There is no implicit test or preview context. Override `allCasesDefaultValue` on types that would crash or do real work (network clients, file handles, force-unwrapped URLs). For a specific fixture, pass it to `allCases(...)`.

## 8. Concurrency guarantees

- `FullyIterableValue` is **get-only**. There is no shared mutable static state.
- Representative values are computed when you ask for them and are not cached by the package.
- The protocol does **not** require `Sendable`. Ordinary classes and other non-`Sendable` associated values are allowed.
- Generated functions are synchronous, deterministic, and free of force-unwraps, force-casts, locks, and `@unchecked Sendable`.
- Mutable `static var` protocol requirements are a Swift 6 data-race error. That proposed surface API was rejected.

## 9. Limitations and design decisions

These questions were investigated against Swift 5.9 through current Swift before the API was locked.

### 1. Can a macro emit `allCases` only when every associated type conforms to `FullyIterableValue`?

**Not safely possible** for arbitrary concrete types.

Macros expand from syntax. They cannot ask the type checker whether `UserProfile` conforms to a protocol. An unconditionally generated `static var allCases` that reads `.allCasesDefaultValue` fails to type-check the *enum* when any type does not conform. Constraining a non-generic extension with `where UserProfile: FullyIterableValue` is not legal Swift. Same-type generic tricks (`<T: FullyIterableValue> where T == UserProfile`) are an error when the constraint is unsatisfiable, and they become an error in the Swift 6 language mode even when it is satisfiable.

**What this package does**

- Always generate `allCases(...)`.
- Generate parameterless `allCases` when every associated type is *syntactically* representable, or when you pass `representativeCases: .enabled`.
- For generic enums, emit a constrained extension: `extension Box: CaseIterable where T: FullyIterableValue`. Nested enums that capture an enclosing generic parameter use the same rule: `struct Wrapper<T> { enum Kind { case value(T) } }` becomes `extension Kind: CaseIterable where T: FullyIterableValue`. That *is* fully supported on compilers that provide macro lexical context (Swift 6+). Swift 5.10 cannot see enclosing generic parameters, so those nested enums follow the unknown-name rule; put the generic on the enum or call `allCases(...)`. An enum nested in an `extension` of a generic type also cannot see those parameters in syntax. File-level `typealias`es and parameter packs are not special-cased.

### 2. Can `FullyIterableValue` have mutable `static` `get set` witnesses?

**Not safely possible.**

A stored `static var` is nonisolated global mutable state. Under complete concurrency checking it is a warning; in the Swift 6 language mode it is an error. Hiding a lock, using `@unchecked Sendable`, or crashing on conflict would violate the package’s safety rules.

Witnesses are immutable computed properties.

### 3. Should `FullyIterableValue` require `Sendable`?

**No.**

Generated APIs do not hop isolation domains or store values in shared mutable state. Requiring `Sendable` would exclude ordinary reference types that are safe to construct at the call site.

### 4. Can standard-library defaults be overridden by clients?

**Not safely possible.**

This package may conform `String` to `FullyIterableValue` (the protocol is ours; the type is the standard library). A downstream module cannot add a second conformance and cannot replace our witness table. Pass explicit values to `allCases(...)` to customize them.

### 5. Can test-target context be detected automatically?

**Not safely possible.**

SwiftPM cannot inject a compile-time flag into *your* test targets. Runtime `XCTest` / environment-variable checks are brittle and were rejected. Call `allCases` or `allCases(...)` with fixtures.

### 6. Can SwiftUI Preview context be detected automatically?

**Not safely possible.**

There is no supported compile-time preview flag. `XCODE_RUNNING_FOR_PREVIEWS` is a runtime environment variable. Previews use the same `allCases` / `allCases(...)` APIs. Override `allCasesDefaultValue` on types that would crash in a preview.

### 7. Can `@FullyIterable` add `CaseIterable` from Swift 5.9 onward?

**Supported with constraints.**

SE-0402 extension macros shipped in Swift 5.9 and replaced the short-lived `conformance` role. This package uses `@attached(extension, conformances: CaseIterable)`, which is the supported public API. Building the plugin requires **Swift 5.10+**; generated members are Swift 5.9 syntax. Isolated global-actor `CaseIterable` conformances require **Swift 6.2+** and are selected at expansion time from the client compiler.

For enums with no associated values, the generated extension is empty and the compiler synthesizes `allCases`. For representable associated-value enums, the generated `static var allCases: [Self]` witnesses `CaseIterable`.

### 8. Do Swift 5.9, 5.10, Swift 6, and current Swift need compatibility strategies?

**Supported with constraints.**

| Area | Strategy |
| --- | --- |
| Tools / SPM | `swift-tools-version: 5.10` |
| Generated Swift | 5.9 syntax; Swift 6.2+ isolated conformances only when the client compiler is 6.2+ |
| `package` access | Emitted when the enum is `package` (SE-0386, Swift 5.9) |
| Concurrency | Get-only witnesses; no language-mode ifdefs |
| Swift 6 `CaseIterable` on associated-value enums | Added only when `allCases` is generated |
| `@MainActor` enums | 6.2+: `extension Foo: @MainActor CaseIterable`. 5.10–6.1: `@MainActor extension Foo: CaseIterable` |
| swift-syntax | `"509.0.0"..<"610.0.0"` |

## Naming algorithm

For each associated value, in source order:

1. If the case has exactly one unlabeled value, the parameter is the case name: `profile(UserProfile)` → `profile`.
2. Otherwise the name is the case name plus a capitalized component:
   - the external label, when present: `article(id:)` → `articleID`;
   - otherwise a type-derived name: `comparison(Int, Int)` → `comparisonInt`, `comparisonInt2`.
3. `id`, `url`, and other common acronyms stay acronyms (`articleID`, not `articleId`).
4. Duplicates are resolved left-to-right: first keep the name, then try a type-derived suffix, then `2`, `3`, …
5. Swift keywords are escaped after collision resolution: `default(Int)` → `` allCases(`default`:) ``.

Adding a case at the end never renames earlier parameters.

## Collision rules

| Existing declaration | Macro behavior |
| --- | --- |
| `CaseIterable` on a no-payload enum | Warning; nothing generated |
| `CaseIterable` on an associated-value enum | Warning; `allCases(...)` is still generated |
| `static var allCases` | Warning; the property is preserved |
| `static func allCases(...)` | Warning; the function is preserved |

The macro never emits a duplicate declaration.

## Access control

Generated members use the enum’s access level: `public`, `package`, `fileprivate`, `private`, or implicit `internal`.

Global-actor enums (`@MainActor` and custom `*Actor` attributes) get a `CaseIterable` conformance that matches the client compiler: isolated `extension Foo: @MainActor CaseIterable` on Swift 6.2+, and `@MainActor extension Foo: CaseIterable` on Swift 5.10–6.1. Marking `allCases` `nonisolated` would be invalid on 6.2+: constructing a global-actor type from a nonisolated context does not type-check.

The macro cannot see the access level of associated-value types. If you write `public enum` with an internal associated type, Swift will reject the generated `public` signature. Narrow the enum, or widen the associated type.

## What the macro can synthesize without `FullyIterableValue`

- Optionals → `nil`
- Arrays, sets, dictionaries → empty
- `Void` / `()` → `()`
- Metatypes → `Type.self`
- Function types whose result is `Void` or representable → a no-op or constant closure (generated parameters are `@escaping`, matching enum storage)
- Tuples of representable types
- The enum’s own generic parameters, via a constrained extension

Existentials (`any P`), protocol compositions, and recursive `Self` associated values are not synthesized. Use `allCases(...)`.

## License

MIT
