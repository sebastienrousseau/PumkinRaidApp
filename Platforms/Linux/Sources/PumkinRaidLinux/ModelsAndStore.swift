// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import CSDL2
import Foundation
import GameEngineLib

enum AppScreen {
  case menu
  case playing
  case gameOver
}

enum InputDevice {
  case pointer
  case keyboard
  case gamepad
}

enum ColorAssistMode: Int, Codable, CaseIterable {
  case standard = 0
  case deuteranopia = 1
  case protanopia = 2
  case tritanopia = 3

  var label: String {
    switch self {
    case .standard: "STANDARD"
    case .deuteranopia: "DEUTERANOPIA"
    case .protanopia: "PROTANOPIA"
    case .tritanopia: "TRITANOPIA"
    }
  }
}

struct GhostSample: Codable, Equatable {
  let x: Double
  let y: Double
}

struct ManagedTexture {
  let pointer: OpaquePointer
  let width: Int32
  let height: Int32

  var aspect: Double {
    guard height > 0 else { return 1.0 }
    return Double(width) / Double(height)
  }
}

struct TrailSegment {
  let from: Vector2
  let to: Vector2
  var life: Double
  var width: Double = 1.0
}

struct GhostEcho {
  let x: Double
  let y: Double
  let tilt: Double
  var life: Double
}

struct CutFlash {
  let x: Double
  let y: Double
  let angle: Double
  var life: Double
}

struct SplitHalf {
  let variant: Int
  var x: Double
  var y: Double
  var vx: Double
  var vy: Double
  var rotation: Double
  let spin: Double
  var life: Double
}

struct SliceDroplet {
  var x: Double
  var y: Double
  var vx: Double
  var vy: Double
  var radius: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
  var life: Double
}

struct SplatterDrop {
  let dx: Double
  let dy: Double
  let radiusScale: Double
}

struct SplatterDecal {
  let x: Double
  let y: Double
  let radius: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
  let drops: [SplatterDrop]
  var life: Double
}

struct FloatingCallout {
  let text: String
  var x: Double
  var y: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
  var life: Double
  let large: Bool
}

struct ButtonRect {
  let mode: FruitNinjaMode
  let rect: SDL_Rect
  let title: String
  let subtitle: String
}

struct ScoreEntry: Codable, Equatable {
  let score: Int
  let sliced: Int
  let combo: Int
}

struct LeaderboardStore: Codable {
  var modes: [String: [ScoreEntry]] = [:]
  var totalSliced: Int = 0
  var totalParries: Int = 0
  var bestBlitz: Int = 0
  var selectedBladeIndex: Int = 0
  var selectedDojoIndex: Int = 0
  var hoverSliceEnabled: Bool = false
  var reducedShake: Bool = false
  var highContrastMode: Bool = false
  var colorAssistIndex: Int = 0
  var kidModeEnabled: Bool = false
  var completedDailyDayIndex: Int = -1
  var dailyStreak: Int = 0
  var ghostPaths: [String: [GhostSample]] = [:]

  enum CodingKeys: String, CodingKey {
    case modes, totalSliced, totalParries, bestBlitz
    case selectedBladeIndex, selectedDojoIndex
    case hoverSliceEnabled, reducedShake, highContrastMode, colorAssistIndex
    case kidModeEnabled
    case completedDailyDayIndex, dailyStreak, ghostPaths
  }

