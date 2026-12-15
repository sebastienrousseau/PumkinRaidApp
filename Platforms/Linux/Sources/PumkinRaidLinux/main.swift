// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import CSDL2
import Foundation
import GameEngineLib
import SwiftCore

private enum AppScreen {
  case menu
  case playing
  case gameOver
}

private struct TrailSegment {
  let from: Vector2
  let to: Vector2
  var life: Double
}

private struct SplitHalf {
  let variant: Int
  var x: Double
  var y: Double
  var vx: Double
  var vy: Double
  var rotation: Double
  let spin: Double
  var life: Double
}

private struct SplatterDecal {
  let x: Double
  let y: Double
  let radius: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
  var life: Double
}

private struct FloatingCallout {
  let text: String
  var x: Double
  var y: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
  var life: Double
  let large: Bool
}

private struct ButtonRect {
  let mode: FruitNinjaMode
  let rect: SDL_Rect
  let title: String
  let subtitle: String
}

private final class FruitNinjaLinuxApp {
  private var window: OpaquePointer?
  private var renderer: OpaquePointer?
  private var fontLarge: OpaquePointer?
  private var fontMedium: OpaquePointer?
  private var fontSmall: OpaquePointer?

  private var backgroundTex: OpaquePointer?
  private var splashTex: OpaquePointer?
  private var gameOverTex: OpaquePointer?
  private var pumpkinTextures: [OpaquePointer] = []
  private var sweetTextures: [OpaquePointer] = []
  private var pieceTextures: [OpaquePointer] = []

  private var music: OpaquePointer?
  private var sliceSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var explodeSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var dingSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var screamSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var audioReady = false

  private var running = true
  private var windowWidth: Int32 = 1_120
  private var windowHeight: Int32 = 720
  private var screen: AppScreen = .menu
  private var selectedMode: FruitNinjaMode = .classic
  private var engine = FruitSliceEngine(seed: 1, mode: .classic)

  private var pointerDown = false
  private var lastPointer: Vector2?
  private var trails: [TrailSegment] = []
  private var halves: [SplitHalf] = []
  private var splatters: [SplatterDecal] = []
  private var callouts: [FloatingCallout] = []
  private var hitStopRemaining = 0.0
  private var shakeRemaining = 0.0
  private var shakeIntensity = 0.0

  private let resourcesPath: String

  init() {
    resourcesPath = Self.locateResourcesPath()
  }

  private static func locateResourcesPath() -> String {
    let candidates = [
      "/usr/share/pumkin-raid/Resources",
      "../../Sources/PumkinRaidApp/Resources",
      "Sources/PumkinRaidApp/Resources",
    ]
    let fm = FileManager.default
    for path in candidates where fm.fileExists(atPath: path + "/Images") {
      return path
    }
    return candidates[0]
  }

  func run() -> Int32 {
    guard SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_EVENTS) == 0 else {
      logError("SDL_Init failed: \(String(cString: SDL_GetError()))")
      return 1
    }
    defer { SDL_Quit() }

    _ = IMG_Init(Int32(IMG_INIT_PNG.rawValue | IMG_INIT_JPG.rawValue))
    defer { IMG_Quit() }

    _ = TTF_Init()
    defer { TTF_Quit() }

    if Mix_OpenAudio(44_100, UInt16(AUDIO_S16SYS), 2, 1_024) == 0 {
      audioReady = true
      Mix_AllocateChannels(16)
    }
    defer {
      freeAudio()
      if audioReady { Mix_CloseAudio() }
    }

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
    defer {
      freeTexturesAndFonts()
      SDL_DestroyRenderer(renderer)
    }

    SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND)
    loadAssets(renderer: renderer)
    if let music {
      Mix_VolumeMusic(72)
      Mix_PlayMusic(music, -1)
    }

    var lastCounter = SDL_GetPerformanceCounter()
    let freq = Double(SDL_GetPerformanceFrequency())

    while running {
      let now = SDL_GetPerformanceCounter()
      let dt = min(0.05, max(0.0, Double(now - lastCounter) / freq))
      lastCounter = now

      pollEvents()

      if screen == .playing {
        if hitStopRemaining > 0 {
          hitStopRemaining = max(0, hitStopRemaining - dt)
        } else {
          let events = engine.step(deltaTime: dt)
          handleEvents(events)
        }
      }

      if shakeRemaining > 0 {
        shakeRemaining = max(0, shakeRemaining - dt)
      }
      updateEffects(dt: dt)
      render(renderer: renderer)
    }
    return 0
  }

  private func loadAssets(renderer: OpaquePointer) {
    let imgDir = resourcesPath + "/Images"
    backgroundTex = loadTexture(imgDir + "/Adaptive/background-wide.jpg", renderer: renderer)
      ?? loadTexture(imgDir + "/background.png", renderer: renderer)
    splashTex = loadTexture(imgDir + "/splashscreen.png", renderer: renderer)
    gameOverTex = loadTexture(imgDir + "/gameover.png", renderer: renderer)

    for i in 1...3 {
      if let tex = loadTexture(imgDir + "/pumpkin\(i).png", renderer: renderer) {
        pumpkinTextures.append(tex)
      }
      if let tex = loadTexture(imgDir + "/sweet\(i).png", renderer: renderer) {
        sweetTextures.append(tex)
      }
    }
    for i in 1...2 {
      if let tex = loadTexture(imgDir + "/pumpkin_piece\(i).png", renderer: renderer) {
        pieceTextures.append(tex)
      }
    }

    let fontDir = resourcesPath + "/Fonts"
    fontLarge = TTF_OpenFont(fontDir + "/Creepsville.ttf", 54)
      ?? TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 48)
    fontMedium = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 28)
    fontSmall = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 20)

    if audioReady {
      let audioDir = resourcesPath + "/Audio"
      music = Mix_LoadMUS(audioDir + "/mysterious_house.mp3")
      sliceSFX = Mix_LoadWAV(audioDir + "/slice.wav")
      explodeSFX = Mix_LoadWAV(audioDir + "/explode.wav")
      dingSFX = Mix_LoadWAV(audioDir + "/ding.wav")
      screamSFX = Mix_LoadWAV(audioDir + "/female_scream.wav")
    }
  }

  private func loadTexture(_ path: String, renderer: OpaquePointer) -> OpaquePointer? {
    IMG_LoadTexture(renderer, path)
  }

  private func freeTexturesAndFonts() {
    [backgroundTex, splashTex, gameOverTex].compactMap { $0 }.forEach { SDL_DestroyTexture($0) }
    pumpkinTextures.forEach { SDL_DestroyTexture($0) }
    sweetTextures.forEach { SDL_DestroyTexture($0) }
    pieceTextures.forEach { SDL_DestroyTexture($0) }
    [fontLarge, fontMedium, fontSmall].compactMap { $0 }.forEach { TTF_CloseFont($0) }
  }

  private func freeAudio() {
    if let music { Mix_FreeMusic(music) }
    [sliceSFX, explodeSFX, dingSFX, screamSFX].compactMap { $0 }.forEach { Mix_FreeChunk($0) }
  }

  private func startRun(mode: FruitNinjaMode) {
    selectedMode = mode
    let seed = UInt64(Date().timeIntervalSince1970 * 1_000_000)
    engine = FruitSliceEngine(seed: seed, mode: mode)
    trails.removeAll(keepingCapacity: true)
    halves.removeAll(keepingCapacity: true)
    splatters.removeAll(keepingCapacity: true)
    callouts.removeAll(keepingCapacity: true)
    hitStopRemaining = 0
    shakeRemaining = 0
    pointerDown = false
    lastPointer = nil
    screen = .playing
  }

  private func pollEvents() {
    var event = SDL_Event()
    while SDL_PollEvent(&event) != 0 {
      switch SDL_EventType(event.type) {
      case SDL_QUIT:
        running = false
      case SDL_WINDOWEVENT:
        if event.window.event == UInt8(SDL_WINDOWEVENT_SIZE_CHANGED.rawValue) {
          windowWidth = max(480, event.window.data1)
          windowHeight = max(320, event.window.data2)
        }
      case SDL_KEYDOWN:
        handleKey(event.key.keysym.sym)
      case SDL_MOUSEBUTTONDOWN:
        if event.button.button == UInt8(SDL_BUTTON_LEFT) {
          let x = event.button.x
          let y = event.button.y
          if screen == .menu {
            handleMenuClick(x: x, y: y)
          } else if screen == .gameOver {
            handleGameOverClick(x: x, y: y)
          } else {
            pointerDown = true
            lastPointer = normalized(x: x, y: y)
          }
        }
      case SDL_MOUSEMOTION:
        if screen == .playing, pointerDown {
          let point = normalized(x: event.motion.x, y: event.motion.y)
          if let previous = lastPointer {
            trails.append(TrailSegment(from: previous, to: point, life: 0.18))
            let events = engine.slice(from: previous, to: point)
            handleEvents(events)
          }
          lastPointer = point
        }
      case SDL_MOUSEBUTTONUP:
        if event.button.button == UInt8(SDL_BUTTON_LEFT) {
          pointerDown = false
          lastPointer = nil
        }
      default:
        break
      }
    }
  }

  private func handleKey(_ key: SDL_Keycode) {
    switch key {
    case SDL_Keycode(SDLK_ESCAPE.rawValue):
      if screen == .playing || screen == .gameOver {
        screen = .menu
      } else {
        running = false
      }
    case SDL_Keycode(SDLK_r.rawValue), SDL_Keycode(SDLK_RETURN.rawValue):
      if screen != .playing {
        startRun(mode: selectedMode)
      }
    case SDL_Keycode(SDLK_1.rawValue):
      startRun(mode: .classic)
    case SDL_Keycode(SDLK_2.rawValue):
      startRun(mode: .zen)
    case SDL_Keycode(SDLK_3.rawValue):
      startRun(mode: .arcade)
    default:
      break
    }
  }

  private func menuButtons() -> [ButtonRect] {
    let btnW = min(280, windowWidth / 4)
    let btnH: Int32 = 88
    let gap: Int32 = 24
    let totalW = btnW * 3 + gap * 2
    let startX = (windowWidth - totalW) / 2
    let y = windowHeight / 2 + 20
    return [
      ButtonRect(
        mode: .classic,
        rect: SDL_Rect(x: startX, y: y, w: btnW, h: btnH),
        title: "CLASSIC",
        subtitle: "3 Lives • Bombs Kill"
      ),
      ButtonRect(
        mode: .zen,
        rect: SDL_Rect(x: startX + btnW + gap, y: y, w: btnW, h: btnH),
        title: "ZEN",
        subtitle: "90s • No Bombs"
      ),
      ButtonRect(
        mode: .arcade,
        rect: SDL_Rect(x: startX + (btnW + gap) * 2, y: y, w: btnW, h: btnH),
        title: "ARCADE",
        subtitle: "60s • Powers!"
      ),
    ]
  }

  private func handleMenuClick(x: Int32, y: Int32) {
    for button in menuButtons() where contains(button.rect, x: x, y: y) {
      startRun(mode: button.mode)
      return
    }
  }

  private func handleGameOverClick(x: Int32, y: Int32) {
    let playRect = SDL_Rect(
      x: windowWidth / 2 - 190,
      y: windowHeight / 2 + 90,
      w: 180,
      h: 56
    )
    let modesRect = SDL_Rect(
      x: windowWidth / 2 + 10,
      y: windowHeight / 2 + 90,
      w: 180,
      h: 56
    )
    if contains(playRect, x: x, y: y) {
      startRun(mode: selectedMode)
    } else if contains(modesRect, x: x, y: y) {
      screen = .menu
    }
  }

  private func handleEvents(_ events: [FruitNinjaEvent]) {
    for event in events {
      switch event {
      case .sliced(_, let kind, let pos, let angle, _):
        let isPumpkin = (kind == .pumpkin)
        if isPumpkin {
          playSFX(sliceSFX)
          spawnSplitHalves(at: pos, cutAngle: angle)
          splatters.append(
            SplatterDecal(
              x: pos.x,
              y: pos.y,
              radius: 0.048,
              r: 255,
              g: 128,
              b: 24,
              life: 2.2
            )
          )
        }
      case .combo(let count, let bonus, let pos):
        playSFX(dingSFX)
        hitStopRemaining = 0.035
        triggerShake(intensity: min(10, Double(count) * 2.2), duration: 0.22)
        callouts.append(
          FloatingCallout(
            text: "\(count)X COMBO! +\(bonus)",
            x: pos.x,
            y: pos.y - 0.05,
            r: 255,
            g: 230,
            b: 70,
            life: 1.0,
            large: true
          )
        )
      case .critical(_, let bonus, let pos):
        playSFX(dingSFX)
        callouts.append(
          FloatingCallout(
            text: "CRIT +\(bonus)!",
            x: pos.x,
            y: pos.y + 0.02,
            r: 120,
            g: 245,
            b: 255,
            life: 0.85,
            large: false
          )
        )
      case .powerActivated(let power, let pos):
        playSFX(dingSFX)
        let label: String
        let color: (UInt8, UInt8, UInt8)
        switch power {
        case .freeze:
          label = "FREEZE!"
          color = (85, 225, 255)
        case .frenzy:
          label = "FRENZY!"
          color = (255, 200, 45)
        case .doubleScore:
          label = "2X SCORE!"
          color = (90, 240, 125)
        }
        callouts.append(
          FloatingCallout(
            text: label,
            x: pos.x,
            y: pos.y,
            r: color.0,
            g: color.1,
            b: color.2,
            life: 1.0,
            large: true
          )
        )
      case .bombSliced(_, let pos, let fatal):
        playSFX(explodeSFX)
        triggerShake(intensity: 12, duration: 0.35)
        callouts.append(
          FloatingCallout(
            text: fatal ? "BOOM!" : "BOOM! -10",
            x: pos.x,
            y: pos.y,
            r: 255,
            g: 75,
            b: 75,
            life: 1.0,
            large: true
          )
        )
      case .dropped:
        callouts.append(
          FloatingCallout(
            text: "MISSED!",
            x: 0.5,
            y: 0.82,
            r: 255,
            g: 95,
            b: 95,
            life: 0.75,
            large: false
          )
        )
      case .gameOver:
        playSFX(screamSFX)
        screen = .gameOver
      case .waveLaunched:
        break
      }
    }
  }

  private func spawnSplitHalves(at pos: Vector2, cutAngle: Double) {
    let perp = cutAngle + .pi / 2
    let spread = 0.24
    for i in 0..<2 {
      let dir = i == 0 ? -1.0 : 1.0
      halves.append(
        SplitHalf(
          variant: i,
          x: pos.x,
          y: pos.y,
          vx: cos(perp) * dir * spread,
          vy: sin(perp) * dir * spread - 0.28,
          rotation: cutAngle,
          spin: dir * 6.5,
          life: 0.9
        )
      )
    }
  }

  private func triggerShake(intensity: Double, duration: Double) {
    shakeIntensity = max(shakeIntensity, intensity)
    shakeRemaining = max(shakeRemaining, duration)
  }

  private func updateEffects(dt: Double) {
    trails = trails.compactMap { seg in
      let life = seg.life - dt
      guard life > 0 else { return nil }
      return TrailSegment(from: seg.from, to: seg.to, life: life)
    }
    halves = halves.compactMap { half in
      let life = half.life - dt
      guard life > 0 else { return nil }
      return SplitHalf(
        variant: half.variant,
        x: half.x + half.vx * dt,
        y: half.y + half.vy * dt,
        vx: half.vx,
        vy: half.vy + 1.45 * dt,
        rotation: half.rotation + half.spin * dt,
        spin: half.spin,
        life: life
      )
    }
    splatters = splatters.compactMap { decal in
      let life = decal.life - dt
      guard life > 0 else { return nil }
      return SplatterDecal(
        x: decal.x,
        y: decal.y,
        radius: decal.radius,
        r: decal.r,
        g: decal.g,
        b: decal.b,
        life: life
      )
    }
    callouts = callouts.compactMap { c in
      let life = c.life - dt
      guard life > 0 else { return nil }
      return FloatingCallout(
        text: c.text,
        x: c.x,
        y: c.y - dt * 0.08,
        r: c.r,
        g: c.g,
        b: c.b,
        life: life,
        large: c.large
      )
    }
  }

  private func render(renderer: OpaquePointer) {
    let shakeX: Int32
    let shakeY: Int32
    if shakeRemaining > 0 {
      let s = Int32(shakeIntensity * (shakeRemaining / 0.35))
      shakeX = Int32.random(in: -s...s)
      shakeY = Int32.random(in: -s...s)
    } else {
      shakeX = 0
      shakeY = 0
    }

    var fullRect = SDL_Rect(x: shakeX, y: shakeY, w: windowWidth, h: windowHeight)
    if let bg = backgroundTex {
      SDL_RenderCopy(renderer, bg, nil, &fullRect)
    } else {
      SDL_SetRenderDrawColor(renderer, 18, 16, 30, 255)
      SDL_RenderClear(renderer)
    }

    // Power tint overlay.
    if screen == .playing {
      if engine.powerState.isFrozen {
        SDL_SetRenderDrawColor(renderer, 40, 180, 255, 42)
        SDL_RenderFillRect(renderer, &fullRect)
      } else if engine.powerState.isFrenzy {
        SDL_SetRenderDrawColor(renderer, 255, 160, 25, 36)
        SDL_RenderFillRect(renderer, &fullRect)
      }
    }

    switch screen {
    case .menu:
      renderMenu(renderer: renderer)
    case .playing:
      renderArena(renderer: renderer, shakeX: shakeX, shakeY: shakeY)
      renderHUD(renderer: renderer)
    case .gameOver:
      renderArena(renderer: renderer, shakeX: 0, shakeY: 0)
      renderGameOver(renderer: renderer)
    }

    SDL_RenderPresent(renderer)
  }

  private func renderMenu(renderer: OpaquePointer) {
    if let splash = splashTex {
      var bg = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
      SDL_SetTextureAlphaMod(splash, 150)
      SDL_RenderCopy(renderer, splash, nil, &bg)
    }
    var shade = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    SDL_SetRenderDrawColor(renderer, 12, 8, 22, 130)
    SDL_RenderFillRect(renderer, &shade)

    drawText(
      "PUMKIN RAID",
      font: fontLarge,
      x: windowWidth / 2,
      y: windowHeight / 2 - 120,
      color: SDL_Color(r: 255, g: 165, b: 40, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      "Slice fast. Dodge bombs. Chase 3X combos.",
      font: fontSmall,
      x: windowWidth / 2,
      y: windowHeight / 2 - 55,
      color: SDL_Color(r: 235, g: 240, b: 255, a: 220),
      centered: true,
      renderer: renderer
    )

    for button in menuButtons() {
      var r = button.rect
      SDL_SetRenderDrawColor(renderer, 36, 22, 54, 230)
      SDL_RenderFillRect(renderer, &r)
      SDL_SetRenderDrawColor(renderer, 255, 165, 55, 255)
      SDL_RenderDrawRect(renderer, &r)
      drawText(
        button.title,
        font: fontMedium,
        x: r.x + r.w / 2,
        y: r.y + 18,
        color: SDL_Color(r: 255, g: 235, b: 190, a: 255),
        centered: true,
        renderer: renderer
      )
      drawText(
        button.subtitle,
        font: fontSmall,
        x: r.x + r.w / 2,
        y: r.y + 52,
        color: SDL_Color(r: 185, g: 215, b: 255, a: 230),
        centered: true,
        renderer: renderer
      )
    }
  }

  private func renderArena(renderer: OpaquePointer, shakeX: Int32, shakeY: Int32) {
    let w = Double(windowWidth)
    let h = Double(windowHeight)

    // Splatters behind objects.
    for decal in splatters {
      let alpha = UInt8(min(200, max(0, Int(decal.life / 2.2 * 140))))
      let size = Int32(decal.radius * min(w, h) * 1.8)
      var r = SDL_Rect(
        x: Int32(decal.x * w) - size / 2 + shakeX,
        y: Int32(decal.y * h) - size / 2 + shakeY,
        w: size,
        h: size
      )
      SDL_SetRenderDrawColor(renderer, decal.r, decal.g, decal.b, alpha)
      SDL_RenderFillRect(renderer, &r)
    }

    // Active tossed items.
    for item in engine.items {
      let cx = Int32(item.position.x * w) + shakeX
      let cy = Int32(item.position.y * h) + shakeY
      let diameter = Int32(item.radius * min(w, h) * 2.15)
      var dst = SDL_Rect(x: cx - diameter / 2, y: cy - diameter / 2, w: diameter, h: diameter)
      let deg = item.rotation * 180.0 / .pi

      switch item.kind {
      case .pumpkin:
        if !pumpkinTextures.isEmpty {
          let tex = pumpkinTextures[item.variant % pumpkinTextures.count]
          SDL_SetTextureColorMod(tex, 255, 255, 255)
          SDL_RenderCopyEx(renderer, tex, nil, &dst, deg, nil, SDL_FLIP_NONE)
        } else {
          SDL_SetRenderDrawColor(renderer, 245, 125, 25, 255)
          SDL_RenderFillRect(renderer, &dst)
        }
      case .bomb:
        var aura = SDL_Rect(
          x: dst.x - 6,
          y: dst.y - 6,
          w: dst.w + 12,
          h: dst.h + 12
        )
        SDL_SetRenderDrawColor(renderer, 210, 40, 235, 120)
        SDL_RenderDrawRect(renderer, &aura)
        if let tex = pumpkinTextures.first {
          SDL_SetTextureColorMod(tex, 150, 40, 200)
          SDL_RenderCopyEx(renderer, tex, nil, &dst, deg, nil, SDL_FLIP_NONE)
          SDL_SetTextureColorMod(tex, 255, 255, 255)
        } else {
          SDL_SetRenderDrawColor(renderer, 165, 35, 205, 255)
          SDL_RenderFillRect(renderer, &dst)
        }
      case .power(let power):
        if !sweetTextures.isEmpty {
          let tex = sweetTextures[item.variant % sweetTextures.count]
          switch power {
          case .freeze: SDL_SetTextureColorMod(tex, 90, 230, 255)
          case .frenzy: SDL_SetTextureColorMod(tex, 255, 220, 50)
          case .doubleScore: SDL_SetTextureColorMod(tex, 90, 245, 125)
          }
          SDL_RenderCopyEx(renderer, tex, nil, &dst, deg, nil, SDL_FLIP_NONE)
          SDL_SetTextureColorMod(tex, 255, 255, 255)
        } else {
          SDL_SetRenderDrawColor(renderer, 90, 230, 255, 255)
          SDL_RenderFillRect(renderer, &dst)
        }
      }
    }

    // Flying split halves.
    for half in halves {
      let alpha = UInt8(min(255, max(0, Int(half.life / 0.9 * 255))))
      let size = Int32(0.08 * min(w, h))
      var dst = SDL_Rect(
        x: Int32(half.x * w) - size / 2 + shakeX,
        y: Int32(half.y * h) - size / 2 + shakeY,
        w: size,
        h: size
      )
      if !pieceTextures.isEmpty {
        let tex = pieceTextures[half.variant % pieceTextures.count]
        SDL_SetTextureAlphaMod(tex, alpha)
        SDL_RenderCopyEx(renderer, tex, nil, &dst, half.rotation * 180.0 / .pi, nil, SDL_FLIP_NONE)
        SDL_SetTextureAlphaMod(tex, 255)
      }
    }

    // Tapered glowing blade trail.
    for seg in trails {
      let ratio = seg.life / 0.18
      let alpha = UInt8(min(255, max(0, Int(ratio * 255))))
      SDL_SetRenderDrawColor(renderer, 160, 240, 255, alpha)
      let x1 = Int32(seg.from.x * w)
      let y1 = Int32(seg.from.y * h)
      let x2 = Int32(seg.to.x * w)
      let y2 = Int32(seg.to.y * h)
      SDL_RenderDrawLine(renderer, x1, y1, x2, y2)
      SDL_RenderDrawLine(renderer, x1 + 1, y1, x2 + 1, y2)
      SDL_RenderDrawLine(renderer, x1, y1 + 1, x2, y2 + 1)
    }

    // Floating callouts.
    for c in callouts {
      let alpha = UInt8(min(255, max(0, Int(c.life * 255))))
      drawText(
        c.text,
        font: c.large ? fontMedium : fontSmall,
        x: Int32(c.x * w),
        y: Int32(c.y * h),
        color: SDL_Color(r: c.r, g: c.g, b: c.b, a: alpha),
        centered: true,
        renderer: renderer
      )
    }
  }

  private func renderHUD(renderer: OpaquePointer) {
    drawText(
      "\(engine.score)",
      font: fontLarge,
      x: 24,
      y: 12,
      color: SDL_Color(r: 255, g: 225, b: 120, a: 255),
      centered: false,
      renderer: renderer
    )

    if engine.mode == .classic {
      let lives = engine.lives
      for i in 0..<3 {
        var box = SDL_Rect(x: windowWidth - 130 + Int32(i * 38), y: 24, w: 28, h: 28)
        if i < lives {
          SDL_SetRenderDrawColor(renderer, 255, 78, 78, 255)
        } else {
          SDL_SetRenderDrawColor(renderer, 60, 42, 52, 180)
        }
        SDL_RenderFillRect(renderer, &box)
        SDL_SetRenderDrawColor(renderer, 255, 220, 200, 200)
        SDL_RenderDrawRect(renderer, &box)
      }
    } else if let remaining = engine.remainingSeconds {
      let secs = Int(ceil(remaining))
      drawText(
        "\(secs)s",
        font: fontLarge,
        x: windowWidth - 110,
        y: 12,
        color: secs <= 10
          ? SDL_Color(r: 255, g: 90, b: 90, a: 255)
          : SDL_Color(r: 185, g: 235, b: 255, a: 255),
        centered: false,
        renderer: renderer
      )
    }

    if engine.powerState.isFrozen {
      drawText(
        "FREEZE",
        font: fontMedium,
        x: windowWidth / 2,
        y: 22,
        color: SDL_Color(r: 85, g: 225, b: 255, a: 255),
        centered: true,
        renderer: renderer
      )
    } else if engine.powerState.isFrenzy {
      drawText(
        "FRENZY!",
        font: fontMedium,
        x: windowWidth / 2,
        y: 22,
        color: SDL_Color(r: 255, g: 210, b: 50, a: 255),
        centered: true,
        renderer: renderer
      )
    } else if engine.powerState.isDoubleScore {
      drawText(
        "2X SCORE",
        font: fontMedium,
        x: windowWidth / 2,
        y: 22,
        color: SDL_Color(r: 90, g: 245, b: 125, a: 255),
        centered: true,
        renderer: renderer
      )
    }
  }

  private func renderGameOver(renderer: OpaquePointer) {
    var shade = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    SDL_SetRenderDrawColor(renderer, 16, 6, 16, 185)
    SDL_RenderFillRect(renderer, &shade)

    if let over = gameOverTex {
      var banner = SDL_Rect(
        x: windowWidth / 2 - 190,
        y: windowHeight / 2 - 180,
        w: 380,
        h: 120
      )
      SDL_RenderCopy(renderer, over, nil, &banner)
    } else {
      drawText(
        "GAME OVER",
        font: fontLarge,
        x: windowWidth / 2,
        y: windowHeight / 2 - 140,
        color: SDL_Color(r: 255, g: 95, b: 95, a: 255),
        centered: true,
        renderer: renderer
      )
    }

    let reasonText: String
    switch engine.endReason {
    case .threeDrops: reasonText = "Dropped 3 Pumpkins"
    case .bomb: reasonText = "Hit a Cursed Bomb!"
    case .timeUp: reasonText = "Time Up!"
    case nil: reasonText = ""
    }
    drawText(
      reasonText,
      font: fontMedium,
      x: windowWidth / 2,
      y: windowHeight / 2 - 42,
      color: SDL_Color(r: 255, g: 205, b: 155, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      "Score: \(engine.score)   •   Sliced: \(engine.slicedCount)   •   Best Combo: \(engine.bestCombo)",
      font: fontSmall,
      x: windowWidth / 2,
      y: windowHeight / 2 + 12,
      color: SDL_Color(r: 235, g: 245, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )

    let playRect = SDL_Rect(
      x: windowWidth / 2 - 190,
      y: windowHeight / 2 + 90,
      w: 180,
      h: 56
    )
    let modesRect = SDL_Rect(
      x: windowWidth / 2 + 10,
      y: windowHeight / 2 + 90,
      w: 180,
      h: 56
    )
    var p = playRect
    var m = modesRect
    SDL_SetRenderDrawColor(renderer, 220, 110, 28, 240)
    SDL_RenderFillRect(renderer, &p)
    SDL_SetRenderDrawColor(renderer, 255, 235, 190, 255)
    SDL_RenderDrawRect(renderer, &p)
    drawText(
      "PLAY AGAIN",
      font: fontSmall,
      x: p.x + p.w / 2,
      y: p.y + 18,
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )

    SDL_SetRenderDrawColor(renderer, 52, 38, 72, 240)
    SDL_RenderFillRect(renderer, &m)
    SDL_SetRenderDrawColor(renderer, 180, 215, 255, 255)
    SDL_RenderDrawRect(renderer, &m)
    drawText(
      "MODES",
      font: fontSmall,
      x: m.x + m.w / 2,
      y: m.y + 18,
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )
  }

  private func drawText(
    _ text: String,
    font: OpaquePointer?,
    x: Int32,
    y: Int32,
    color: SDL_Color,
    centered: Bool,
    renderer: OpaquePointer
  ) {
    guard let font, !text.isEmpty,
      let surface = TTF_RenderUTF8_Blended(font, text, color)
    else { return }
    defer { SDL_FreeSurface(surface) }
    guard let texture = SDL_CreateTextureFromSurface(renderer, surface) else { return }
    defer { SDL_DestroyTexture(texture) }
    let w = surface.pointee.w
    let h = surface.pointee.h
    var dst = SDL_Rect(x: centered ? x - w / 2 : x, y: y, w: w, h: h)
    SDL_RenderCopy(renderer, texture, nil, &dst)
  }

  private func playSFX(_ chunk: UnsafeMutablePointer<Mix_Chunk>?) {
    guard audioReady, let chunk else { return }
    Mix_PlayChannel(-1, chunk, 0)
  }

  private func contains(_ rect: SDL_Rect, x: Int32, y: Int32) -> Bool {
    x >= rect.x && x <= rect.x + rect.w && y >= rect.y && y <= rect.y + rect.h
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

exit(FruitNinjaLinuxApp().run())
