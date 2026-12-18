import Foundation
import SwiftCoreGames
import XCTest

@testable import PumkinRaidApp

final class ArcadeLoadoutTests: XCTestCase {
  func testRecordRunUnlocksBladesAndDojosAtMilestones() {
    var loadout = ArcadeLoadout()
    XCTAssertEqual(loadout.equippedBladeID, "classic")
    XCTAssertEqual(loadout.equippedDojoID, "graveyardMoon")
    XCTAssertFalse(loadout.equipBlade("moonlightEdge"))

    let unlocked = loadout.recordRun(slicedCount: 60, peakCombo: 6, score: 2_000)
    XCTAssertTrue(unlocked.contains("moonlightEdge"))
    XCTAssertTrue(unlocked.contains("emberKatana"))
    XCTAssertTrue(unlocked.contains("spiritFan"))
    XCTAssertTrue(unlocked.contains("autumnLantern"))
    XCTAssertTrue(loadout.equipBlade("emberKatana"))
    XCTAssertEqual(loadout.equippedBladeID, "emberKatana")
    XCTAssertEqual(loadout.bladeStyle, .emberKatana)
    XCTAssertTrue(loadout.equipDojo("autumnLantern"))
    XCTAssertEqual(loadout.equippedDojoID, "autumnLantern")
    XCTAssertEqual(loadout.dojoTheme, .autumnLantern)
  }

  func testMergeUnionsUnlocksAndKeepsHighestProgress() {
    let local = ArcadeLoadout(
      equippedBladeID: "moonlightEdge",
      equippedDojoID: "graveyardMoon",
      unlockedBladeIDs: ["classic", "moonlightEdge"],
      unlockedDojoIDs: ["graveyardMoon"],
      totalSlices: 75,
      bestCombo: 4,
      seasonXP: 120
    )
    let remote = ArcadeLoadout(
      equippedBladeID: "emberKatana",
      equippedDojoID: "autumnLantern",
      unlockedBladeIDs: ["classic", "emberKatana"],
      unlockedDojoIDs: ["graveyardMoon", "autumnLantern"],
      totalSlices: 40,
      bestCombo: 7,
      seasonXP: 200
    )

    let merged = ArcadeLoadout.merge(local: local, remote: remote)
    XCTAssertEqual(merged.totalSlices, 75)
    XCTAssertEqual(merged.bestCombo, 7)
    XCTAssertEqual(merged.seasonXP, 200)
    XCTAssertEqual(merged.equippedBladeID, "emberKatana")
    XCTAssertEqual(merged.equippedDojoID, "autumnLantern")
    XCTAssertTrue(merged.unlockedBladeIDs.contains("moonlightEdge"))
    XCTAssertTrue(merged.unlockedBladeIDs.contains("emberKatana"))
    XCTAssertTrue(merged.unlockedDojoIDs.contains("autumnLantern"))
  }

  func testRemoteTuningConfigClampsAndFallsBackSafely() {
    let invalid = Data("not-json".utf8)
    XCTAssertEqual(RemoteTuningConfig.decodeOrDefault(from: invalid), .default)

    let outOfBounds = Data(
      """
      {
        "version": 0,
        "waveCadenceScale": 9.9,
        "frenzyComboThreshold": 99,
        "frenzyDurationSeconds": -5,
        "powerSpawnWeight": 2.5,
        "seasonalEventID": "  ",
        "seasonalEventActive": true
      }
      """.utf8
    )
    let decoded = RemoteTuningConfig.decodeOrDefault(from: outOfBounds)
    XCTAssertEqual(decoded.version, 1)
    XCTAssertEqual(decoded.waveCadenceScale, 1.5)
    XCTAssertEqual(decoded.frenzyComboThreshold, 12)
    XCTAssertEqual(decoded.frenzyDurationSeconds, 2.0)
    XCTAssertEqual(decoded.powerSpawnWeight, 1.0)
    XCTAssertFalse(decoded.seasonalEventActive)
  }