  init() {}

  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    modes = (try? c.decode([String: [ScoreEntry]].self, forKey: .modes)) ?? [:]
    totalSliced = (try? c.decode(Int.self, forKey: .totalSliced)) ?? 0
    totalParries = (try? c.decode(Int.self, forKey: .totalParries)) ?? 0
    bestBlitz = (try? c.decode(Int.self, forKey: .bestBlitz)) ?? 0
    selectedBladeIndex = (try? c.decode(Int.self, forKey: .selectedBladeIndex)) ?? 0
    selectedDojoIndex = min(2, max(0, (try? c.decode(Int.self, forKey: .selectedDojoIndex)) ?? 0))
    hoverSliceEnabled = (try? c.decode(Bool.self, forKey: .hoverSliceEnabled)) ?? false
    reducedShake = (try? c.decode(Bool.self, forKey: .reducedShake)) ?? false
    highContrastMode = (try? c.decode(Bool.self, forKey: .highContrastMode)) ?? false
    colorAssistIndex = (try? c.decode(Int.self, forKey: .colorAssistIndex)) ?? 0
    kidModeEnabled = (try? c.decode(Bool.self, forKey: .kidModeEnabled)) ?? false
    completedDailyDayIndex = (try? c.decode(Int.self, forKey: .completedDailyDayIndex)) ?? -1
    dailyStreak = (try? c.decode(Int.self, forKey: .dailyStreak)) ?? 0
    ghostPaths = (try? c.decode([String: [GhostSample]].self, forKey: .ghostPaths)) ?? [:]
  }

  var colorAssist: ColorAssistMode {
    ColorAssistMode(rawValue: colorAssistIndex % ColorAssistMode.allCases.count) ?? .standard
  }

  mutating func cycleColorAssist() {
    colorAssistIndex = (colorAssistIndex + 1) % ColorAssistMode.allCases.count
  }

  func ghostPath(for mode: FruitNinjaMode, world: Int) -> [GhostSample] {
    ghostPaths[Self.key(for: mode, world: world)] ?? []
  }

  static func key(for mode: FruitNinjaMode, world: Int = 0) -> String {
    let m: String
    switch mode {
    case .classic: m = "classic"
    case .zen: m = "zen"
    case .arcade: m = "arcade"
    }
    return world <= 0 ? m : "w\(world)_\(m)"
  }

  func bestScore(for mode: FruitNinjaMode, world: Int = 0) -> Int {
    modes[Self.key(for: mode, world: world)]?.first?.score ?? 0
  }

  func entries(for mode: FruitNinjaMode, world: Int = 0) -> [ScoreEntry] {
    modes[Self.key(for: mode, world: world)] ?? []
  }

  func isBladeUnlocked(_ index: Int) -> Bool {
    let thresholds = [0, 30, 80, 150]
    guard index >= 0 && index < thresholds.count else { return false }
    return totalSliced >= thresholds[index] || (index == 1 && totalParries >= 1)
  }

  func isDojoUnlocked(_ index: Int) -> Bool {
    index >= 0 && index < 3
  }

  var currentBlade: BladeStyle {
    let all = BladeStyle.allCases
    let idx = max(0, min(all.count - 1, selectedBladeIndex))
    return isBladeUnlocked(idx) ? all[idx] : .classic
  }

  var currentDojo: DojoTheme {
    let all = DojoTheme.allCases
    let idx = max(0, min(all.count - 1, selectedDojoIndex))
    return isDojoUnlocked(idx) ? all[idx] : .graveyardMoon
  }

  var bladeAccent: (UInt8, UInt8, UInt8) {
    switch colorAssist {
    case .deuteranopia:
      return (86, 180, 233)
    case .protanopia:
      return (230, 159, 0)
    case .tritanopia:
      return (213, 94, 0)
    case .standard:
      switch currentBlade {
      case .classic: return (55, 245, 165)
      case .moonlightEdge: return (110, 225, 255)
      case .emberKatana: return (255, 155, 55)
      case .spiritFan: return (205, 130, 255)
      }
    }
  }

  var bladeLabel: String {
    switch currentBlade {
    case .classic: "SPECTRAL TRAIL"
    case .moonlightEdge: "MOONLIGHT TRAIL"
    case .emberKatana: "EMBER TRAIL"
    case .spiritFan: "SPIRIT TRAIL"
    }
  }

  var dojoLabel: String {
    switch selectedDojoIndex {
    case 1: "SNOWMAN DODGE"
    case 2: "UGLY DUCKLING"
    default: "PUMPKIN RAID"
    }
  }

  var hauntTint: (UInt8, UInt8, UInt8) {
    (255, 255, 255)
  }

  mutating func cycleBlade() {
    let count = BladeStyle.allCases.count
    for step in 1...count {
      let candidate = (selectedBladeIndex + step) % count
      if isBladeUnlocked(candidate) {
        selectedBladeIndex = candidate
        return
      }
    }
  }

  mutating func cycleDojo() {
    let count = 3
    for step in 1...count {
      let candidate = (selectedDojoIndex + step) % count
      if isDojoUnlocked(candidate) {
        selectedDojoIndex = candidate
        return
      }
    }
  }

  func nextUnlockSummary() -> String {
    let stickerCount = StickerCatalog.unlocked(totalSlices: totalSliced).count
    let stickerTag = "STICKERS \(stickerCount)/\(StickerCatalog.all.count)"
    let bladeTargets: [(Int, String)] = [
      (30, "MOONLIGHT TRAIL"), (80, "EMBER TRAIL"), (150, "SPIRIT TRAIL"),
    ]
    for (req, name) in bladeTargets where totalSliced < req {
      return "\(stickerTag)  •  NEXT: \(req - totalSliced) -> \(name)"
    }
    return "\(stickerTag)  •  ALL TRAILS & THEMES UNLOCKED!"
  }

  func missionProgressLine() -> String {
    let m1 = modes.values.flatMap { $0 }.contains { $0.combo >= 3 } ? "DONE" : "0/1"
    let m2 = totalParries >= 1 ? "DONE" : "0/1"
    let m3 = bestBlitz >= 2 ? "DONE" : "0/1"
    return "MISSIONS: 3X COMBO [\(m1)] • PARRY BOMB [\(m2)] • BLITZ [\(m3)]"
  }

  mutating func record(
    mode: FruitNinjaMode,
    world: Int = 0,
    score: Int,
    sliced: Int,
    combo: Int,
    parries: Int,
    blitz: Int,
    ghostSamples: [GhostSample] = []
  ) -> Bool {
    let key = Self.key(for: mode, world: world)
    let prevBest = bestScore(for: mode, world: world)
    totalSliced += sliced
    totalParries += parries
    bestBlitz = max(bestBlitz, blitz)
    var list = modes[key] ?? []
    list.append(ScoreEntry(score: score, sliced: sliced, combo: combo))
    list.sort {
      if $0.score != $1.score { return $0.score > $1.score }
      return $0.combo > $1.combo
    }
    modes[key] = Array(list.prefix(5))
    let isNewBest = score > 0 && score > prevBest
    if isNewBest, !ghostSamples.isEmpty {
      ghostPaths[key] = Array(ghostSamples.prefix(1_800))
    }

    let dayIdx = Int(Date().timeIntervalSince1970 / 86_400)
    let daily = DailyChallengeSpec.forDay(dayIdx)
    if completedDailyDayIndex != dayIdx,
       daily.world.rawValue == world,
       daily.mode == mode,
       score >= daily.targetScore
    {
      dailyStreak = (completedDailyDayIndex == dayIdx - 1) ? (dailyStreak + 1) : 1
      completedDailyDayIndex = dayIdx
    }

    return isNewBest
  }
}
