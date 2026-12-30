// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// What the command line asks for, decided before a window opens.
enum LaunchOptions: Equatable {
  case play
  case answer(String)
  case refuse(String)

  /// The released version. `Scripts/check-version.py` compares it with the changelog.
  static let version = "0.0.9"

  /// The man page and the shell completion are generated from this text by `pkg/man.py`.
  static let help = """
    pumkin-raid \(version)

    Usage: pumkin-raid [option]

    Options:
      --help     Show this help and exit
      --version  Print the version and exit

    Controls:
      Mouse drag        Steer and slice pumpkins
      Arrow keys, WASD  Move the ghost
      Space             Shriek, which clears the area
      P                 Pause or resume
      Tab               Next game mode
      R                 Restart the run
      Esc               Quit
    """

  /// The words after the program's name.
  ///
  /// `CommandLine.arguments` is empty on Fedora and Arch: Swift finds the words
  /// next to the environment on the stack, and their SDL2 (sdl2-compat) has
  /// moved the environment by the time Swift looks.
  static func commandLine() -> [String] {
    guard let raw = try? Data(contentsOf: URL(fileURLWithPath: "/proc/self/cmdline")) else {
      return Array(CommandLine.arguments.dropFirst())
    }
    return words(inCommandLine: raw)
  }

  /// Splits `/proc/self/cmdline`, where a zero byte ends every word.
  static func words(inCommandLine raw: Data) -> [String] {
    raw.split(separator: 0, omittingEmptySubsequences: false)
      .dropFirst().dropLast()
      .map { String(decoding: $0, as: UTF8.self) }
  }

  init(arguments: [String]) {
    switch arguments.first {
    case nil: self = .play
    case "--help": self = .answer(Self.help)
    case "--version": self = .answer("pumkin-raid \(Self.version)")
    case .some(let other): self = .refuse("pumkin-raid: unknown option '\(other)'; try --help")
    }
  }
}
