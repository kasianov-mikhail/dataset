// swift-tools-version: 6.2

import Foundation
import PackageDescription

let scoutDBSeedPath = ProcessInfo.processInfo.environment["SCOUT_DB_SEED_PATH"]

let package = Package(
    name: "Dataset",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "scout-seed", targets: ["ScoutSeed"]),
    ],
    dependencies: [
        .package(path: ProcessInfo.processInfo.environment["SCOUT_SEED_SCOUT_PATH"] ?? "../scout", traits: ["AggregateSeeding"]),
        scoutDBSeedPath.map { .package(name: "scout-db", path: $0) }
            ?? .package(url: "https://github.com/kasianov-mikhail/scout-db.git", from: "0.5.2"),
    ],
    targets: [
        .executableTarget(
            name: "ScoutSeed",
            dependencies: [
                .product(name: "NativeConnector", package: "scout"),
                .product(name: "ScoutDB", package: "scout-db"),
            ]
        ),
        .testTarget(
            name: "ScoutSeedTests",
            dependencies: [
                "ScoutSeed",
                .product(name: "ScoutDBTesting", package: "scout-db"),
            ]
        ),
    ]
)
