// swift-tools-version: 5.10

import PackageDescription
import CompilerPluginSupport

#if compiler(>=6.0)
let expansionTestSupport: Target.Dependency = .product(
    name: "SwiftSyntaxMacrosGenericTestSupport",
    package: "swift-syntax"
)
#else
let expansionTestSupport: Target.Dependency = .product(
    name: "SwiftSyntaxMacrosTestSupport",
    package: "swift-syntax"
)
#endif

let package = Package(
    name: "FullyIterable",
    platforms: [
        .macOS(.v10_15),
        .iOS(.v13),
        .tvOS(.v13),
        .watchOS(.v6),
        .macCatalyst(.v13),
    ],
    products: [
        .library(
            name: "FullyIterable",
            targets: ["FullyIterable"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "509.0.0"..<"610.0.0"),
    ],
    targets: [
        .macro(
            name: "FullyIterableMacros",
            dependencies: [
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftBasicFormat", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "FullyIterable",
            dependencies: ["FullyIterableMacros"]
        ),
        .executableTarget(
            name: "FullyIterableClient",
            dependencies: ["FullyIterable"]
        ),
        .testTarget(
            name: "FullyIterableTests",
            dependencies: [
                "FullyIterable",
                "FullyIterableMacros",
                expansionTestSupport,
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
            ]
        ),
    ]
)
