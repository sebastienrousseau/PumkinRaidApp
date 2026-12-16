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
    .package(url: "https://github.com/sebastienrousseau/GameEngineLib.git", from: "0.0.17"),
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", from: "0.0.4"),
  ],
  targets: [
    .executableTarget(
      name: "PumkinRaidApp",
      dependencies: [
        .product(name: "GameEngineLib", package: "GameEngineLib"),
        .product(name: "SwiftCore", package: "SwiftCore"),
      ],
      resources: [.process("Resources")]
    ),
    .testTarget(
      name: "PumkinRaidAppTests",
      dependencies: ["PumkinRaidApp", .product(name: "GameEngineLib", package: "GameEngineLib")]
    ),
  ]
)
