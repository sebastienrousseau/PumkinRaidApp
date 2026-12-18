import Foundation
import SwiftCoreGames

/// Lightweight anti-cheat sanity check applied before submitting unassisted runs
/// to competitive leaderboards.
enum ReplayVerification {
  enum FailureReason: Equatable, Sendable {
    case negativeScore
    case missingReplayDigest
    case impossibleScoreRate
    case inconsistentStatistics
  }

  /// Verifies a run summary is internally consistent and within conservative bounds.
  static func verify(_ summary: RunSummary) -> FailureReason? {
    guard summary.score >= 0 else { return .negativeScore }
    if summary.score > 0, summary.replayDigest == 0 {
      return .missingReplayDigest
    }
    if summary.statistics.bestCombo > summary.statistics.destroyed {
      return .inconsistentStatistics
    }
    let ticks = max(1, summary.durationTicks)
    // Conservative ceiling: 200 points per tick at 60 Hz is 12,000 pts/sec.
    let maxReasonableScore = ticks * 200 + 1_000
    if summary.score > maxReasonableScore {
      return .impossibleScoreRate
    }
    return nil
  }

  static func isEligibleForLeaderboard(_ summary: RunSummary) -> Bool {
    !summary.assisted && verify(summary) == nil
  }
}
