import Foundation

@_cdecl("LLVMFuzzerTestOneInput")
public func fuzzOneInput(_ data: UnsafePointer<UInt8>, _ size: Int) -> Int32 {
  let bytes = Array(UnsafeBufferPointer(start: data, count: size))
  guard !bytes.isEmpty else { return 0 }
  var state = DailyChallengeState(lastCompletedDay: nil, streak: 0, bestScore: 0)
  for idx in stride(from: 0, to: bytes.count - 1, by: 2) {
    let day = Int(bytes[idx])
    let score = Int(bytes[idx + 1]) * 10
    _ = state.complete(day: day, score: score)
  }
  return 0
}
