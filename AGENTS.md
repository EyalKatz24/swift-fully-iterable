# FullyIterable for AI assistants

Paste this into project rules or `AGENTS.md` so assistants use the API correctly.

## Package

- **Module:** `import FullyIterable`
- **API:** `@FullyIterable`, `FullyIterableValue`, `FullyIterableRepresentativeCases`

## Valid usage

- Attach **`@FullyIterable` only to `enum` declarations**.
- `@MainActor` (and other global-actor) enums: Swift 6.2+ gets `extension Foo: @MainActor CaseIterable`. Swift 5.10 to 6.1 gets `@MainActor extension Foo: CaseIterable`. Do not mark generated `allCases` `nonisolated`. Do not tell 5.10 apps to write isolated-conformance syntax.
- Enums **without** associated values become normal `CaseIterable`. Do not generate extra members by hand.
- Enums **with** associated values always get `static func allCases(...)`. A parameter gets `= .allCasesDefaultValue` only when the type is treated as `FullyIterableValue` (stdlib defaults, collections, optionals) or the user passed `representativeCases: .enabled`. Custom classes, existentials, recursive `Self`, and generic parameters of the enum or an enclosing type stay required.
- The `allCases` property and `allCases(...)` function share a name on purpose. `Type.allCases` is `CaseIterable`. `Type.allCases(label:)` is the factory. They do not collide.
- Parameterless `allCases` is emitted when:
  - every associated type is syntactically representable (stdlib defaults, collections, optionals, tuples, closures, metatypes, `Void`, or a generic parameter of the enum or an enclosing type), or
  - the user writes `@FullyIterable(representativeCases: .enabled)` after custom types conform to `FullyIterableValue`.
- Custom associated-value types must implement `static var allCasesDefaultValue: Self { get }`. That is the only witness.
- Nested enums that capture an enclosing generic parameter get the same constrained `allCases` as `enum Kind<T>` on Swift 6+. On 5.10 the enclosing parameter is not visible. Use `allCases(...)` or put the generic on the enum.
- Tests and SwiftUI previews call `allCases` or `allCases(...)`. Override `allCasesDefaultValue` on types that would crash or do real work. Do not try to detect XCTest or SwiftUI Preview context.

## Invalid usage (do not suggest)

| Situation | Why |
| --- | --- |
| Macro on a struct, class, actor, or protocol | Error. Enums only. |
| Mutable `static var` witnesses for `FullyIterableValue` | Data race. The protocol is get-only. |
| Downstream `extension String: FullyIterableValue` | Conflicting conformance. Pass explicit values instead. |
| Assuming `Enum.allCases` exists for custom associated types | Macros cannot see conformances. Use `allCases(...)` or `representativeCases: .enabled`. |
| Requiring `Sendable` on associated values | Not required and excludes valid reference types. |
| `allTestCases`, `allPreviewCases`, `allCasesTestValue`, or `allCasesPreviewValue` | Those APIs do not exist. Use `allCases` / `allCases(...)` and `allCasesDefaultValue`. |
| Runtime environment-variable switching for tests/previews | Unsupported. Use `allCases` or `allCases(...)`. |

## Collision rules

- Preserve user-written `allCases` and `allCases(...)` when the user is **keeping** them on purpose.
- When the user asks to **migrate** handwritten exhaustive lists, follow [`MIGRATION.md`](MIGRATION.md). Delete those members after attaching `@FullyIterable`. Leaving them makes the macro skip generation.
- Do not add a second `CaseIterable` conformance.
- Do not generate duplicate declarations.

## Naming

Parameter names are `caseName` for a single unlabeled value, otherwise `caseName + LabelOrType`, with `id` → `ID` acronyms and numeric disambiguation. Do not invent alternate names.

## Macro errors and warnings (exact messages)

1. **`'@FullyIterable' can only be attached to an enum`**
2. **`'representativeCases' must be '.automatic', '.enabled', or '.disabled'`**
3. **`'@FullyIterable' will not generate 'allCases' because it is already declared`**
4. **`'@FullyIterable' will not generate 'allCases(...)' because a function named 'allCases' is already declared`**
5. **`'@FullyIterable' will not add a 'CaseIterable' conformance because this enum already declares one`**
6. **`'@FullyIterable' cannot synthesize 'CaseIterable' on an associated-value enum unless representative-value conveniences are generated`**
7. **`'@FullyIterable' cannot generate 'allCases' for recursive associated values, even when 'representativeCases' is '.enabled'`**

## Migration

When the user asks to replace handwritten `allCases` / manual `CaseIterable` on associated-value enums, follow **MIGRATION.md**. Do not invent APIs.

For examples and the design rationale, see the package **README**.
