// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Reads JSON that did not come from this run: a pasted code, a saved file.
enum BoundedJSON {
  /// What the game writes is four levels deep at most.
  static let deepestNesting = 32

  /// `nil` for anything that is not a `Value`. `JSONDecoder` stops the
  /// whole program at 513 nested brackets instead of throwing, so those bytes
  /// never reach it.
  static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) -> Value? {
    guard nestingFits(data) else { return nil }
    return try? JSONDecoder().decode(type, from: data)
  }

  /// Counts open brackets, leaving out the ones inside strings.
  static func nestingFits(_ data: Data) -> Bool {
    var depth = 0
    var inString = false
    var escaped = false
    for byte in data {
      if inString {
        if escaped {
          escaped = false
        } else if byte == UInt8(ascii: "\\") {
          escaped = true
        } else if byte == UInt8(ascii: "\"") {
          inString = false
        }
        continue
      }
      switch byte {
      case UInt8(ascii: "\""): inString = true
      case UInt8(ascii: "["), UInt8(ascii: "{"): depth += 1
      case UInt8(ascii: "]"), UInt8(ascii: "}"): depth -= 1
      default: break
      }
      if depth > deepestNesting { return false }
    }
    return true
  }
}
