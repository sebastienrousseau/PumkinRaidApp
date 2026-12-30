// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

// Replays saved inputs through the fuzz target. Scripts/replay-corpus.sh
// builds it with AddressSanitizer; ClusterFuzzLite builds the target without
// this file.

import Foundation

let paths = CommandLine.arguments.dropFirst()
guard !paths.isEmpty else {
  print("no corpus files given")
  exit(1)
}
for path in paths {
  guard let input = FileManager.default.contents(atPath: path) else {
    print("cannot read \(path)")
    exit(1)
  }
  let bytes = [UInt8](input)
  // Written before the run and unbuffered, so a crash names its input.
  FileHandle.standardOutput.write(Data("\(path) (\(bytes.count) bytes)\n".utf8))
  bytes.withUnsafeBufferPointer { buffer in
    // The fuzzer never passes a null pointer, even for an empty input.
    var empty: UInt8 = 0
    if let start = buffer.baseAddress, !buffer.isEmpty {
      _ = fuzzOneInput(start, buffer.count)
    } else {
      _ = fuzzOneInput(&empty, 0)
    }
  }
}
print("ok: replayed \(paths.count) inputs")
