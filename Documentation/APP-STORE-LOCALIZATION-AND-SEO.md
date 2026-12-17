<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
# App Store ASO, English Tone-of-Voice & Global Localization Plan

## 1. English Tone of Voice & Copy Standards (Fruit Ninja Benchmark)
- **Kinetic, Verb-First Copy:** Lead with visceral verbs (*Slice*, *Cleave*, *Parry*, *Reap*, *Dodge*) — never passive UI prose.
- **Halloween Identity Over Generic Martial Arts:** Use **Crypt**, **Haunt**, **Ectoplasm**, and **Graveyard** instead of *Dojo* or *Sensei*.
- **Zero-Sentence Onboarding:** Mode rings and HUD elements must communicate rules in 2–4 words (`3 LIVES • NO BOMBS`, `90 SEC • NO BOMBS`, `60 SEC • POWERS`).

## 2. Apple App Store ASO Metadata (English — `en-US` / `en-GB` / `en-AU` / `en-CA`)

- **App Name (30 chars max):** `Pumkin Raid: Ghost Slicer` (25 chars)
- **Subtitle (30 chars max):** `Slice Pumpkins & Parry Bombs!` (29 chars)
- **Promotional Text (170 chars max):**
  `Wield the Ghost's Ectoplasm Sword! Chain 3X Blitz combos, parry cursed bombs with fast flicks, unleash Soul Harvest 2X Fever, and unlock Haunted Themes.`
- **Keywords (100 chars max, comma-separated, no spaces):**
  `fruit,slice,ninja,pumpkin,halloween,ghost,arcade,sword,slash,action,offline,casual,combo,candy,blade` (99 chars)
- **App Store Description (SEO Lead):**
  > **Unleash the Ghost's Ectoplasm Sword on All Hallows' Eve!**
  >
  > Cursed pumpkins are rising from the graveyard—and only your spectral blade can cleave them in two. Drag, flick, and slash across Classic, Zen, and Arcade modes in this ultra-responsive arcade slicer built for 120 FPS mobile, desktop, TV, and web play.
  >
  > **CORE ACTION**
  > - **CLASSIC:** 3 lives. Don't drop a pumpkin, dodge colliding hazards, and flick fast to **Parry Cursed Bombs** for +25 bonus points!
  > - **ZEN:** 90 seconds of pure bomb-free slicing flow.
  > - **ARCADE:** 60 seconds of high-speed chaos with Freeze Peppermints, 2X Green Candies, and Frenzy Candy Corn!
  > - **BOSS PUMPKINS & SOUL HARVEST:** Trigger `0.35×` slow-motion finishers and fill your Soul Harvest gauge for 2X Fever!

## 3. Expanding to All 40 Apple App Store Locales

Currently `PumkinRaidApp` ships **9 locales** (`de`, `en`, `es`, `fr`, `it`, `ja`, `ko`, `pt-BR`, `zh-Hans`) validated by `Scripts/validate-localizations.sh`.

To cover **all Apple App Store Connect storefronts**, stage localization in 3 tiers using `String Catalogs` (`Localizable.xcstrings`) or `.lproj` parity:

1. **Tier 1 — High-Revenue Storefronts (Already Live + Immediate Variants):**
   `en-US`, `en-GB`, `en-AU`, `en-CA`, `fr`, `fr-CA`, `de`, `es`, `es-MX`, `it`, `pt-BR`, `pt-PT`, `ja`, `ko`, `zh-Hans`, `zh-Hant`
2. **Tier 2 — European & Nordic Storefronts:**
   `nl`, `sv`, `da`, `nb` (`no`), `fi`, `pl`, `tr`, `el`, `cs`, `hu`, `ro`, `sk`, `hr`, `ca`, `uk`, `ru`
3. **Tier 3 — MENA & Southeast Asia Storefronts (with RTL layout support):**
   `ar` (enable `.environment(\.layoutDirection, .rightToLeft)`), `he`, `hi`, `id`, `ms`, `th`, `vi`

### Storefront ASO Rules
- Never machine-translate keywords literally; localize high-volume local arcade terms (e.g., `切り裂く` / `フルーツ` / `ハロウィン` in `ja`, `trancher` / `citrouille` in `fr`, `cortar` / `calabaza` in `es`).
- Keep `Scripts/validate-localizations.sh` running in CI on every PR to guarantee 100% key parity across all `.lproj` / `.xcstrings` tables.
