// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NetWave",
    platforms: [
        .macOS(.v12), .iOS(.v15), .tvOS(.v15), .watchOS(.v8), .visionOS(.v1),
    ],
    products: [
        .library(name: "NetWave", targets: ["NetWave"])
    ],
    targets: [
        .target(name: "NetWave"),
        .testTarget(name: "NetWaveTests", dependencies: ["NetWave"]),
    ]
)
