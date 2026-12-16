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

private struct ManagedTexture {
  let pointer: OpaquePointer
  let width: Int32
  let height: Int32

  var aspect: Double {
    guard height > 0 else { return 1.0 }
    return Double(width) / Double(height)
  }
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

private struct SplatterDrop {
  let dx: Double
  let dy: Double
  let radiusScale: Double
}

private struct SplatterDecal {
  let x: Double
  let y: Double
  let radius: Double
  let r: UInt8
  let g: UInt8
  let b: UInt8
  let drops: [SplatterDrop]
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

  private var backgroundTex: ManagedTexture?
  private var splashTex: ManagedTexture?
  private var gameOverBackdropTex: ManagedTexture?
  private var gameOverBannerTex: ManagedTexture?
  private var panelTex: ManagedTexture?
  private var primaryButtonTex: ManagedTexture?
  private var secondaryButtonTex: ManagedTexture?
  private var phantomTex: ManagedTexture?
  private var bombTex: ManagedTexture?
  private var powerOrbTex: ManagedTexture?
  private var pumpkinTextures: [ManagedTexture] = []
  private var sweetTextures: [ManagedTexture] = []
  private var pieceTextures: [ManagedTexture] = []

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

  // Ghost blade-wielding hero state (purely visual — never causes self-collision deaths).
  private var ghostPos = Vector2(x: 0.5, y: 0.72)
  private var ghostTarget = Vector2(x: 0.5, y: 0.72)
  private var ghostTilt = 0.0
  private var animationClock = 0.0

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
      animationClock += dt

      pollEvents()

      if screen == .playing {
        if hitStopRemaining > 0 {
          hitStopRemaining = max(0, hitStopRemaining - dt)
        } else {
          let events = engine.step(deltaTime: dt)
          handleEvents(events)
        }
      }

      updateGhost(dt: dt)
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
    let hdDir = imgDir + "/HD"
    backgroundTex =
      loadTexture(hdDir + "/background-wide-hd.jpg", renderer: renderer)
      ?? loadTexture(imgDir + "/Adaptive/background-wide.jpg", renderer: renderer)
      ?? loadTexture(imgDir + "/background.png", renderer: renderer)
    splashTex =
      loadTexture(hdDir + "/splash-wide-hd.jpg", renderer: renderer)
      ?? loadTexture(imgDir + "/Adaptive/splash-backdrop-tablet.png", renderer: renderer)
      ?? loadTexture(imgDir + "/splashscreen.png", renderer: renderer)
    gameOverBackdropTex =
      loadTexture(hdDir + "/gameover-wide-hd.jpg", renderer: renderer)
      ?? loadTexture(imgDir + "/Adaptive/gameover-backdrop-tablet.png", renderer: renderer)
      ?? backgroundTex
    gameOverBannerTex =
      loadTexture(imgDir + "/gameovertext1.png", renderer: renderer)
      ?? loadTexture(imgDir + "/gameover.png", renderer: renderer)
    panelTex = loadTexture(imgDir + "/leaderboard-panel.png", renderer: renderer)
    primaryButtonTex = loadTexture(imgDir + "/raid-primary-button-v2.png", renderer: renderer)
    secondaryButtonTex = loadTexture(imgDir + "/raid-secondary-button-v2.png", renderer: renderer)
    phantomTex =
      loadTexture(hdDir + "/phantom-hd.png", renderer: renderer)
      ?? loadTexture(imgDir + "/phantom.png", renderer: renderer)
    bombTex = loadTexture(hdDir + "/bomb-hd.png", renderer: renderer)
    powerOrbTex = loadTexture(hdDir + "/power-orb-hd.png", renderer: renderer)

    if let hdPumpkin = loadTexture(hdDir + "/pumpkin-hd.png", renderer: renderer) {
      pumpkinTextures.append(hdPumpkin)
    } else {
      for i in 1...3 {
        if let tex = loadTexture(imgDir + "/pumpkin\(i).png", renderer: renderer) {
          pumpkinTextures.append(tex)
        }
      }
    }
    if let hdOrb = powerOrbTex {
      sweetTextures.append(hdOrb)
    } else {
      for i in 1...3 {
        if let tex = loadTexture(imgDir + "/sweet\(i).png", renderer: renderer) {
          sweetTextures.append(tex)
        }
      }
    }
    if let leftHalf = loadTexture(hdDir + "/pumpkin-half-left-hd.png", renderer: renderer),
      let rightHalf = loadTexture(hdDir + "/pumpkin-half-right-hd.png", renderer: renderer)
    {
      pieceTextures.append(leftHalf)
      pieceTextures.append(rightHalf)
    } else {
      for i in 1...2 {
        if let tex = loadTexture(imgDir + "/pumpkin_piece\(i).png", renderer: renderer) {
          pieceTextures.append(tex)
        }
      }
    }

