<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
# Ethical Monetization & Theme Pack Architecture

## 1. Design Source Inventory
Pumkin Raid has three distinct visual theme packs in the design archive (`pumpkin raid/Background` + `Theme 0..2`):
- **Theme 0 — Graveyard Moon (Free Starter Theme):** Classic moonlit graveyard backdrop (`background-wide-hd.jpg`), pumpkins, peppermint/candy power-ups, and Ghost hero.
- **Theme 1 — Haunted Mansion (`haunt-mansion-wide-hd.jpg` from `768X1024_Game_TH1.ai`):** Haunted silhouette mansion, bats, and pumpkin glow — unlockable via gameplay milestones OR instant unlock in the Starter Crypt Bundle.
- **Theme 2 — Winter Frost (`winter-frost-wide-hd.jpg` from `768X1024_Game_TH2.ai`):** Snow-covered alpine trail, snowballs, penguins, and Winter Snowman hero — ideal as a **Seasonal Winter Expansion Pack** (unlockable at 120 slices or purchasable as a cosmetic pack).
- **Theme 3 — Storybook Meadow (`The_Ugly_Duckling-1536x2048-Game_TH3.ai`):** Future seasonal fairy-tale event pack.

## 2. StoreKit 2 Product Catalog (Zero Pay-to-Win)
Every gameplay perk (`BladeStyle`, `DojoTheme`) remains **100% earnable through skill/slices** (`totalSliced` / `totalParries`), while IAPs offer instant cosmetic access, ad-free play, and seasonal bundles:

| Product ID | Type | Price Tier | Contents |
| :--- | :--- | :---: | :--- |
| `com.sebastienrousseau.pumkinraid.adfree` | Non-Consumable | $2.99 | Removes all forced interstitials permanently ("Crypt Pass") |
| `com.sebastienrousseau.pumkinraid.theme.mansion` | Non-Consumable | $1.99 | Instant unlock: Haunted Mansion Backdrop + Lantern Theme |
| `com.sebastienrousseau.pumkinraid.theme.winter` | Non-Consumable | $1.99 | Instant unlock: Winter Frost Backdrop + Crystal Crypt Theme + Frost Blade trail |
| `com.sebastienrousseau.pumkinraid.bundle.allthemes` | Non-Consumable | $4.99 | All Themes + All 4 Ectoplasm Blades + Ad-Free included |
| `com.sebastienrousseau.pumkinraid.revive` | Rewarded Ad (Free) | $0.00 | Optional "Watch to Revive (+1 Life)" once per Classic run |

## 3. Compliance Checklist
- **Restore Purchases:** Required button inside `CRYPT & SETTINGS` on iOS/iPadOS/macOS/tvOS.
- **Privacy & ATT:** Zero third-party tracking SDKs in Ad-Free / Apple Arcade builds; ATT prompt shown only if rewarded video mediation is enabled.
- **Linux / Desktop Releases:** Ship all earned themes unlocked via gameplay milestones (`0`, `40`, `120` slices) with zero store prompts.
