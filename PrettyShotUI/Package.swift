// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "PrettyShotUI",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "PrettyShotUI",
            targets: ["PrettyShotUI"]
        ),
    ],
    dependencies: [
        .package(path: "../PrettyShotCore")
    ],
    targets: [
        .target(
            name: "PrettyShotUI",
            dependencies: ["PrettyShotCore"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "PrettyShotUITests",
            dependencies: ["PrettyShotUI"]
        ),
    ]
)
