// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "PrettyShot",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        // Libraries
        .library(name: "PrettyShotCore", targets: ["PrettyShotCore"]),
        .library(name: "PrettyShotUI", targets: ["PrettyShotUI"]),

        // Executables
        .executable(name: "PrettyShotMac", targets: ["PrettyShotMac"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "1.16.1")
    ],
    targets: [
        // Core Business Logic
        .target(
            name: "PrettyShotCore",
            dependencies: [],
            path: "PrettyShotCore/Sources/PrettyShotCore",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // Shared UI Components
        .target(
            name: "PrettyShotUI",
            dependencies: ["PrettyShotCore"],
            path: "PrettyShotUI/Sources/PrettyShotUI",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // macOS App
        .executableTarget(
            name: "PrettyShotMac",
            dependencies: [
                "PrettyShotCore",
                "PrettyShotUI",
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts")
            ],
            path: "PrettyShotMac/Sources",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // Tests
        .testTarget(
            name: "PrettyShotCoreTests",
            dependencies: ["PrettyShotCore"],
            path: "PrettyShotCore/Tests/PrettyShotCoreTests"
        ),
        .testTarget(
            name: "PrettyShotUITests",
            dependencies: ["PrettyShotUI"],
            path: "PrettyShotUI/Tests/PrettyShotUITests"
        ),
    ]
)
