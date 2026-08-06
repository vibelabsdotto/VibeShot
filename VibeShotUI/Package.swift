// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "VibeShotUI",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "VibeShotUI",
            targets: ["VibeShotUI"]
        ),
    ],
    dependencies: [
        .package(path: "../VibeShotCore")
    ],
    targets: [
        .target(
            name: "VibeShotUI",
            dependencies: ["VibeShotCore"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
    ]
)
