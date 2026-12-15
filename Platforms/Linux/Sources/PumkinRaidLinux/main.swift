// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import CSDL2
import Foundation
import GameEngineLib
import SwiftCore

/// Native Linux SDL2 host for the authoritative `GameEngineLib` simulation.
/// Mirrors the Apple and Web hosts: all physics, scoring, spawns, and rules stay
/// inside `GameSimulation`; SDL2 handles windowing, input, and 2D rendering.
private struct TrailSegment {
  let from: Vector2
  let to: Vector2
  var life: Double
}

private struct BurstParticle {
  var x: Double
  var y: Double
  var vx: Double
  var vy: Double
  var life: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
}

private final class LinuxGameApp {
  private var window: OpaquePointer?
  private var renderer: OpaquePointer?
  private var running = true
  private var windowWidth: Int32 = 960
  private var windowHeight: Int32 = 640

  private var modeIndex = 0
  private var simulation: GameSimulation
  private var inputRouter = SemanticInputRouter()
  private var lastPointer: Vector2?
  private var pointerDown = false
  private var trails: [TrailSegment] = []
  private var particles: [BurstParticle] = []
  private var lastTitleUpdate: UInt64 = 0
  private var gameOverShown = false

  private let modes: [GameMode] = GameMode.allCases

  init() {
    let seed = UInt64(Date().timeIntervalSince1970 * 1_000_000)
    simulation = GameSimulation(seed: seed, mode: modes[0])
  }

  func run() -> Int32 {
    guard SDL_Init(SDL_INIT_VIDEO | SDL_INIT_EVENTS) == 0 else {
      logError("SDL_Init failed: \(String(cString: SDL_GetError()))")
      return 1
    }
    defer { SDL_Quit() }

    let flags = SDL_WINDOW_SHOWN.rawValue | SDL_WINDOW_RESIZABLE.rawValue
    window = SDL_CreateWindow(
      "PumkinRaid",
      Int32(SDL_WINDOWPOS_CENTERED_MASK),
      Int32(SDL_WINDOWPOS_CENTERED_MASK),
      windowWidth,
      windowHeight,
      flags
    )
    guard let window else {
      logError("SDL_CreateWindow failed: \(String(cString: SDL_GetError()))")
      return 1
    }
    defer { SDL_DestroyWindow(window) }

    renderer = SDL_CreateRenderer(
      window,
      -1,
      SDL_RENDERER_ACCELERATED.rawValue | SDL_RENDERER_PRESENTVSYNC.rawValue
    )
    guard let renderer else {
      logError("SDL_CreateRenderer failed: \(String(cString: SDL_GetError()))")
      return 1
    }
    defer { SDL_DestroyRenderer(renderer) }

    SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND)

    let fixedDelta = 1.0 / Double(simulation.configuration.ticksPerSecond)
    var lastCounter = SDL_GetPerformanceCounter()
    let frequency = Double(SDL_GetPerformanceFrequency())
    var accumulator = 0.0

