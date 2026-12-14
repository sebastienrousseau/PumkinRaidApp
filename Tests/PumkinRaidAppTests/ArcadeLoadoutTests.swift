import Foundation
import GameEngineLib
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
    XCTAssertTrue(loadout.equipDojo("autumnLantern"))
    XCTAssertEqual(loadout.equippedDojoID, "autumnLantern")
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
}
