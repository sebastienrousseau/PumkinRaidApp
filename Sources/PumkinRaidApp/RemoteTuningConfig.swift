import Foundation

/// JSON-driven tuning table that can be fetched remotely or bundled as a default
/// to adjust difficulty and seasonal events without requiring an app update.
struct RemoteTuningConfig: Codable, Equatable, Sendable {
  var version: Int
  var waveCadenceScale: Double
  var frenzyComboThreshold: Int
  var frenzyDurationSeconds: Double
  var powerSpawnWeight: Double
  var seasonalEventID: String?
  var seasonalEventActive: Bool

  static let `default` = RemoteTuningConfig(
    version: 1,
    waveCadenceScale: 1.0,
    frenzyComboThreshold: 6,
    frenzyDurationSeconds: 6.0,
    powerSpawnWeight: 0.25,
    seasonalEventID: nil,
    seasonalEventActive: false
  )

  /// Returns a safely bounded copy so malformed remote payloads cannot break playability.
  func clamped() -> RemoteTuningConfig {
    let safeCadence = waveCadenceScale.isFinite ? min(1.5, max(0.6, waveCadenceScale)) : 1.0
    let safeThreshold = min(12, max(2, frenzyComboThreshold))
    let safeDuration =
      frenzyDurationSeconds.isFinite ? min(15.0, max(2.0, frenzyDurationSeconds)) : 6.0
    let safeWeight = powerSpawnWeight.isFinite ? min(1.0, max(0.0, powerSpawnWeight)) : 0.25
    let trimmedEventID = seasonalEventID?.trimmingCharacters(in: .whitespacesAndNewlines)
    let safeEventID = trimmedEventID?.isEmpty == true ? nil : trimmedEventID
    return RemoteTuningConfig(
      version: max(1, version),
      waveCadenceScale: safeCadence,
      frenzyComboThreshold: safeThreshold,
      frenzyDurationSeconds: safeDuration,
      powerSpawnWeight: safeWeight,
      seasonalEventID: safeEventID,
      seasonalEventActive: seasonalEventActive && safeEventID != nil
    )
  }

  /// Decodes remote JSON data and always falls back to `.default` on invalid input.
  static func decodeOrDefault(from data: Data) -> RemoteTuningConfig {
    guard let decoded = try? JSONDecoder().decode(RemoteTuningConfig.self, from: data) else {
      return .default
    }
    return decoded.clamped()
  }
}