  func testReplayVerificationRejectsInvalidSummaries() {
    let valid = RunSummary(
      mode: .classicRaid,
      score: 1_200,
      statistics: SessionStatistics(destroyed: 12, bestCombo: 4),
      durationTicks: 300,
      replayDigest: 0xDEAD_BEEF,
      assisted: false
    )
    XCTAssertNil(ReplayVerification.verify(valid))
    XCTAssertTrue(ReplayVerification.isEligibleForLeaderboard(valid))

    let assisted = RunSummary(
      mode: .classicRaid,
      score: 1_200,
      statistics: SessionStatistics(destroyed: 12, bestCombo: 4),
      durationTicks: 300,
      replayDigest: 0xDEAD_BEEF,
      assisted: true
    )
    XCTAssertFalse(ReplayVerification.isEligibleForLeaderboard(assisted))

    let missingDigest = RunSummary(
      mode: .classicRaid,
      score: 500,
      statistics: SessionStatistics(destroyed: 5, bestCombo: 2),
      durationTicks: 120,
      replayDigest: 0,
      assisted: false
    )
    XCTAssertEqual(ReplayVerification.verify(missingDigest), .missingReplayDigest)

    let impossibleScore = RunSummary(
      mode: .classicRaid,
      score: 999_999,
      statistics: SessionStatistics(destroyed: 10, bestCombo: 2),
      durationTicks: 60,
      replayDigest: 123,
      assisted: false
    )
    XCTAssertEqual(ReplayVerification.verify(impossibleScore), .impossibleScoreRate)

    let badCombo = RunSummary(
      mode: .classicRaid,
      score: 500,
      statistics: SessionStatistics(destroyed: 2, bestCombo: 5),
      durationTicks: 120,
      replayDigest: 123,
      assisted: false
    )
    XCTAssertEqual(ReplayVerification.verify(badCombo), .inconsistentStatistics)
  }

  func testCloudSaveServiceMergesAndPersistsLoadout() {
    final class InMemoryCloudStore: CloudKeyValueBacking {
      var storage: [String: Data] = [:]
      func data(forKey aKey: String) -> Data? { storage[aKey] }
      func set(_ aData: Data?, forKey aKey: String) { storage[aKey] = aData }
      func synchronize() -> Bool { true }
    }

    let store = InMemoryCloudStore()
    let initial = ArcadeLoadout(totalSlices: 10, seasonXP: 50)
    let firstSync = CloudSaveService.shared.sync(local: initial, using: store)
    XCTAssertEqual(firstSync.totalSlices, 10)
    XCTAssertNotNil(store.storage[CloudSaveService.loadoutKey])

    let newer = ArcadeLoadout(
      equippedBladeID: "moonlightEdge",
      unlockedBladeIDs: ["classic", "moonlightEdge"],
      totalSlices: 60,
      bestCombo: 5,
      seasonXP: 180
    )
    let secondSync = CloudSaveService.shared.sync(local: newer, using: store)
    XCTAssertEqual(secondSync.totalSlices, 60)
    XCTAssertTrue(secondSync.unlockedBladeIDs.contains("moonlightEdge"))
  }

  @MainActor
  func testAppModelSyncCloudLoadoutRunsCleanly() throws {
    final class InMemoryCloudStore: CloudKeyValueBacking {
      var storage: [String: Data] = [:]
      func data(forKey aKey: String) -> Data? { storage[aKey] }
      func set(_ aData: Data?, forKey aKey: String) { storage[aKey] = aData }
      func synchronize() -> Bool { true }
    }

    let suite = "PumkinRaidAppTests.cloud.\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let model = AppModel(defaults: defaults)
    model.syncCloudLoadout(using: InMemoryCloudStore())
    XCTAssertEqual(model.arcadeLoadout.equippedBladeID, "classic")

    model.equipBlade(.emberKatana)
    XCTAssertEqual(model.arcadeLoadout.bladeStyle, .classic)
    model.equipDojo(.crystalCrypt)
    XCTAssertEqual(model.arcadeLoadout.dojoTheme, .graveyardMoon)

    model.finishGame(
      RunSummary(
        mode: .classicRaid,
        score: 6_000,
        statistics: SessionStatistics(destroyed: 60, bestCombo: 6),
        durationTicks: 600,
        replayDigest: 0xABCD,
        assisted: false
      )
    )
    model.equipBlade(.emberKatana)
    XCTAssertEqual(model.arcadeLoadout.bladeStyle, .emberKatana)
    model.equipDojo(.crystalCrypt)
    XCTAssertEqual(model.arcadeLoadout.dojoTheme, .crystalCrypt)

    let fallback = ArcadeLoadout(equippedBladeID: "unknown", equippedDojoID: "unknown")
    XCTAssertEqual(fallback.bladeStyle, .classic)
    XCTAssertEqual(fallback.dojoTheme, .graveyardMoon)
  }
}
