// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "PumkinRaidWeb",
  platforms: [.macOS(.v14)],
  products: [
    .executable(name: "PumkinRaidWeb", targets: ["PumkinRaidWeb"])
  ],
  dependencies: [
    .package(url: "https://github.com/sebastienrousseau/SwiftCoreGames.git", from: "0.0.21"),
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", from: "0.0.4"),
    .package(url: "https://github.com/swiftwasm/JavaScriptKit.git", exact: "0.56.1"),
  ],
  targets: [
    .executableTarget(
      name: "PumkinRaidWeb",
      dependencies: [
        .product(name: "SwiftCoreGames", package: "SwiftCoreGames"),
        .product(name: "SwiftCore", package: "SwiftCore"),
        .product(name: "JavaScriptKit", package: "JavaScriptKit"),
        .product(name: "JavaScriptEventLoop", package: "JavaScriptKit"),
      ]
    )
  ]
)
