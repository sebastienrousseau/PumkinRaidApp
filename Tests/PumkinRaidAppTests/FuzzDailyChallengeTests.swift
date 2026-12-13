// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest
@testable import PumkinRaidApp

/// Deterministic stress/fuzz tests for `DailyChallengeState` invariants.
final class FuzzDailyChallengeTests: XCTestCase {
  func testRandomizedDayAndScoreSequencesKeepStateValid() {
    var state = DailyChallengeState(lastCompletedDay: nil, streak: -10, bestScore: -100)
    XCTAssertEqual(state.streak, 0)
    XCTAssertEqual(state.bestScore, 0)

    var rng: UInt64 = 0x5EED_1234_5678_9ABC
    func nextInt(_ upper: Int) -> Int {
      rng = rng &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return Int(rng % UInt64(upper))
    }

    for _ in 0..<500 {
      let day = nextInt(200)
      let score = nextInt(5_000) - 500
      let reward = state.complete(day: day, score: score)
      XCTAssertGreaterThanOrEqual(reward, 0)
      XCTAssertGreaterThanOrEqual(state.streak, 0)
      XCTAssertGreaterThanOrEqual(state.bestScore, 0)
      let duplicateReward = state.complete(day: day, score: score)
      XCTAssertEqual(duplicateReward, 0)
    }
  }
}
