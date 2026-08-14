# Migrate handwritten `allCases` to FullyIterable

Paste this file into Cursor, ChatGPT, or your agent rules, then ask:

> Migrate our associated-value enums that manually implement `allCases` or `CaseIterable` to `@FullyIterable`. Follow this prompt. Do not invent APIs.

Read [`AGENTS.md`](AGENTS.md) for the public API. The README has examples.

---

## You are migrating an existing Swift codebase

The app already lists every case of associated-value enums by hand. Typical shapes:

```swift
enum ScreenState: CaseIterable {
    case loading
    case content(Content)
    case failure(message: String)

    static var allCases: [ScreenState] {
        [
            .loading,
            .content(.placeholder),
            .failure(message: "")
        ]
    }
}
```

Also look for:

- `static let allCases`, `static let all`, `static var cases`, `static var previewCases`
- An `extension Foo: CaseIterable` whose `allCases` is a literal array
- A helper like `static var allDestinations: [Destination]` that exists only to enumerate cases

`CaseIterable` does not synthesize once a case has a payload. That is why this list exists. `@FullyIterable` replaces it.

## Do not touch

- Payload-free enums that already use compiler-synthesized `CaseIterable`. Leave them, unless the user asked to mark them `@FullyIterable` for consistency.
- An `allCases` (or similar) that is **intentionally a subset** (only visible tabs, only debug screens). FullyIterable enumerates every case. Keep that filter as a separate property with a different name.
- An array whose **order is load-bearing and different from source order**. Generated `allCases` follows case declaration order. If product order must stay custom, keep a named list such as `static let displayOrder` and still migrate the exhaustive `CaseIterable` surface if there is one.
- Recursive associated values (`indirect enum`, `case node(Self)`). Those get `allCases(...)` only. Do not promise a parameterless `allCases`.

## Steps (do all of them)

1. Add the FullyIterable package if it is missing. `import FullyIterable` in files you change.
2. Attach `@FullyIterable` to the enum. Payload-only stdlib / collection / optional associated types use the default `.automatic`. Custom associated types that should still have parameterless `allCases` need `FullyIterableValue` plus `@FullyIterable(representativeCases: .enabled)`.
3. **Delete** the handwritten `static var allCases` / `static func allCases` / stand-in array, and delete a handwritten `CaseIterable` on the enum or in an extension. If you leave them, the macro warns and keeps them. That is not a migration.
4. Add `FullyIterableValue` on **your** payload types when you want `Enum.allCases` with no arguments. The only witness is `static var allCasesDefaultValue: Self { get }`. Reuse the dummy you already used in the old array (`.placeholder`, empty title, `""`). Get-only. No `Sendable` requirement. No `extension String: FullyIterableValue`.
5. Update call sites:
   - Exhaustive lists, previews, `ForEach` over every case → `Enum.allCases` when the property exists, otherwise `Enum.allCases(...)`.
   - One specific fixture → `Enum.allCases(content: realContent)` (override only the parameters you care about).
   - Do not add `allTestCases`, `allPreviewCases`, or environment-variable switching.
6. `@MainActor` (and other global-actor) enums keep their actor attribute. Do not mark generated `allCases` `nonisolated`. Do not write `extension Foo: @MainActor CaseIterable` by hand on Swift 5.10.
7. Build. Fix type errors. Custom associated types without `FullyIterableValue` stay required on `allCases(...)`. That is expected.

## Policy cheat sheet

| Associated types | Attribute | Call site |
| --- | --- | --- |
| Only stdlib, collections, optionals, tuples, `Void`, closures, metatypes | `@FullyIterable` | `Enum.allCases` |
| Your types, and you want parameterless `allCases` | Conform them, then `@FullyIterable(representativeCases: .enabled)` | `Enum.allCases` |
| Your types, and you always pass fixtures | `@FullyIterable` | `Enum.allCases(profile: fixture)` |
| Recursive `Self` | `@FullyIterable` | `Enum.allCases(...)` only |

## Done when

- Every migrated enum has `@FullyIterable` and **no** handwritten exhaustive case list under `allCases` / `CaseIterable`.
- Previews and tests still compile. They use `allCases` or `allCases(...)`.
- You did not invent APIs. You did not conform stdlib types in the app target.

If something is ambiguous (subset vs exhaustive, custom order), ask. Do not guess.
