// swift-tools-version:6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "Vexil",

    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .watchOS(.v8),
    ],

    products: [
        .library(name: "Vexil", targets: [ "Vexil" ]),
    ],

    dependencies: [
        .package(url: "https://github.com/apple/swift-async-algorithms.git", from: "1.0.0"),
        .package(url: "https://github.com/nicklockwood/SwiftFormat.git", from: "0.60.1"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "600.0.0" ..< "604.0.0"),
    ],

    targets: [

        // Vexil

        .target(
            name: "Vexil",
            dependencies: [
                .target(name: "VexilMacros"),
                .product(name: "AsyncAlgorithms", package: "swift-async-algorithms"),
            ],
        ),
        .testTarget(
            name: "VexilTests",
            dependencies: [
                .target(name: "Vexil"),
            ],
        ),

        // Macros

        .macro(
            name: "VexilMacros",
            dependencies: [
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ],
        ),


    ],

    swiftLanguageModes: [
        .v6,
    ],

)

#if !os(Linux)

// MARK: - Vexillographer

// Vexillographer is not supported on Linux

package.products.append(
    .library(name: "Vexillographer", targets: [ "Vexillographer" ]),
)

package.targets.append(
    .target(
        name: "Vexillographer",
        dependencies: [
            .target(name: "Vexil"),
        ],
    ),
)

// MARK: - Macro Testing

// We can't disable macro validation using `swift test` so these are guaranteed to fail on Linux
package.targets.append(
    .testTarget(
        name: "VexilMacroTests",
        dependencies: [
            .target(name: "VexilMacros"),
            .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
        ],
    ),
)

// MARK: - Vexillographer Testing

package.targets.append(
    .testTarget(
        name: "VexillographerTests",
        dependencies: [
            .target(name: "Vexil"),
            .target(name: "Vexillographer"),
        ],
    ),
)

#endif
