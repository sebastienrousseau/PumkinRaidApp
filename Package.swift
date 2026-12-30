// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "PumkinRaidApp",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
    .tvOS(.v17),
  ],
  products: [
    .executable(name: "PumkinRaidApp", targets: ["PumkinRaidApp"]),
  ],
  dependencies: [
    .package(url: "https://github.com/sebastienrousseau/SwiftCoreGames.git", .upToNextMinor(from: "0.0.23")),
    .package(url: "https://github.com/sebastienrousseau/SwiftCoreWave.git", .upToNextMinor(from: "0.0.8")),
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", .upToNextMinor(from: "0.2.0")),
  ],
  targets: [
    .executableTarget(
      name: "PumkinRaidApp",
      dependencies: [
        .product(name: "SwiftCoreGames", package: "SwiftCoreGames"),
        .product(name: "SwiftCoreWave", package: "SwiftCoreWave"),
        .product(name: "SwiftCore", package: "SwiftCore"),
      ],
      resources: [.process("Resources")]
    ),
    .testTarget(
      name: "PumkinRaidAppTests",
      dependencies: ["PumkinRaidApp", .product(name: "SwiftCoreGames", package: "SwiftCoreGames")]
    ),
  ]
)
