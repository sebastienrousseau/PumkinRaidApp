// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "PumkinRaidLinux",
  platforms: [.macOS(.v14)],
  products: [
    .executable(name: "pumkin-raid", targets: ["PumkinRaidLinux"])
  ],
  dependencies: [
    .package(url: "https://github.com/sebastienrousseau/SwiftCoreGames.git", .upToNextMinor(from: "0.0.23")),
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", .upToNextMinor(from: "0.2.0")),
  ],
  targets: [
    .systemLibrary(
      name: "CSDL2",
      pkgConfig: "sdl2 SDL2_image SDL2_ttf SDL2_mixer",
      providers: [
        .apt(["libsdl2-dev", "libsdl2-image-dev", "libsdl2-ttf-dev", "libsdl2-mixer-dev"]),
        .brew(["sdl2", "sdl2_image", "sdl2_ttf", "sdl2_mixer"]),
      ]
    ),
    .executableTarget(
      name: "PumkinRaidLinux",
      dependencies: [
        "CSDL2",
        .product(name: "SwiftCoreGames", package: "SwiftCoreGames"),
        .product(name: "SwiftCore", package: "SwiftCore"),
      ]
    ),
  ]
)
