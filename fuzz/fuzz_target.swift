// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Reads what a player can paste (a challenge code) and what is read back from
/// disk (daily progress), then uses it as the game does.
@_cdecl("LLVMFuzzerTestOneInput")
public func fuzzOneInput(_ data: UnsafePointer<UInt8>, _ size: Int) -> Int32 {
  let bytes = Array(UnsafeBufferPointer(start: data, count: size))
  openChallenge(bytes)
  completeDays(bytes, from: DailyChallengeState())
  if let saved = VersionedSave<DailyChallengeState>.decode(Data(bytes)) {
    completeDays(bytes, from: saved)
  }
  return 0
}

private func openChallenge(_ bytes: [UInt8]) {
  guard let challenge = RaidChallenge.decode(String(decoding: bytes, as: UTF8.self)) else { return }
  guard RaidChallenge.decode(challenge.code) == challenge else {
    fatalError("a challenge code does not survive a round trip")
  }
}

private func completeDays(_ bytes: [UInt8], from saved: DailyChallengeState) {
  var state = saved
  // The day after the saved one continues the streak.
  if let last = saved.lastCompletedDay, last < Int.max {
    _ = state.complete(day: last + 1, score: 10)
  }
  for index in stride(from: 0, to: bytes.count - 1, by: 2) {
    _ = state.complete(day: Int(bytes[index]), score: Int(bytes[index + 1]) * 10)
  }
}
