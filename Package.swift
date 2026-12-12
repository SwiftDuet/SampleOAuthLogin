// swift-tools-version: 6.4

import PackageDescription

let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ApproachableConcurrency"),
]

let package = Package(
    name: "SampleOAuthLogin",
    platforms: [.macOS(.v14)],
    traits: [
        .trait(
            name: "HotReloadable",
            description: """
            Shows the frontend from Vite's development server, at http://localhost:5173, rather than from \
            the cassette, so that it updates as it's edited, with Vite's hot module replacement. Scripts/HotRun.py \
            starts both.
            """
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/SwiftDuet/SwiftDuet.git", from: "0.6.0"),
    ],
    targets: [
        // The cassette target: Main.cassette, the pages of Sources/Frontend, which Scripts/Run.py packs, and
        // Main.cassette.c, which embeds it in the executable. Neither is committed: pack the cassette before building.
        .target(
            name: "FrontendCassette",
            dependencies: [
                .product(name: "Cassette", package: "SwiftDuet"),
            ]
        ),
        // The application's identity, which sd-cli bundle writes into AppIdentity.swift as Distribute.yaml's profile
        // says.
        .target(name: "SDBundlerMailbox"),
        .executableTarget(
            name: "SampleOAuthLogin",
            dependencies: [
                "SDBundlerMailbox",
                .product(name: "SwiftDuet", package: "SwiftDuet"),
                .product(name: "Cassette", package: "SwiftDuet"),
                .product(name: "LoopbackRedirect", package: "SwiftDuet"),
                "FrontendCassette",
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "SampleOAuthLoginTests",
            dependencies: ["SampleOAuthLogin"],
            swiftSettings: swiftSettings
        ),
    ]
)
