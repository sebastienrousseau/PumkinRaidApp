// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import SwiftCoreGames

/// Ethical cosmetic & theme bundle catalog for StoreKit 2 and milestone unlocks.
public struct CryptThemeProduct: Identifiable, Equatable, Sendable {
  public let id: String
  public let theme: StageTheme?
  public let title: String
  public let subtitle: String
  public let priceUSD: String
  public let unlockSlicesMilestone: Int?
  public let removesInterstitials: Bool

  public static let catalog: [CryptThemeProduct] = [
    CryptThemeProduct(
      id: "com.sebastienrousseau.pumkinraid.theme.graveyard",
      theme: .graveyardMoon,
      title: "Graveyard Moon",
      subtitle: "Free starter Halloween haunt",
      priceUSD: "FREE",
      unlockSlicesMilestone: 0,
      removesInterstitials: false
    ),
    CryptThemeProduct(
      id: "com.sebastienrousseau.pumkinraid.theme.mansion",
      theme: .autumnLantern,
      title: "Haunted Mansion Pack",
      subtitle: "Lantern Haunt theme + +12 combo bonus",
      priceUSD: "$1.99",
      unlockSlicesMilestone: 40,
      removesInterstitials: false
    ),
    CryptThemeProduct(
      id: "com.sebastienrousseau.pumkinraid.theme.winter",
      theme: .crystalCrypt,
      title: "Snowman Dodge Pack",
      subtitle: "Winter alpine backdrop + +15 combo bonus",
      priceUSD: "$1.99",
      unlockSlicesMilestone: 120,
      removesInterstitials: false
    ),
    CryptThemeProduct(
      id: "com.sebastienrousseau.pumkinraid.theme.duckling",
      theme: .crystalCrypt,
      title: "Ugly Duckling Meadow Pack",
      subtitle: "Storybook meadow backdrop + +15 combo bonus",
      priceUSD: "$1.99",
      unlockSlicesMilestone: 200,
      removesInterstitials: false
    ),
    CryptThemeProduct(
      id: "com.sebastienrousseau.pumkinraid.adfree",
      theme: nil,
      title: "Crypt Pass (Ad-Free)",
      subtitle: "Removes all forced interstitials permanently",
      priceUSD: "$2.99",
      unlockSlicesMilestone: nil,
      removesInterstitials: true
    ),
    CryptThemeProduct(
      id: "com.sebastienrousseau.pumkinraid.bundle.allthemes",
      theme: nil,
      title: "All-Haunts Master Bundle",
      subtitle: "All Themes, Blades & Ad-Free Crypt Pass",
      priceUSD: "$4.99",
      unlockSlicesMilestone: nil,
      removesInterstitials: true
    ),
  ]
}
