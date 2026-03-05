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
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "1.16.1"),
        .package(url: "https://github.com/featurama-app/featurama-swift.git", exact: "0.3.0"),
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.9.0")
    ],
    targets: [
        // Core Business Logic
        .target(
            name: "PrettyShotCore",
            dependencies: [],
            path: "PrettyShotCore/Sources/PrettyShotCore",
            resources: [
                .process("Resources")
            ],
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
                .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
                .product(name: "FeaturamaSdk", package: "featurama-swift"),
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "PrettyShotMac/Sources",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),

    ]
)
