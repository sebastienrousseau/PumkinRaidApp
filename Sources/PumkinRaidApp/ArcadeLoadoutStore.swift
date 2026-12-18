import Foundation
import SwiftCoreGames

/// Persisted arcade loadout and milestone progression for unlockable blades and dojos.
struct ArcadeLoadout: Codable, Equatable, Sendable {
  static let defaultBladeID = "classic"
  static let defaultDojoID = "graveyardMoon"

  var equippedBladeID: String
  var equippedDojoID: String
  var unlockedBladeIDs: Set<String>
  var unlockedDojoIDs: Set<String>
  var totalSlices: Int
  var bestCombo: Int
  var seasonXP: Int

  var bladeStyle: BladeStyle { BladeStyle(rawValue: equippedBladeID) ?? .classic }
  var dojoTheme: StageTheme { StageTheme(rawValue: equippedDojoID) ?? .graveyardMoon }

  init(
    equippedBladeID: String = Self.defaultBladeID,
    equippedDojoID: String = Self.defaultDojoID,
    unlockedBladeIDs: Set<String> = [Self.defaultBladeID],
    unlockedDojoIDs: Set<String> = [Self.defaultDojoID],
    totalSlices: Int = 0,
    bestCombo: Int = 0,
    seasonXP: Int = 0
  ) {
    self.equippedBladeID = equippedBladeID
    self.equippedDojoID = equippedDojoID
    self.unlockedBladeIDs = unlockedBladeIDs.union([Self.defaultBladeID])
    self.unlockedDojoIDs = unlockedDojoIDs.union([Self.defaultDojoID])
    self.totalSlices = max(0, totalSlices)
    self.bestCombo = max(0, bestCombo)
    self.seasonXP = max(0, seasonXP)
  }

  /// Applies run stats and unlocks blades/dojos when milestones are crossed.
  /// Returns IDs newly unlocked during this run.
  @discardableResult
  mutating func recordRun(slicedCount: Int, peakCombo: Int, score: Int) -> [String] {
    totalSlices += max(0, slicedCount)
    bestCombo = max(bestCombo, max(0, peakCombo))
    seasonXP += max(0, score / 10) + max(0, slicedCount * 2)

    var unlocked: [String] = []
    let bladeMilestones: [(String, Bool)] = [
      ("moonlightEdge", totalSlices >= 50),
      ("emberKatana", bestCombo >= 5),
      ("spiritFan", seasonXP >= 250),
    ]
    for (id, reached) in bladeMilestones where reached && !unlockedBladeIDs.contains(id) {
      unlockedBladeIDs.insert(id)
      unlocked.append(id)
    }

    let dojoMilestones: [(String, Bool)] = [
      ("autumnLantern", seasonXP >= 150),
      ("crystalCrypt", seasonXP >= 500),
    ]
    for (id, reached) in dojoMilestones where reached && !unlockedDojoIDs.contains(id) {
      unlockedDojoIDs.insert(id)
      unlocked.append(id)
    }
    return unlocked
  }

  mutating func equipBlade(_ id: String) -> Bool {
    guard unlockedBladeIDs.contains(id) else { return false }
    equippedBladeID = id
    return true
  }

  mutating func equipDojo(_ id: String) -> Bool {
    guard unlockedDojoIDs.contains(id) else { return false }
    equippedDojoID = id
    return true
  }

  /// Deterministic conflict-free merge used by cloud save sync.
  static func merge(local: ArcadeLoadout, remote: ArcadeLoadout) -> ArcadeLoadout {
    let blades = local.unlockedBladeIDs.union(remote.unlockedBladeIDs)
    let dojos = local.unlockedDojoIDs.union(remote.unlockedDojoIDs)
    let preferRemote = remote.seasonXP > local.seasonXP
    let chosenBlade = preferRemote ? remote.equippedBladeID : local.equippedBladeID
    let chosenDojo = preferRemote ? remote.equippedDojoID : local.equippedDojoID
    return ArcadeLoadout(
      equippedBladeID: blades.contains(chosenBlade) ? chosenBlade : defaultBladeID,
      equippedDojoID: dojos.contains(chosenDojo) ? chosenDojo : defaultDojoID,
      unlockedBladeIDs: blades,
      unlockedDojoIDs: dojos,
      totalSlices: max(local.totalSlices, remote.totalSlices),
      bestCombo: max(local.bestCombo, remote.bestCombo),
      seasonXP: max(local.seasonXP, remote.seasonXP)
    )
  }
}

/// UserDefaults-backed persistence boundary for `ArcadeLoadout` via `VersionedSave`.
final class ArcadeLoadoutStore {
  private static let storageKey = "PumkinRaidApp.arcadeLoadout.v1"
  private let defaults: UserDefaults

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  func load() -> ArcadeLoadout {
    guard let data = defaults.data(forKey: Self.storageKey),
      let decoded = VersionedSave<ArcadeLoadout>.decode(data)
    else {
      return ArcadeLoadout()
    }
    return decoded
  }

  func save(_ loadout: ArcadeLoadout) {
    guard let data = VersionedSave<ArcadeLoadout>.encode(loadout) else { return }
    defaults.set(data, forKey: Self.storageKey)
  }
}
