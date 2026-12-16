import SpriteKit

#if os(iOS) || os(tvOS)
  import UIKit
#elseif os(macOS)
  import AppKit
#endif

extension Bundle {
  static var pumkinRaidResources: Bundle {
    #if SWIFT_PACKAGE
      .module
    #else
      .main
    #endif
  }
}

@MainActor
enum AssetLoader {
  static func imageURL(_ name: String) -> URL? {
    let bundle = Bundle.pumkinRaidResources
    let hdName = hdAlias(for: name)
    return bundle.url(forResource: hdName, withExtension: "png", subdirectory: "Images/HD")
      ?? bundle.url(forResource: hdName, withExtension: "jpg", subdirectory: "Images/HD")
      ?? bundle.url(forResource: name, withExtension: "png", subdirectory: "Images")
      ?? bundle.url(forResource: name, withExtension: "png", subdirectory: "Images/Adaptive")
      ?? bundle.url(forResource: name, withExtension: "jpg", subdirectory: "Images/Adaptive")
      ?? bundle.url(forResource: name, withExtension: "png")
      ?? bundle.url(forResource: name, withExtension: "jpg")
  }

  private static func hdAlias(for name: String) -> String {
    switch name {
    case "phantom": "phantom-hd"
    case "pumpkin1": "pumpkin-hd"
    case "pumpkin_piece1": "pumpkin-half-left-hd"
    case "pumpkin_piece2": "pumpkin-half-right-hd"
    case "sweet1": "sweet1-hd"
    case "sweet2": "sweet2-hd"
    case "sweet3": "sweet3-hd"
    case "background-wide": "background-wide-hd"
    case "splash-backdrop-tablet", "splashscreen-tablet": "splash-wide-hd"
    case "gameover-backdrop-tablet", "gameover-tablet": "gameover-wide-hd"
    case "gameovertext1": "gameover-banner-hd"
    case "leaderboard-panel": "panel-hd"
    case "raid-primary-button-v2": "button-primary-hd"
    case "raid-secondary-button-v2": "button-secondary-hd"
    default: name + "-hd"
    }
  }

  #if os(iOS) || os(tvOS)
    static func image(_ name: String) -> UIImage? {
      guard let url = imageURL(name) else { return nil }
      return UIImage(contentsOfFile: url.path)
    }
  #elseif os(macOS)
    static func image(_ name: String) -> NSImage? {
      guard let url = imageURL(name) else { return nil }
      return NSImage(contentsOf: url)
    }
  #endif

  static func texture(_ name: String) -> SKTexture {
    #if os(iOS) || os(tvOS)
      guard let image = image(name) else { return SKTexture() }
      return SKTexture(image: image)
    #elseif os(macOS)
      guard let image = image(name) else { return SKTexture() }
      return SKTexture(image: image)
    #endif
  }
}
