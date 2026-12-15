// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "PumkinRaidLinux",
  platforms: [.macOS(.v14)],
  products: [
    .executable(name: "pumkin-raid", targets: ["PumkinRaidLinux"])
  ],
  dependencies: [
    .package(url: "https://github.com/sebastienrousseau/GameEngineLib.git", from: "0.0.11"),
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", from: "0.0.4"),
  ],
  targets: [
    .systemLibrary(
      name: "CSDL2",
      pkgConfig: "sdl2",
      providers: [
        .apt(["libsdl2-dev"]),
        .brew(["sdl2"]),
      ]
    ),
    .executableTarget(
      name: "PumkinRaidLinux",
      dependencies: [
        "CSDL2",
        .product(name: "GameEngineLib", package: "GameEngineLib"),
        .product(name: "SwiftCore", package: "SwiftCore"),
      ]
    ),
  ]
)
