// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "VibeShot",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        // Libraries
        .library(name: "VibeShotCore", targets: ["VibeShotCore"]),
        .library(name: "VibeShotUI", targets: ["VibeShotUI"]),

        // Executables
        .executable(name: "VibeShotMac", targets: ["VibeShotMac"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "1.16.1"),
        .package(url: "https://github.com/featurama-app/featurama-swift.git", exact: "0.3.0"),
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.9.0")
    ],
    targets: [
        // Core Business Logic
        .target(
            name: "VibeShotCore",
            dependencies: [],
            path: "VibeShotCore/Sources/VibeShotCore",
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // Shared UI Components
        .target(
            name: "VibeShotUI",
            dependencies: ["VibeShotCore"],
            path: "VibeShotUI/Sources/VibeShotUI",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // macOS App
        .executableTarget(
            name: "VibeShotMac",
            dependencies: [
                "VibeShotCore",
                "VibeShotUI",
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
                .product(name: "FeaturamaSdk", package: "featurama-swift"),
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "VibeShotMac/Sources",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

        // Tests
        .testTarget(
            name: "VibeShotCoreTests",
            dependencies: ["VibeShotCore"],
            path: "VibeShotCore/Tests/VibeShotCoreTests"
        ),

    ]
)