    while running {
      let now = SDL_GetPerformanceCounter()
      let frameDelta = min(0.1, max(0.0, Double(now - lastCounter) / frequency))
      lastCounter = now
      accumulator += frameDelta

      pollEvents()

      var steps = 0
      while accumulator >= fixedDelta, steps < 6 {
        let events = simulation.step(inputRouter.nextFrame())
        handleEvents(events)
        accumulator -= fixedDelta
        steps += 1
      }

      updateEffects(deltaTime: frameDelta)
      render(renderer: renderer)
      updateWindowTitle(window: window)
    }
    return 0
  }

  private func pollEvents() {
    var event = SDL_Event()
    while SDL_PollEvent(&event) != 0 {
      switch SDL_EventType(event.type) {
      case SDL_QUIT:
        running = false
      case SDL_WINDOWEVENT:
        if event.window.event == UInt8(SDL_WINDOWEVENT_SIZE_CHANGED.rawValue) {
          windowWidth = max(320, event.window.data1)
          windowHeight = max(240, event.window.data2)
        }
      case SDL_KEYDOWN:
        handleKey(event.key.keysym.sym, pressed: true)
      case SDL_KEYUP:
        handleKey(event.key.keysym.sym, pressed: false)
      case SDL_MOUSEBUTTONDOWN:
        if gameOverShown {
          restart(mode: modes[modeIndex])
          break
        }
        if event.button.button == UInt8(SDL_BUTTON_LEFT) {
          let point = normalized(x: event.button.x, y: event.button.y)
          pointerDown = true
          lastPointer = point
          // Blade slicing must not teleport the ghost into falling pumpkins.
          inputRouter.beginPointer(
            at: point,
            timestamp: Double(SDL_GetTicks()) / 1_000.0,
            controlsGhost: false
          )
        }
      case SDL_MOUSEMOTION:
        if pointerDown {
          let point = normalized(x: event.motion.x, y: event.motion.y)
          if let previous = lastPointer {
            trails.append(TrailSegment(from: previous, to: point, life: 0.22))
            inputRouter.slice(from: previous, to: point)
          }
          lastPointer = point
          inputRouter.movePointer(to: point)
        }
      case SDL_MOUSEBUTTONUP:
        if event.button.button == UInt8(SDL_BUTTON_LEFT), pointerDown {
          let point = normalized(x: event.button.x, y: event.button.y)
          pointerDown = false
          lastPointer = nil
          inputRouter.endPointer(at: point, timestamp: Double(SDL_GetTicks()) / 1_000.0)
        }
      default:
        break
      }
    }
  }

  private func handleKey(_ key: SDL_Keycode, pressed: Bool) {
    switch key {
    case SDL_Keycode(SDLK_LEFT.rawValue), SDL_Keycode(SDLK_a.rawValue):
      inputRouter.set(.left, pressed: pressed)
    case SDL_Keycode(SDLK_RIGHT.rawValue), SDL_Keycode(SDLK_d.rawValue):
      inputRouter.set(.right, pressed: pressed)
    case SDL_Keycode(SDLK_UP.rawValue), SDL_Keycode(SDLK_w.rawValue):
      inputRouter.set(.up, pressed: pressed)
    case SDL_Keycode(SDLK_DOWN.rawValue), SDL_Keycode(SDLK_s.rawValue):
      inputRouter.set(.down, pressed: pressed)
    case SDL_Keycode(SDLK_SPACE.rawValue):
      if pressed { inputRouter.enqueue(.shriek) }
    case SDL_Keycode(SDLK_p.rawValue):
      if pressed { inputRouter.enqueue(.togglePause) }
    case SDL_Keycode(SDLK_r.rawValue):
      if pressed { restart(mode: modes[modeIndex]) }
    case SDL_Keycode(SDLK_TAB.rawValue):
      if pressed {
        modeIndex = (modeIndex + 1) % modes.count
        restart(mode: modes[modeIndex])
      }
    case SDL_Keycode(SDLK_ESCAPE.rawValue):
      if pressed { running = false }
    default:
      break
    }
  }

  private func restart(mode: GameMode) {
    let seed = UInt64(Date().timeIntervalSince1970 * 1_000_000)
    simulation = GameSimulation(seed: seed, mode: mode)
    trails.removeAll(keepingCapacity: true)
    particles.removeAll(keepingCapacity: true)
    gameOverShown = false
    lastTitleUpdate = 0
  }

  private func handleEvents(_ events: [GameEvent]) {
    for event in events {
      switch event {
      case .destroyed(let id, _, _):
        let pos = simulation.state.ghost.position
        spawnBurst(at: pos, seed: id, r: 255, g: 145, b: 28)
      case .cursedTriggered(let id, _), .damaged(let id, _):
        let pos = simulation.state.ghost.position
        spawnBurst(at: pos, seed: id, r: 210, g: 55, b: 230)
      case .pickupCollected(let id, _, _):
        spawnBurst(at: simulation.state.ghost.position, seed: id, r: 255, g: 225, b: 70)
      case .gameOver:
        gameOverShown = true
      default:
        break
      }
    }
  }

  private func spawnBurst(at position: Vector2, seed: Int, r: UInt8, g: UInt8, b: UInt8) {
    for index in 0..<12 {
      let angle = Double((seed * 29 + index * 137) % 360) * .pi / 180.0
      let speed = 0.14 + Double((index * 19) % 10) * 0.025
      particles.append(
        BurstParticle(
          x: position.x,
          y: position.y,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed,
          life: 0.45,
          r: r,
          g: g,
          b: b
        )
      )
    }
    if particles.count > 120 {
      particles.removeFirst(particles.count - 120)
    }
  }

  private func updateEffects(deltaTime: Double) {
    trails = trails.compactMap { segment in
      let nextLife = segment.life - deltaTime
      guard nextLife > 0 else { return nil }
      return TrailSegment(from: segment.from, to: segment.to, life: nextLife)
    }
    particles = particles.compactMap { particle in
      let nextLife = particle.life - deltaTime
      guard nextLife > 0 else { return nil }
      return BurstParticle(
        x: particle.x + particle.vx * deltaTime,
        y: particle.y + particle.vy * deltaTime,
        vx: particle.vx,
        vy: particle.vy,
        life: nextLife,
        r: particle.r,
        g: particle.g,
        b: particle.b
      )
    }
  }

  private func render(renderer: OpaquePointer) {
    let state = simulation.state
    let w = Double(windowWidth)
    let h = Double(windowHeight)

    // Night graveyard backdrop (tints cooler during Freeze, warmer during Frenzy).
    if simulation.arcadePower.isFrozen {
      SDL_SetRenderDrawColor(renderer, 14, 24, 48, 255)
    } else if state.frenzyTicksRemaining > 0 {
      SDL_SetRenderDrawColor(renderer, 42, 18, 22, 255)
    } else {
      SDL_SetRenderDrawColor(renderer, 18, 16, 30, 255)
    }
    SDL_RenderClear(renderer)

    // Subtle ground glow band.
    var ground = SDL_Rect(x: 0, y: Int32(h * 0.88), w: windowWidth, h: Int32(h * 0.12))
    SDL_SetRenderDrawColor(renderer, 30, 26, 48, 255)
    SDL_RenderFillRect(renderer, &ground)

    // Special/sweet pickup.
    if let pickup = state.pickup {
      let px = Int32(pickup.position.x * w)
      let py = Int32(pickup.position.y * h)
      let size: Int32 = 22
      var rect = SDL_Rect(x: px - size / 2, y: py - size / 2, w: size, h: size)
      switch pickup.specialPower {
      case .freeze:
        SDL_SetRenderDrawColor(renderer, 70, 225, 255, 255)
      case .frenzy:
        SDL_SetRenderDrawColor(renderer, 255, 220, 40, 255)
      case .doubleScore:
        SDL_SetRenderDrawColor(renderer, 70, 235, 120, 255)
      case nil:
        SDL_SetRenderDrawColor(renderer, 255, 210, 90, 255)
      }
      SDL_RenderFillRect(renderer, &rect)
    }

    // Pumpkins.
    for pumpkin in state.pumpkins {
      let cx = Int32(pumpkin.position.x * w)
      let cy = Int32(pumpkin.position.y * h)
      let rx = max(14, Int32(pumpkin.radius * w))
      let ry = max(14, Int32(pumpkin.radius * h * 0.85))
      var body = SDL_Rect(x: cx - rx, y: cy - ry, w: rx * 2, h: ry * 2)
      switch pumpkin.kind {
      case .target:
        SDL_SetRenderDrawColor(renderer, 240, 118, 24, 255)
      case .armored:
        SDL_SetRenderDrawColor(renderer, 116, 134, 158, 255)
      case .cursed:
        SDL_SetRenderDrawColor(renderer, 156, 36, 198, 255)
      }
      SDL_RenderFillRect(renderer, &body)
      SDL_SetRenderDrawColor(renderer, 255, 235, 180, 140)
      SDL_RenderDrawRect(renderer, &body)
    }

    // Player ghost.
    let gx = Int32(state.ghost.position.x * w)
    let gy = Int32(state.ghost.position.y * h)
    let gs: Int32 = 34
    var ghostRect = SDL_Rect(x: gx - gs / 2, y: gy - gs / 2, w: gs, h: gs)
    SDL_SetRenderDrawColor(renderer, 225, 248, 255, 255)
    SDL_RenderFillRect(renderer, &ghostRect)

    // Burst particles.
    for particle in particles {
      let alpha = UInt8(min(255, max(0, Int(particle.life / 0.45 * 255))))
      SDL_SetRenderDrawColor(renderer, particle.r, particle.g, particle.b, alpha)
      var dot = SDL_Rect(
        x: Int32(particle.x * w) - 3,
        y: Int32(particle.y * h) - 3,
        w: 6,
        h: 6
      )
      SDL_RenderFillRect(renderer, &dot)
    }

    // Blade swipe trails.
    for segment in trails {
      let alpha = UInt8(min(255, max(0, Int(segment.life / 0.22 * 255))))
      SDL_SetRenderDrawColor(renderer, 140, 235, 255, alpha)
      SDL_RenderDrawLine(
        renderer,
        Int32(segment.from.x * w),
        Int32(segment.from.y * h),
        Int32(segment.to.x * w),
        Int32(segment.to.y * h)
      )
    }

    // Minimal top HUD life pips (draw 0 pips when lives == 0).
    let pipCount = max(0, min(20, state.session.lives))
    for i in 0..<pipCount {
      var pip = SDL_Rect(x: 16 + Int32(i * 18), y: 14, w: 12, h: 12)
      SDL_SetRenderDrawColor(renderer, 255, 92, 92, 255)
      SDL_RenderFillRect(renderer, &pip)
    }

    // Blade stamina bar (cyan when ready, red while overheated).
    var staminaBg = SDL_Rect(x: 16, y: 34, w: 120, h: 8)
    SDL_SetRenderDrawColor(renderer, 30, 34, 52, 220)
    SDL_RenderFillRect(renderer, &staminaBg)
    let fillW = Int32((120.0 * min(1.0, max(0.0, simulation.bladeEnergy))).rounded())
    if fillW > 0 {
      var staminaFill = SDL_Rect(x: 16, y: 34, w: fillW, h: 8)
      if simulation.bladeOverheated {
        SDL_SetRenderDrawColor(renderer, 255, 72, 72, 255)
      } else {
        SDL_SetRenderDrawColor(renderer, 96, 224, 255, 255)
      }
      SDL_RenderFillRect(renderer, &staminaFill)
    }

    // Clear visual Game Over overlay (click or press R to restart).
    if gameOverShown {
      var backdrop = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
      SDL_SetRenderDrawColor(renderer, 28, 6, 12, 170)
      SDL_RenderFillRect(renderer, &backdrop)
      let cardW = min(360, windowWidth - 64)
      let cardH: Int32 = 120
      var card = SDL_Rect(
        x: (windowWidth - cardW) / 2,
        y: (windowHeight - cardH) / 2,
        w: cardW,
        h: cardH
      )
      SDL_SetRenderDrawColor(renderer, 180, 38, 48, 220)
      SDL_RenderFillRect(renderer, &card)
      SDL_SetRenderDrawColor(renderer, 255, 220, 180, 255)
      SDL_RenderDrawRect(renderer, &card)
    }

    SDL_RenderPresent(renderer)
  }

  private func updateWindowTitle(window: OpaquePointer) {
    let state = simulation.state
    guard state.tick == 0 || state.tick - lastTitleUpdate >= 6 || gameOverShown else { return }
    lastTitleUpdate = state.tick
    var status = state.mode.rawValue
    if simulation.arcadePower.isFrozen {
      status += " [FREEZE]"
    } else if state.frenzyTicksRemaining > 0 {
      status += " [FRENZY x2]"
    } else if simulation.arcadePower.isDoubleScore {
      status += " [2X SCORE]"
    }
    if simulation.bladeOverheated { status += " [OVERHEATED]" }
    if state.isPaused { status += " [PAUSED]" }
    if gameOverShown { status += " [GAME OVER - press R]" }
    let title =
      "PumkinRaid | \(status) | Score: \(state.session.score) | Lives: \(state.session.lives)"
    SDL_SetWindowTitle(window, title)
  }

  private func normalized(x: Int32, y: Int32) -> Vector2 {
    Vector2(
      x: min(1.0, max(0.0, Double(x) / Double(max(1, windowWidth)))),
      y: min(1.0, max(0.0, Double(y) / Double(max(1, windowHeight))))
    )
  }

  private func logError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
  }
}

exit(LinuxGameApp().run())