    let fontDir = resourcesPath + "/Fonts"
    fontLarge =
      TTF_OpenFont(fontDir + "/Creepsville.ttf", 58)
      ?? TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 50)
    fontMedium = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 28)
    fontSmall = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 19)

    if audioReady {
      let audioDir = resourcesPath + "/Audio"
      music = Mix_LoadMUS(audioDir + "/mysterious_house.mp3")
      sliceSFX = Mix_LoadWAV(audioDir + "/slice.wav")
      explodeSFX = Mix_LoadWAV(audioDir + "/explode.wav")
      dingSFX = Mix_LoadWAV(audioDir + "/ding.wav")
      screamSFX = Mix_LoadWAV(audioDir + "/female_scream.wav")
    }
  }

  private func loadTexture(_ path: String, renderer: OpaquePointer) -> ManagedTexture? {
    guard let ptr = IMG_LoadTexture(renderer, path) else { return nil }
    var w: Int32 = 0
    var h: Int32 = 0
    SDL_QueryTexture(ptr, nil, nil, &w, &h)
    guard w > 0, h > 0 else {
      SDL_DestroyTexture(ptr)
      return nil
    }
    return ManagedTexture(pointer: ptr, width: w, height: h)
  }

  private func freeTexturesAndFonts() {
    let singles: [ManagedTexture?] = [
      backgroundTex, splashTex, gameOverBackdropTex, gameOverBannerTex,
      panelTex, primaryButtonTex, secondaryButtonTex, phantomTex, bombTex, powerOrbTex,
    ]
    var seen = Set<OpaquePointer>()
    for case let tex? in singles where seen.insert(tex.pointer).inserted {
      SDL_DestroyTexture(tex.pointer)
    }
    for tex in pumpkinTextures where seen.insert(tex.pointer).inserted {
      SDL_DestroyTexture(tex.pointer)
    }
    for tex in sweetTextures where seen.insert(tex.pointer).inserted {
      SDL_DestroyTexture(tex.pointer)
    }
    for tex in pieceTextures where seen.insert(tex.pointer).inserted {
      SDL_DestroyTexture(tex.pointer)
    }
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
    ghostPos = Vector2(x: 0.5, y: 0.72)
    ghostTarget = ghostPos
    ghostTilt = 0
    screen = .playing
  }

  private func updateGhost(dt: Double) {
    let ease = min(1.0, dt * 16.0)
    let dx = ghostTarget.x - ghostPos.x
    let dy = ghostTarget.y - ghostPos.y
    ghostPos = Vector2(x: ghostPos.x + dx * ease, y: ghostPos.y + dy * ease)
    let desiredTilt = min(22.0, max(-22.0, dx * 260.0))
    ghostTilt += (desiredTilt - ghostTilt) * min(1.0, dt * 12.0)
  }

  private func pollEvents() {
    var event = SDL_Event()
    while SDL_PollEvent(&event) != 0 {
      switch SDL_EventType(event.type) {
      case SDL_QUIT:
        running = false
      case SDL_WINDOWEVENT:
        if event.window.event == UInt8(SDL_WINDOWEVENT_SIZE_CHANGED.rawValue) {
          windowWidth = max(640, event.window.data1)
          windowHeight = max(420, event.window.data2)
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
            let point = normalized(x: x, y: y)
            pointerDown = true
            lastPointer = point
            ghostTarget = point
          }
        }
      case SDL_MOUSEMOTION:
        let point = normalized(x: event.motion.x, y: event.motion.y)
        ghostTarget = point
        if screen == .playing, pointerDown {
          if let previous = lastPointer {
            trails.append(TrailSegment(from: previous, to: point, life: 0.20))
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
    let btnW = min(290, max(200, (windowWidth - 120) / 3))
    let btnH: Int32 = 104
    let gap: Int32 = 24
    let totalW = btnW * 3 + gap * 2
    let startX = (windowWidth - totalW) / 2
    let y = windowHeight / 2 + 60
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

  private func gameOverButtonRects() -> (play: SDL_Rect, modes: SDL_Rect) {
    let btnW: Int32 = 210
    let btnH: Int32 = 64
    let gap: Int32 = 24
    let y = windowHeight / 2 + 110
    let play = SDL_Rect(x: windowWidth / 2 - btnW - gap / 2, y: y, w: btnW, h: btnH)
    let modes = SDL_Rect(x: windowWidth / 2 + gap / 2, y: y, w: btnW, h: btnH)
    return (play, modes)
  }

  private func handleMenuClick(x: Int32, y: Int32) {
    for button in menuButtons() where contains(button.rect, x: x, y: y) {
      startRun(mode: button.mode)
      return
    }
  }

  private func handleGameOverClick(x: Int32, y: Int32) {
    let rects = gameOverButtonRects()
    if contains(rects.play, x: x, y: y) {
      startRun(mode: selectedMode)
    } else if contains(rects.modes, x: x, y: y) {
      screen = .menu
    }
  }

  private func handleEvents(_ events: [FruitNinjaEvent]) {
    for event in events {
      switch event {
      case .sliced(let id, let kind, let pos, let angle, _):
        if kind == .pumpkin {
          playSFX(sliceSFX)
          spawnSplitHalves(at: pos, cutAngle: angle)
          splatters.append(makeSplatter(at: pos, seed: id, r: 255, g: 132, b: 28))
        }
      case .combo(let count, let bonus, let pos):
        playSFX(dingSFX)
        hitStopRemaining = 0.035
        triggerShake(intensity: min(10, Double(count) * 2.2), duration: 0.22)
        callouts.append(
          FloatingCallout(
            text: "\(count)X COMBO! +\(bonus)",
            x: pos.x,
            y: max(0.18, pos.y - 0.06),
            r: 255,
            g: 230,
            b: 75,
            life: 1.05,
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
            y: max(0.18, pos.y),
            r: color.0,
            g: color.1,
            b: color.2,
            life: 1.0,
            large: true
          )
        )
      case .bombSliced(let id, let pos, let fatal):
        playSFX(explodeSFX)
        triggerShake(intensity: 12, duration: 0.35)
        splatters.append(makeSplatter(at: pos, seed: id, r: 175, g: 55, b: 225))
        callouts.append(
          FloatingCallout(
            text: fatal ? "BOOM!" : "BOOM! -10",
            x: pos.x,
            y: pos.y,
            r: 255,
            g: 80,
            b: 80,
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

  private func makeSplatter(at pos: Vector2, seed: Int, r: UInt8, g: UInt8, b: UInt8)
    -> SplatterDecal
  {
    var rng = SwiftCore.SeededRandomNumberGenerator(seed: UInt64(max(1, seed * 7_919)))
    var drops: [SplatterDrop] = [SplatterDrop(dx: 0, dy: 0, radiusScale: 0.7)]
    for _ in 0..<7 {
      let ang = rng.nextDouble() * .pi * 2
      let dist = 0.55 + rng.nextDouble() * 1.15
      let scale = 0.16 + rng.nextDouble() * 0.28
      drops.append(SplatterDrop(dx: cos(ang) * dist, dy: sin(ang) * dist, radiusScale: scale))
    }
    return SplatterDecal(
      x: pos.x,
      y: pos.y,
      radius: 0.044,
      r: r,
      g: g,
      b: b,
      drops: drops,
      life: 2.2
    )
  }

  private func spawnSplitHalves(at pos: Vector2, cutAngle: Double) {
    let perp = cutAngle + .pi / 2
    let spread = 0.25
    for i in 0..<2 {
      let dir = i == 0 ? -1.0 : 1.0
      halves.append(
        SplitHalf(
          variant: i,
          x: pos.x,
          y: pos.y,
          vx: cos(perp) * dir * spread,
          vy: sin(perp) * dir * spread - 0.30,
          rotation: cutAngle,
          spin: dir * 6.5,
          life: 0.95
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
        drops: decal.drops,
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
      let s = max(1, Int32(shakeIntensity * (shakeRemaining / 0.35)))
      shakeX = Int32.random(in: -s...s)
      shakeY = Int32.random(in: -s...s)
    } else {
      shakeX = 0
      shakeY = 0
    }

    var fullRect = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    switch screen {
    case .menu:
      renderMenu(renderer: renderer)
    case .playing:
      if let bg = backgroundTex {
        drawCover(bg, into: fullRect, offsetX: shakeX, offsetY: shakeY, renderer: renderer)
      } else {
        SDL_SetRenderDrawColor(renderer, 18, 16, 30, 255)
        SDL_RenderClear(renderer)
      }
      if engine.powerState.isFrozen {
        SDL_SetRenderDrawColor(renderer, 40, 180, 255, 42)
        SDL_RenderFillRect(renderer, &fullRect)
      } else if engine.powerState.isFrenzy {
        SDL_SetRenderDrawColor(renderer, 255, 160, 25, 36)
        SDL_RenderFillRect(renderer, &fullRect)
      }
      renderArena(renderer: renderer, shakeX: shakeX, shakeY: shakeY)
      renderHUD(renderer: renderer)
    case .gameOver:
      renderGameOver(renderer: renderer)
    }

    SDL_RenderPresent(renderer)
  }

  private func renderMenu(renderer: OpaquePointer) {
    let full = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    if let splash = splashTex {
      drawCover(splash, into: full, offsetX: 0, offsetY: 0, renderer: renderer)
    } else if let bg = backgroundTex {
      drawCover(bg, into: full, offsetX: 0, offsetY: 0, renderer: renderer)
    } else {
      SDL_SetRenderDrawColor(renderer, 18, 14, 30, 255)
      SDL_RenderClear(renderer)
    }

    var shade = full
    SDL_SetRenderDrawColor(renderer, 10, 6, 20, 120)
    SDL_RenderFillRect(renderer, &shade)

    // Floating ghost hero above title cards.
    if let phantom = phantomTex {
      let bob = Int32(sin(animationClock * 2.6) * 10.0)
      drawFit(
        phantom,
        centerX: windowWidth / 2,
        centerY: windowHeight / 2 - 175 + bob,
        maxWidth: 138,
        maxHeight: 138,
        angleDeg: sin(animationClock * 1.4) * 5.0,
        renderer: renderer
      )
    }

    drawText(
      "PUMKIN RAID",
      font: fontLarge,
      x: windowWidth / 2,
      y: windowHeight / 2 - 86,
      color: SDL_Color(r: 255, g: 170, b: 45, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      "Slice with your ghost blade. Dodge cursed bombs. Chase 3X combos.",
      font: fontSmall,
      x: windowWidth / 2,
      y: windowHeight / 2 - 16,
      color: SDL_Color(r: 235, g: 242, b: 255, a: 235),
      centered: true,
      renderer: renderer
    )

    for button in menuButtons() {
      var r = button.rect
      if let panel = panelTex {
        SDL_SetTextureAlphaMod(panel.pointer, 225)
        drawCover(panel, into: r, offsetX: 0, offsetY: 0, renderer: renderer)
        SDL_SetTextureAlphaMod(panel.pointer, 255)
      } else {
        SDL_SetRenderDrawColor(renderer, 36, 22, 54, 235)
        SDL_RenderFillRect(renderer, &r)
      }
      SDL_SetRenderDrawColor(renderer, 255, 175, 65, 235)
      SDL_RenderDrawRect(renderer, &r)
      drawText(
        button.title,
        font: fontMedium,
        x: r.x + r.w / 2,
        y: r.y + 22,
        color: SDL_Color(r: 255, g: 238, b: 196, a: 255),
        centered: true,
        renderer: renderer
      )
      drawText(
        button.subtitle,
        font: fontSmall,
        x: r.x + r.w / 2,
        y: r.y + 62,
        color: SDL_Color(r: 190, g: 222, b: 255, a: 240),
        centered: true,
        renderer: renderer
      )
    }
  }

  private func renderArena(renderer: OpaquePointer, shakeX: Int32, shakeY: Int32) {
    let w = Double(windowWidth)
    let h = Double(windowHeight)
    let minDim = min(w, h)

    // Organic circular juice splatter decals behind active sprites.
    for decal in splatters {
      let alpha = UInt8(min(185, max(0, Int(decal.life / 2.2 * 135))))
      let baseR = decal.radius * minDim
      let cx = Int32(decal.x * w) + shakeX
      let cy = Int32(decal.y * h) + shakeY
      SDL_SetRenderDrawColor(renderer, decal.r, decal.g, decal.b, alpha)
      for drop in decal.drops {
        let dr = max(3, Int32(baseR * drop.radiusScale))
        fillCircle(
          renderer: renderer,
          cx: cx + Int32(drop.dx * baseR),
          cy: cy + Int32(drop.dy * baseR),
          radius: dr
        )
      }
    }

    // Active tossed items (strict aspect-fit).
    for item in engine.items {
      let cx = Int32(item.position.x * w) + shakeX
      let cy = Int32(item.position.y * h) + shakeY
      let maxDim = Int32(item.radius * minDim * 2.35)
      let deg = item.rotation * 180.0 / .pi

      switch item.kind {
      case .pumpkin:
        SDL_SetRenderDrawColor(renderer, 0, 0, 0, 65)
        fillCircle(renderer: renderer, cx: cx, cy: cy + 6, radius: maxDim / 2 - 4)
        if !pumpkinTextures.isEmpty {
          let tex = pumpkinTextures[item.variant % pumpkinTextures.count]
          SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
          drawFit(tex, centerX: cx, centerY: cy, maxWidth: maxDim, maxHeight: maxDim, angleDeg: deg, renderer: renderer)
        }
      case .bomb:
        let pulse = Int32(sin(animationClock * 10.0) * 5.0)
        SDL_SetRenderDrawColor(renderer, 205, 45, 240, 88)
        fillCircle(renderer: renderer, cx: cx, cy: cy, radius: maxDim / 2 + 8 + pulse)
        if let bomb = bombTex {
          drawFit(bomb, centerX: cx, centerY: cy, maxWidth: maxDim, maxHeight: maxDim, angleDeg: deg, renderer: renderer)
        } else if let tex = pumpkinTextures.first {
          SDL_SetTextureColorMod(tex.pointer, 155, 42, 210)
          drawFit(tex, centerX: cx, centerY: cy, maxWidth: maxDim, maxHeight: maxDim, angleDeg: deg, renderer: renderer)
          SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
        }
      case .power(let power):
        let glow: (UInt8, UInt8, UInt8)
        switch power {
        case .freeze: glow = (80, 228, 255)
        case .frenzy: glow = (255, 218, 48)
        case .doubleScore: glow = (85, 245, 125)
        }
        SDL_SetRenderDrawColor(renderer, glow.0, glow.1, glow.2, 80)
        fillCircle(renderer: renderer, cx: cx, cy: cy, radius: maxDim / 2 + 6)
        if !sweetTextures.isEmpty {
          let tex = sweetTextures[item.variant % sweetTextures.count]
          SDL_SetTextureColorMod(tex.pointer, glow.0, glow.1, glow.2)
          drawFit(tex, centerX: cx, centerY: cy, maxWidth: maxDim, maxHeight: maxDim, angleDeg: deg, renderer: renderer)
          SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
        }
      }
    }

    // Flying split halves (aspect-fit).
    for half in halves {
      let alpha = UInt8(min(255, max(0, Int(half.life / 0.95 * 255))))
      let maxDim = Int32(0.115 * minDim)
      if !pieceTextures.isEmpty {
        let tex = pieceTextures[half.variant % pieceTextures.count]
        SDL_SetTextureAlphaMod(tex.pointer, alpha)
        drawFit(
          tex,
          centerX: Int32(half.x * w) + shakeX,
          centerY: Int32(half.y * h) + shakeY,
          maxWidth: maxDim,
          maxHeight: maxDim,
          angleDeg: half.rotation * 180.0 / .pi,
          renderer: renderer
        )
        SDL_SetTextureAlphaMod(tex.pointer, 255)
      }
    }

    // Ghost blade-wielding hero (smoothly follows cursor, purely visual).
    let gx = Int32(ghostPos.x * w) + shakeX
    let gy = Int32(ghostPos.y * h + sin(animationClock * 4.5) * 6.0) + shakeY
    let gSize = Int32(0.115 * minDim)
    SDL_SetRenderDrawColor(renderer, 125, 232, 255, pointerDown ? 78 : 42)
    fillCircle(renderer: renderer, cx: gx, cy: gy, radius: gSize / 2)
    if let phantom = phantomTex {
      drawFit(
        phantom,
        centerX: gx,
        centerY: gy,
        maxWidth: gSize,
        maxHeight: gSize,
        angleDeg: ghostTilt,
        renderer: renderer
      )
    }

    // Glowing multi-layer tapered blade trail.
    for seg in trails {
      let ratio = seg.life / 0.20
      let outerAlpha = UInt8(min(200, max(0, Int(ratio * 180))))
      let coreAlpha = UInt8(min(255, max(0, Int(ratio * 255))))
      let x1 = Int32(seg.from.x * w)
      let y1 = Int32(seg.from.y * h)
      let x2 = Int32(seg.to.x * w)
      let y2 = Int32(seg.to.y * h)
      SDL_SetRenderDrawColor(renderer, 85, 225, 255, outerAlpha)
      for ox in Int32(-2)...Int32(2) {
        SDL_RenderDrawLine(renderer, x1 + ox, y1, x2 + ox, y2)
        SDL_RenderDrawLine(renderer, x1, y1 + ox, x2, y2 + ox)
      }
      SDL_SetRenderDrawColor(renderer, 255, 255, 255, coreAlpha)
      SDL_RenderDrawLine(renderer, x1, y1, x2, y2)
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
      x: 28,
      y: 16,
      color: SDL_Color(r: 255, g: 228, b: 128, a: 255),
      centered: false,
      renderer: renderer
    )

    if engine.mode == .classic {
      let lives = engine.lives
      for i in 0..<3 {
        let cx = windowWidth - 118 + Int32(i * 38)
        let cy: Int32 = 42
        if i < lives {
          SDL_SetRenderDrawColor(renderer, 255, 82, 82, 255)
        } else {
          SDL_SetRenderDrawColor(renderer, 58, 38, 52, 165)
        }
        fillCircle(renderer: renderer, cx: cx, cy: cy, radius: 13)
      }
    } else if let remaining = engine.remainingSeconds {
      let secs = Int(ceil(remaining))
      drawText(
        "\(secs)s",
        font: fontLarge,
        x: windowWidth - 118,
        y: 16,
        color: secs <= 10
          ? SDL_Color(r: 255, g: 92, b: 92, a: 255)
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
        y: 26,
        color: SDL_Color(r: 85, g: 225, b: 255, a: 255),
        centered: true,
        renderer: renderer
      )
    } else if engine.powerState.isFrenzy {
      drawText(
        "FRENZY!",
        font: fontMedium,
        x: windowWidth / 2,
        y: 26,
        color: SDL_Color(r: 255, g: 210, b: 50, a: 255),
        centered: true,
        renderer: renderer
      )
    } else if engine.powerState.isDoubleScore {
      drawText(
        "2X SCORE",
        font: fontMedium,
        x: windowWidth / 2,
        y: 26,
        color: SDL_Color(r: 90, g: 245, b: 125, a: 255),
        centered: true,
        renderer: renderer
      )
    }
  }

  private func renderGameOver(renderer: OpaquePointer) {
    let full = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    if let bg = gameOverBackdropTex {
      drawCover(bg, into: full, offsetX: 0, offsetY: 0, renderer: renderer)
    }
    var shade = full
    SDL_SetRenderDrawColor(renderer, 12, 6, 18, 150)
    SDL_RenderFillRect(renderer, &shade)

    if let over = gameOverBannerTex {
      drawFit(
        over,
        centerX: windowWidth / 2,
        centerY: windowHeight / 2 - 148,
        maxWidth: 420,
        maxHeight: 130,
        angleDeg: 0,
        renderer: renderer
      )
    } else {
      drawText(
        "GAME OVER",
        font: fontLarge,
        x: windowWidth / 2,
        y: windowHeight / 2 - 180,
        color: SDL_Color(r: 255, g: 95, b: 95, a: 255),
        centered: true,
        renderer: renderer
      )
    }

    // Styled stats card using leaderboard-panel.png.
    let cardW = min(540, windowWidth - 80)
    let cardH: Int32 = 136
    var card = SDL_Rect(
      x: (windowWidth - cardW) / 2,
      y: windowHeight / 2 - 60,
      w: cardW,
      h: cardH
    )
    if let panel = panelTex {
      SDL_SetTextureAlphaMod(panel.pointer, 235)
      drawCover(panel, into: card, offsetX: 0, offsetY: 0, renderer: renderer)
      SDL_SetTextureAlphaMod(panel.pointer, 255)
    } else {
      SDL_SetRenderDrawColor(renderer, 28, 18, 42, 235)
      SDL_RenderFillRect(renderer, &card)
    }
    SDL_SetRenderDrawColor(renderer, 255, 175, 75, 220)
    SDL_RenderDrawRect(renderer, &card)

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
      y: card.y + 22,
      color: SDL_Color(r: 255, g: 208, b: 150, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      "Score: \(engine.score)   •   Sliced: \(engine.slicedCount)   •   Best Combo: \(engine.bestCombo)",
      font: fontSmall,
      x: windowWidth / 2,
      y: card.y + 78,
      color: SDL_Color(r: 238, g: 245, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )

    let rects = gameOverButtonRects()
    if let primary = primaryButtonTex {
      drawFit(
        primary,
        centerX: rects.play.x + rects.play.w / 2,
        centerY: rects.play.y + rects.play.h / 2,
        maxWidth: rects.play.w,
        maxHeight: rects.play.h,
        angleDeg: 0,
        renderer: renderer
      )
    } else {
      var p = rects.play
      SDL_SetRenderDrawColor(renderer, 220, 110, 28, 240)
      SDL_RenderFillRect(renderer, &p)
    }
    drawText(
      "PLAY AGAIN",
      font: fontSmall,
      x: rects.play.x + rects.play.w / 2,
      y: rects.play.y + 21,
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )

    if let secondary = secondaryButtonTex {
      drawFit(
        secondary,
        centerX: rects.modes.x + rects.modes.w / 2,
        centerY: rects.modes.y + rects.modes.h / 2,
        maxWidth: rects.modes.w,
        maxHeight: rects.modes.h,
        angleDeg: 0,
        renderer: renderer
      )
    } else {
      var m = rects.modes
      SDL_SetRenderDrawColor(renderer, 52, 38, 72, 240)
      SDL_RenderFillRect(renderer, &m)
    }
    drawText(
      "MODES",
      font: fontSmall,
      x: rects.modes.x + rects.modes.w / 2,
      y: rects.modes.y + 21,
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )
  }

  /// Aspect-fill (`cover`) rendering — crops cleanly instead of squishing/stretching.
  private func drawCover(
    _ tex: ManagedTexture,
    into dst: SDL_Rect,
    offsetX: Int32,
    offsetY: Int32,
    renderer: OpaquePointer
  ) {
    let dstAspect = Double(max(1, dst.w)) / Double(max(1, dst.h))
    let srcAspect = tex.aspect
    var src = SDL_Rect(x: 0, y: 0, w: tex.width, h: tex.height)
    if srcAspect > dstAspect {
      let croppedW = Int32(Double(tex.height) * dstAspect)
      src.x = (tex.width - croppedW) / 2
      src.w = croppedW
    } else {
      let croppedH = Int32(Double(tex.width) / dstAspect)
      src.y = (tex.height - croppedH) / 2
      src.h = croppedH
    }
    var out = SDL_Rect(x: dst.x + offsetX, y: dst.y + offsetY, w: dst.w, h: dst.h)
    SDL_RenderCopy(renderer, tex.pointer, &src, &out)
  }

  /// Aspect-fit rendering — preserves exact native sprite proportions.
  private func drawFit(
    _ tex: ManagedTexture,
    centerX: Int32,
    centerY: Int32,
    maxWidth: Int32,
    maxHeight: Int32,
    angleDeg: Double,
    renderer: OpaquePointer
  ) {
    let scale = min(Double(maxWidth) / Double(tex.width), Double(maxHeight) / Double(tex.height))
    let drawW = max(1, Int32((Double(tex.width) * scale).rounded()))
    let drawH = max(1, Int32((Double(tex.height) * scale).rounded()))
    var dst = SDL_Rect(x: centerX - drawW / 2, y: centerY - drawH / 2, w: drawW, h: drawH)
    if abs(angleDeg) < 0.01 {
      SDL_RenderCopy(renderer, tex.pointer, nil, &dst)
    } else {
      SDL_RenderCopyEx(renderer, tex.pointer, nil, &dst, angleDeg, nil, SDL_FLIP_NONE)
    }
  }

  private func fillCircle(renderer: OpaquePointer, cx: Int32, cy: Int32, radius: Int32) {
    guard radius > 0 else { return }
    let r2 = radius * radius
    for dy in (-radius)...radius {
      let dx = Int32(Double(r2 - dy * dy).squareRoot())
      SDL_RenderDrawLine(renderer, cx - dx, cy + dy, cx + dx, cy + dy)
    }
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
