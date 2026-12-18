// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import CSDL2
import Foundation
import SwiftCoreGames
import SwiftCore

private final class PumkinRaidLinuxApp {
  private var window: OpaquePointer?
  private var renderer: OpaquePointer?
  private var fontLarge: OpaquePointer?
  private var fontScoreLarge: OpaquePointer?
  private var fontMedium: OpaquePointer?
  private var fontSmall: OpaquePointer?

  private var backgroundTex: ManagedTexture?
  private var splashTex: ManagedTexture?
  private var gameOverBackdropTex: ManagedTexture?
  private var gameOverBannerTex: ManagedTexture?
  private var sealBannerTex: ManagedTexture?
  private var themeMansionTex: ManagedTexture?
  private var themeSnowmanTex: ManagedTexture?
  private var themeDucklingTex: ManagedTexture?
  private var winterHeroTex: ManagedTexture?
  private var winterTargetTex: ManagedTexture?
  private var winterHalfLeftTex: ManagedTexture?
  private var winterHalfRightTex: ManagedTexture?
  private var winterHazardTex: ManagedTexture?
  private var winterPowerTex: ManagedTexture?
  private var duckHeroTex: ManagedTexture?
  private var duckTargetTex: ManagedTexture?
  private var duckHalfLeftTex: ManagedTexture?
  private var duckHalfRightTex: ManagedTexture?
  private var duckHazardTex: ManagedTexture?
  private var duckPower1Tex: ManagedTexture?
  private var duckPower2Tex: ManagedTexture?
  private var panelTex: ManagedTexture?
  private var primaryButtonTex: ManagedTexture?
  private var secondaryButtonTex: ManagedTexture?
  private var phantomTex: ManagedTexture?
  private var phantomWieldingTex: ManagedTexture?
  private var ghostHandTex: ManagedTexture?
  private var ectoplasmBladeTex: ManagedTexture?
  private var bombTex: ManagedTexture?
  private var powerOrbTex: ManagedTexture?
  private var modeRingTex: ManagedTexture?
  private var pumpkinTextures: [ManagedTexture] = []
  private var sweetTextures: [ManagedTexture] = []
  private var pieceTextures: [ManagedTexture] = []

  private var music: OpaquePointer?
  private var sliceSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var whooshSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var explodeSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var dingSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var screamSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var fuseSFX: UnsafeMutablePointer<Mix_Chunk>?
  private var fuseChannel: Int32 = -1
  private var sliceChunks: [UnsafeMutablePointer<Mix_Chunk>] = []
  private var whooshChunks: [UnsafeMutablePointer<Mix_Chunk>] = []
  private var comboChimeChunks: [UnsafeMutablePointer<Mix_Chunk>] = []
  private var comboPitchBuffers: [UnsafeMutablePointer<UInt8>] = []
  private var audioReady = false
  private var isMuted = false
  private var whooshCooldown = 0.0
  private var gameController: OpaquePointer?
  private var padAxisX = 0.0
  private var padAxisY = 0.0
  private var padSlashing = false
  private var padCursor = Vector2(x: 0.5, y: 0.65)
  private var runParries = 0
  private var runBestBlitz = 0
  private var lastCountdownSecond = -1

  private var running = true
  private var isPaused = false
  private var showHowToPlay = false
  private var showStickerBook = false
  private var showDojoModal = false
  private var gameOverClock = 0.0
  private var lastInputDevice: InputDevice = .pointer
  private var didTelegraphSoulCharge = false
  private var droplets: [SliceDroplet] = []
  private var currentGhostSamples: [GhostSample] = []
  private var activeGhostSamples: [GhostSample] = []
  private var ghostSampleTimer = 0.0
  private var windowWidth: Int32 = 1_120
  private var windowHeight: Int32 = 720
  private var screen: AppScreen = .menu
  private var selectedMode: ArcadeMode = .classic
  private var engine = SliceEngine(seed: 1, mode: .classic)

  // Ghost blade-wielding hero state (purely visual — never causes self-collision deaths).
  private var ghostPos = Vector2(x: 0.5, y: 0.72)
  private var ghostTarget = Vector2(x: 0.5, y: 0.72)
  private var ghostTilt = 0.0
  private var ectoplasmSlashAngle = -0.35
  private var ectoplasmSlashGlow = 0.0
  private var heroCheerRemaining = 0.0
  private var lastUnlockedStickers: [StickerItem] = []
  private var animationClock = 0.0

  private var pointerDown = false
  private var lastPointer: Vector2?
  private var mouseX: Int32 = 0
  private var mouseY: Int32 = 0
  private var trails: [TrailSegment] = []
  private var halves: [SplitHalf] = []
  private var splatters: [SplatterDecal] = []
  private var callouts: [FloatingCallout] = []
  private var ghostEchoes: [GhostEcho] = []
  private var cutFlashes: [CutFlash] = []
  private var ghostEchoCooldown = 0.0
  private var showedFirstBombTip = false
  private var hitStopRemaining = 0.0
  private var shakeRemaining = 0.0
  private var shakeIntensity = 0.0
  private var damageFlashRemaining = 0.0
  private var leaderboard = LeaderboardStore()
  private var lastRunIsNewBest = false

  private let resourcesPath: String

  init() {
    resourcesPath = Self.locateResourcesPath()
    leaderboard = Self.loadLeaderboard()
  }

  private static func scoresFileURL() -> URL {
    FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent(".local", isDirectory: true)
      .appendingPathComponent("share", isDirectory: true)
      .appendingPathComponent("pumkin-raid", isDirectory: true)
      .appendingPathComponent("scores.json")
  }

  private static func loadLeaderboard() -> LeaderboardStore {
    guard let data = try? Data(contentsOf: scoresFileURL()),
      let decoded = try? JSONDecoder().decode(LeaderboardStore.self, from: data)
    else {
      return LeaderboardStore()
    }
    return decoded
  }

  private func saveLeaderboard() {
    let url = Self.scoresFileURL()
    try? FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    if let encoded = try? JSONEncoder().encode(leaderboard) {
      try? encoded.write(to: url, options: .atomic)
    }
  }

  private func recordCurrentScore() -> Bool {
    let previousSlices = leaderboard.totalSliced
    let isNewBest = leaderboard.record(
      mode: engine.mode,
      world: leaderboard.selectedDojoIndex,
      score: engine.score,
      sliced: engine.slicedCount,
      combo: engine.bestCombo,
      parries: runParries,
      blitz: runBestBlitz,
      ghostSamples: currentGhostSamples
    )
    lastUnlockedStickers = StickerCatalog.newlyUnlocked(
      previousSlices: previousSlices,
      currentSlices: leaderboard.totalSliced
    )
    saveLeaderboard()
    return isNewBest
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
    guard
      SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_EVENTS | SDL_INIT_GAMECONTROLLER) == 0
    else {
      logError("SDL_Init failed: \(String(cString: SDL_GetError()))")
      return 1
    }
    defer { SDL_Quit() }

    _ = IMG_Init(Int32(IMG_INIT_PNG.rawValue | IMG_INIT_JPG.rawValue))
    defer { IMG_Quit() }

    _ = TTF_Init()
    defer { TTF_Quit() }

    if Mix_OpenAudio(44_100, UInt16(AUDIO_S16SYS), 2, 256) == 0 {
      audioReady = true
      Mix_AllocateChannels(24)
    }
    defer {
      if let gameController { SDL_GameControllerClose(gameController) }
      freeAudio()
      if audioReady { Mix_CloseAudio() }
    }
    for i in 0..<SDL_NumJoysticks() where SDL_IsGameController(i) == SDL_TRUE {
      gameController = SDL_GameControllerOpen(i)
      if gameController != nil { break }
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

    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "2")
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
      updateGamepadInput(dt: dt)
      updateBombFuseAndMusicVolume()

      if whooshCooldown > 0 {
        whooshCooldown = max(0, whooshCooldown - dt)
      }
      if ectoplasmSlashGlow > 0 {
        ectoplasmSlashGlow = max(0, ectoplasmSlashGlow - dt * 2.5)
      }
      if heroCheerRemaining > 0 {
        heroCheerRemaining = max(0, heroCheerRemaining - dt)
      }
      if screen == .playing {
        if !isPaused {
          if hitStopRemaining > 0 {
            hitStopRemaining = max(0, hitStopRemaining - dt)
          } else {
            let events = engine.step(deltaTime: dt, ghostPosition: ghostPos)
            handleEvents(events)
            if let rem = engine.remainingSeconds {
              let sec = Int(ceil(rem))
              if sec <= 10 && sec > 0 && sec != lastCountdownSecond {
                lastCountdownSecond = sec
                playSFX(dingSFX)
              }
            }
          }
          updateGhost(dt: dt)
          if shakeRemaining > 0 {
            shakeRemaining = max(0, shakeRemaining - dt)
          }
          if damageFlashRemaining > 0 {
            damageFlashRemaining = max(0, damageFlashRemaining - dt)
          }
          updateEffects(dt: dt)
        }
      } else {
        if screen == .gameOver {
          gameOverClock += dt
        }
        updateGhost(dt: dt)
        if shakeRemaining > 0 {
          shakeRemaining = max(0, shakeRemaining - dt)
        }
        if damageFlashRemaining > 0 {
          damageFlashRemaining = max(0, damageFlashRemaining - dt)
        }
        updateEffects(dt: dt)
      }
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
      loadTexture(hdDir + "/gameover-banner-hd.png", renderer: renderer)
      ?? loadTexture(imgDir + "/gameovertext1.png", renderer: renderer)
      ?? loadTexture(imgDir + "/gameover.png", renderer: renderer)
    sealBannerTex = loadTexture(hdDir + "/seal-banner-hd.png", renderer: renderer)
    themeMansionTex = loadTexture(hdDir + "/theme-haunted-mansion-hd.jpg", renderer: renderer)
    themeSnowmanTex = loadTexture(hdDir + "/theme-snowman-dodge-hd.jpg", renderer: renderer)
    themeDucklingTex = loadTexture(hdDir + "/theme-ugly-duckling-hd.jpg", renderer: renderer)
    winterHeroTex = loadTexture(hdDir + "/winter-hero-hd.png", renderer: renderer)
    winterTargetTex = loadTexture(hdDir + "/snowball-hd.png", renderer: renderer)
    winterHalfLeftTex = loadTexture(hdDir + "/snowball-half-left-hd.png", renderer: renderer)
    winterHalfRightTex = loadTexture(hdDir + "/snowball-half-right-hd.png", renderer: renderer)
    winterHazardTex = loadTexture(hdDir + "/winter-hazard-hd.png", renderer: renderer)
    winterPowerTex = loadTexture(hdDir + "/winter-power1-hd.png", renderer: renderer)
    duckHeroTex = loadTexture(hdDir + "/duck-hero-hd.png", renderer: renderer)
    duckTargetTex = loadTexture(hdDir + "/duck-target-hd.png", renderer: renderer)
    duckHalfLeftTex = loadTexture(hdDir + "/duck-half-left-hd.png", renderer: renderer)
    duckHalfRightTex = loadTexture(hdDir + "/duck-half-right-hd.png", renderer: renderer)
    duckHazardTex = loadTexture(hdDir + "/duck-hazard-hd.png", renderer: renderer)
    duckPower1Tex = loadTexture(hdDir + "/duck-power1-hd.png", renderer: renderer)
    duckPower2Tex = loadTexture(hdDir + "/duck-power2-hd.png", renderer: renderer)
    panelTex =
      loadTexture(hdDir + "/panel-hd.png", renderer: renderer)
      ?? loadTexture(imgDir + "/leaderboard-panel.png", renderer: renderer)
    primaryButtonTex =
      loadTexture(hdDir + "/button-primary-hd.png", renderer: renderer)
      ?? loadTexture(imgDir + "/raid-primary-button-v2.png", renderer: renderer)
    secondaryButtonTex =
      loadTexture(hdDir + "/button-secondary-hd.png", renderer: renderer)
      ?? loadTexture(imgDir + "/raid-secondary-button-v2.png", renderer: renderer)
    phantomTex =
      loadTexture(hdDir + "/phantom-hd.png", renderer: renderer)
      ?? loadTexture(imgDir + "/phantom.png", renderer: renderer)
    phantomWieldingTex = loadTexture(hdDir + "/phantom-wielding-hd.png", renderer: renderer)
    ghostHandTex = loadTexture(hdDir + "/ghost-hand-hd.png", renderer: renderer)
    ectoplasmBladeTex = loadTexture(hdDir + "/ectoplasm-blade-hd.png", renderer: renderer)
    bombTex = loadTexture(hdDir + "/bomb-hd.png", renderer: renderer)
    powerOrbTex = loadTexture(hdDir + "/power-orb-hd.png", renderer: renderer)
    modeRingTex = loadTexture(hdDir + "/mode-ring-hd.png", renderer: renderer)

    if let hdPumpkin = loadTexture(hdDir + "/pumpkin-hd.png", renderer: renderer) {
      pumpkinTextures.append(hdPumpkin)
    } else {
      for i in 1...3 {
        if let tex = loadTexture(imgDir + "/pumpkin\(i).png", renderer: renderer) {
          pumpkinTextures.append(tex)
        }
      }
    }
    for i in 1...3 {
      if let tex = loadTexture(hdDir + "/sweet\(i)-hd.png", renderer: renderer)
        ?? loadTexture(imgDir + "/sweet\(i).png", renderer: renderer)
      {
        sweetTextures.append(tex)
      }
    }
    if sweetTextures.isEmpty, let hdOrb = powerOrbTex {
      sweetTextures.append(hdOrb)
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
      TTF_OpenFont(fontDir + "/Creepsville.ttf", 96)
      ?? TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 88)
    fontScoreLarge = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 88)
    fontMedium = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 46)
    fontSmall = TTF_OpenFont(fontDir + "/GapstownAHBold.ttf", 32)

    if audioReady {
      fuseSFX = buildFuseSizzleChunk()
      loadThemeAudio()
    }
  }

  private func themeAudioGroup(for dojoIndex: Int) -> Int {
    switch dojoIndex {
    case 1: return 1
    case 2: return 2
    default: return 0
    }
  }

  private var loadedAudioThemeGroup: Int = -1

  private func freeThemeAudio() {
    guard audioReady else { return }
    Mix_HaltChannel(-1)
    Mix_HaltMusic()
    if let music {
      Mix_FreeMusic(music)
      self.music = nil
    }
    [sliceSFX, whooshSFX, explodeSFX, dingSFX, screamSFX].compactMap { $0 }.forEach {
      Mix_FreeChunk($0)
    }
    sliceSFX = nil
    whooshSFX = nil
    explodeSFX = nil
    dingSFX = nil
    screamSFX = nil
    for chunk in comboChimeChunks { Mix_FreeChunk(chunk) }
    for chunk in sliceChunks { Mix_FreeChunk(chunk) }
    for chunk in whooshChunks { Mix_FreeChunk(chunk) }
    for buf in comboPitchBuffers { buf.deallocate() }
    sliceChunks.removeAll()
    whooshChunks.removeAll()
    comboChimeChunks.removeAll()
    comboPitchBuffers.removeAll()
    loadedAudioThemeGroup = -1
  }

  private func loadThemeAudio(restartMusic: Bool = false) {
    guard audioReady else { return }
    let group = themeAudioGroup(for: leaderboard.selectedDojoIndex)
    if group == loadedAudioThemeGroup { return }
    freeThemeAudio()
    let audioDir = resourcesPath + "/Audio"
    let suffix: String
    let musicFile: String
    switch group {
    case 1:
      suffix = "-winter"
      musicFile = "music-winter.mp3"
    case 2:
      suffix = "-spring"
      musicFile = "music-spring.mp3"
    default:
      suffix = ""
      musicFile = "mysterious_house.mp3"
    }
    music = Mix_LoadMUS(audioDir + "/" + musicFile) ?? Mix_LoadMUS(audioDir + "/mysterious_house.mp3")
    sliceSFX = Mix_LoadWAV(audioDir + "/slice\(suffix).wav") ?? Mix_LoadWAV(audioDir + "/slice.wav")
    whooshSFX = Mix_LoadWAV(audioDir + "/whoosh\(suffix).wav") ?? Mix_LoadWAV(audioDir + "/whoosh.wav")
    explodeSFX = Mix_LoadWAV(audioDir + "/explode\(suffix).wav") ?? Mix_LoadWAV(audioDir + "/explode.wav")
    dingSFX = Mix_LoadWAV(audioDir + "/ding\(suffix).wav") ?? Mix_LoadWAV(audioDir + "/ding.wav")
    let screamFile = suffix.isEmpty ? "female_scream.wav" : "scream\(suffix).wav"
    screamSFX = Mix_LoadWAV(audioDir + "/" + screamFile) ?? Mix_LoadWAV(audioDir + "/female_scream.wav")
    comboChimeChunks = buildPitchChunks(from: dingSFX, semitones: [0, 2, 4, 7, 12])
    sliceChunks = buildPitchChunks(from: sliceSFX, semitones: [-1.1, 0, 1.1])
    whooshChunks = buildPitchChunks(from: whooshSFX, semitones: [-2.0, 0, 2.5])
    loadedAudioThemeGroup = group
    if restartMusic, let music {
      Mix_VolumeMusic(isMuted ? 0 : 72)
      Mix_PlayMusic(music, -1)
    }
  }

  private func buildFuseSizzleChunk() -> UnsafeMutablePointer<Mix_Chunk>? {
    let frames = 20_000
    let bytes = frames * 4
    let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: bytes)
    let dst = UnsafeMutableRawPointer(buf).bindMemory(to: Int16.self, capacity: frames * 2)
    var rng = SwiftCore.SeededRandomNumberGenerator(seed: 0xF05E)
    var prev = 0.0
    for i in 0..<frames {
      let white = (rng.nextDouble() * 2.0 - 1.0)
      let hp = white - prev * 0.82
      prev = white
      let sample = Int16(max(-32_767, min(32_767, Int(hp * 1_650.0))))
      dst[i * 2] = sample
      dst[i * 2 + 1] = sample
    }
    guard let chunk = Mix_QuickLoad_RAW(buf, UInt32(bytes)) else {
      buf.deallocate()
      return nil
    }
    comboPitchBuffers.append(buf)
    Mix_VolumeChunk(chunk, 42)
    return chunk
  }

  private func buildPitchChunks(
    from base: UnsafeMutablePointer<Mix_Chunk>?,
    semitones: [Double]
  ) -> [UnsafeMutablePointer<Mix_Chunk>] {
    guard let base, let srcRaw = base.pointee.abuf else { return [] }
    let byteCount = Int(base.pointee.alen)
    let sampleFrames = byteCount / 4  // Stereo 16-bit (2ch * 2bytes)
    guard sampleFrames > 16 else { return [] }
    let src = UnsafeRawPointer(srcRaw).bindMemory(to: Int16.self, capacity: sampleFrames * 2)
    var out: [UnsafeMutablePointer<Mix_Chunk>] = []
    for st in semitones {
      let ratio = pow(2.0, st / 12.0)
      let outFrames = max(16, Int(Double(sampleFrames) / ratio))
      let outBytes = outFrames * 4
      let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: outBytes)
      let dst = UnsafeMutableRawPointer(buf).bindMemory(to: Int16.self, capacity: outFrames * 2)
      for i in 0..<outFrames {
        let pos = Double(i) * ratio
        let i0 = min(sampleFrames - 1, Int(pos))
        let i1 = min(sampleFrames - 1, i0 + 1)
        let frac = pos - Double(i0)
        for ch in 0..<2 {
          let s0 = Double(src[i0 * 2 + ch])
          let s1 = Double(src[i1 * 2 + ch])
          let sample = s0 + (s1 - s0) * frac
          dst[i * 2 + ch] = Int16(max(-32_767, min(32_767, Int(sample))))
        }
      }
      if let chunk = Mix_QuickLoad_RAW(buf, UInt32(outBytes)) {
        comboPitchBuffers.append(buf)
        out.append(chunk)
      } else {
        buf.deallocate()
      }
    }
    return out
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
      backgroundTex, splashTex, gameOverBackdropTex, gameOverBannerTex, sealBannerTex,
      themeMansionTex, themeSnowmanTex, themeDucklingTex,
      winterHeroTex, winterTargetTex, winterHalfLeftTex, winterHalfRightTex,
      winterHazardTex, winterPowerTex,
      duckHeroTex, duckTargetTex, duckHalfLeftTex, duckHalfRightTex,
      duckHazardTex, duckPower1Tex, duckPower2Tex,
      panelTex, primaryButtonTex, secondaryButtonTex, phantomTex, phantomWieldingTex, ghostHandTex, ectoplasmBladeTex,
      bombTex, powerOrbTex, modeRingTex,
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
    [fontLarge, fontScoreLarge, fontMedium, fontSmall].compactMap { $0 }.forEach { TTF_CloseFont($0) }
  }

  private func freeAudio() {
    freeThemeAudio()
    if let fuseSFX {
      Mix_FreeChunk(fuseSFX)
      self.fuseSFX = nil
    }
  }

  private func toggleMute() {
    isMuted.toggle()
    if audioReady {
      Mix_VolumeMusic(isMuted ? 0 : (isPaused ? 24 : 72))
      Mix_Volume(-1, isMuted ? 0 : MIX_MAX_VOLUME)
    }
  }

  private func setPaused(_ paused: Bool) {
    isPaused = paused
    pointerDown = false
    lastPointer = nil
    if audioReady && !isMuted {
      Mix_VolumeMusic(paused ? 24 : 72)
    }
  }

  private func startRun(mode: ArcadeMode) {
    selectedMode = mode
    isPaused = false
    pointerDown = false
    lastPointer = nil
    gameOverClock = 0
    if audioReady && !isMuted {
      Mix_VolumeMusic(72)
    }
    runParries = 0
    runBestBlitz = 0
    lastCountdownSecond = -1
    let seed = UInt64(Date().timeIntervalSince1970 * 1_000_000)
    heroCheerRemaining = 0
    lastUnlockedStickers = []
    engine = SliceEngine(
      seed: seed,
      mode: mode,
      blade: leaderboard.currentBlade,
      dojo: leaderboard.currentDojo,
      world: GameWorldTheme.clamped(leaderboard.selectedDojoIndex),
      kidMode: leaderboard.kidModeEnabled
    )
    trails.removeAll(keepingCapacity: true)
    halves.removeAll(keepingCapacity: true)
    splatters.removeAll(keepingCapacity: true)
    callouts.removeAll(keepingCapacity: true)
    ghostEchoes.removeAll(keepingCapacity: true)
    cutFlashes.removeAll(keepingCapacity: true)
    ghostEchoCooldown = 0
    showedFirstBombTip = false
    didTelegraphSoulCharge = false
    droplets.removeAll(keepingCapacity: true)
    currentGhostSamples.removeAll(keepingCapacity: true)
    activeGhostSamples = leaderboard.ghostPath(for: mode, world: leaderboard.selectedDojoIndex)
    ghostSampleTimer = 0.0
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
    let reachOffset = ectoplasmSlashGlow > 0.20 ? 0.065 * ectoplasmSlashGlow : 0.0
    let aimedX = min(0.96, max(0.04, ghostTarget.x - cos(ectoplasmSlashAngle) * reachOffset))
    let aimedY = min(0.94, max(0.06, ghostTarget.y - sin(ectoplasmSlashAngle) * reachOffset))
    let dx = aimedX - ghostPos.x
    let dy = aimedY - ghostPos.y
    ghostPos = Vector2(x: ghostPos.x + dx * ease, y: ghostPos.y + dy * ease)
    let desiredTilt = min(22.0, max(-22.0, dx * 260.0))
    ghostTilt += (desiredTilt - ghostTilt) * min(1.0, dt * 12.0)
  }

  private func updateGamepadInput(dt: Double) {
    let mag = hypot(padAxisX, padAxisY)
    guard mag > 0.16 else { return }
    lastInputDevice = .gamepad
    let speed = 1.35
    let next = Vector2(
      x: min(0.98, max(0.02, padCursor.x + padAxisX * speed * dt)),
      y: min(0.96, max(0.04, padCursor.y + padAxisY * speed * dt))
    )
    let prev = padCursor
    padCursor = next
    mouseX = Int32(next.x * Double(windowWidth))
    mouseY = Int32(next.y * Double(windowHeight))
    if !isPaused { ghostTarget = next }
    guard padSlashing else { return }
    let dx = next.x - prev.x
    let dy = next.y - prev.y
    let dist = hypot(dx, dy)
    if dist >= 0.0065 {
      let freshFlick = ectoplasmSlashGlow < 0.35 || dist >= 0.032
      ectoplasmSlashAngle = atan2(dy, dx)
      ectoplasmSlashGlow = 1.0
      trails.append(
        TrailSegment(from: prev, to: next, life: 0.20, width: min(3.2, max(1.0, dist * 46.0)))
      )
      if screen == .menu, !showHowToPlay, !showDojoModal, !showStickerBook {
        checkMenuSlice(from: prev, to: next)
      } else if screen == .playing, !isPaused {
        handleEvents(engine.slice(from: prev, to: next, isFreshFlick: freshFlick))
      }
    }
  }

  private func updateBombFuseAndMusicVolume() {
    guard audioReady else { return }
    let hasBomb =
      screen == .playing && !isPaused && !isMuted
      && engine.items.contains(where: { $0.kind == .bomb })
    if hasBomb {
      if fuseChannel < 0, let fuseSFX {
        fuseChannel = Mix_PlayChannel(-1, fuseSFX, -1)
      }
    } else if fuseChannel >= 0 {
      Mix_HaltChannel(fuseChannel)
      fuseChannel = -1
    }
    if !isMuted {
      let highEnergy =
        screen == .playing && !isPaused
        && (engine.powerState.isFrenzy || engine.soulFeverRemaining > 0)
      Mix_VolumeMusic(isPaused ? 24 : (highEnergy ? 98 : 72))
    }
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
        } else if event.window.event == UInt8(SDL_WINDOWEVENT_FOCUS_LOST.rawValue)
          || event.window.event == UInt8(SDL_WINDOWEVENT_MINIMIZED.rawValue),
          screen == .playing, !isPaused
        {
          setPaused(true)
        }
      case SDL_KEYDOWN:
        lastInputDevice = .keyboard
        handleKey(event.key.keysym.sym)
      case SDL_CONTROLLERDEVICEADDED:
        if gameController == nil {
          gameController = SDL_GameControllerOpen(event.cdevice.which)
        }
      case SDL_CONTROLLERAXISMOTION:
        let axis = SDL_GameControllerAxis(Int32(event.caxis.axis))
        let val = Double(event.caxis.value) / 32_767.0
        if axis == SDL_CONTROLLER_AXIS_LEFTX {
          padAxisX = abs(val) > 0.15 ? val : 0.0
        } else if axis == SDL_CONTROLLER_AXIS_LEFTY {
          padAxisY = abs(val) > 0.15 ? val : 0.0
        } else if axis == SDL_CONTROLLER_AXIS_TRIGGERRIGHT {
          padSlashing = val > 0.25
        }
      case SDL_CONTROLLERBUTTONDOWN:
        let btn = SDL_GameControllerButton(Int32(event.cbutton.button))
        if btn == SDL_CONTROLLER_BUTTON_A || btn == SDL_CONTROLLER_BUTTON_RIGHTSHOULDER {
          padSlashing = true
        } else if btn == SDL_CONTROLLER_BUTTON_START && screen == .playing {
          setPaused(!isPaused)
        }
      case SDL_CONTROLLERBUTTONUP:
        let btn = SDL_GameControllerButton(Int32(event.cbutton.button))
        if btn == SDL_CONTROLLER_BUTTON_A || btn == SDL_CONTROLLER_BUTTON_RIGHTSHOULDER {
          padSlashing = false
        }
      case SDL_MOUSEBUTTONDOWN:
        lastInputDevice = .pointer
        if event.button.button == UInt8(SDL_BUTTON_LEFT) {
          let x = event.button.x
          let y = event.button.y
          if screen == .menu {
            let point = normalized(x: x, y: y)
            pointerDown = true
            lastPointer = point
            ghostTarget = point
            handleMenuClick(x: x, y: y)
          } else if screen == .gameOver {
            handleGameOverClick(x: x, y: y)
          } else if isPaused {
            handlePauseClick(x: x, y: y)
          } else {
            let point = normalized(x: x, y: y)
            pointerDown = true
            lastPointer = point
            ghostTarget = point
          }
        }
      case SDL_MOUSEMOTION:
        mouseX = event.motion.x
        mouseY = event.motion.y
        let point = normalized(x: event.motion.x, y: event.motion.y)
        if !isPaused {
          ghostTarget = point
        }
        if screen == .menu, !showHowToPlay, !showDojoModal, !showStickerBook, pointerDown {
          if let previous = lastPointer {
            let dx = point.x - previous.x
            let dy = point.y - previous.y
            let dist = hypot(dx, dy)
            if dist >= 0.0065 {
              ectoplasmSlashAngle = atan2(dy, dx)
              ectoplasmSlashGlow = 1.0
              trails.append(TrailSegment(from: previous, to: point, life: 0.20))
              checkMenuSlice(from: previous, to: point)
              if dist > 0.048 && whooshCooldown <= 0 {
                playSFX(whooshChunk(forSpeed: dist), at: point)
                whooshCooldown = 0.16
              }
              lastPointer = point
            }
          } else {
            lastPointer = point
          }
        } else if screen == .playing, !isPaused, (pointerDown || leaderboard.hoverSliceEnabled) {
          if let previous = lastPointer {
            let dx = point.x - previous.x
            let dy = point.y - previous.y
            let dist = hypot(dx, dy)
            let minDist = pointerDown ? 0.0065 : 0.014
            if dist >= minDist {
              let freshFlick = ectoplasmSlashGlow < 0.35 || dist >= 0.032
              ectoplasmSlashAngle = atan2(dy, dx)
              ectoplasmSlashGlow = 1.0
              if dist > 0.048 && whooshCooldown <= 0 {
                playSFX(whooshChunk(forSpeed: dist), at: point)
                whooshCooldown = 0.16
              }
              let speedWidth = min(3.2, max(1.0, dist * 46.0))
              trails.append(TrailSegment(from: previous, to: point, life: 0.20, width: speedWidth))
              let aspect = Double(windowWidth) / max(1.0, Double(windowHeight))
              let events = engine.slice(
                from: previous,
                to: point,
                isFreshFlick: freshFlick,
                aspectRatio: aspect
              )
              handleEvents(events)
              lastPointer = point
            }
          } else {
            lastPointer = point
          }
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

  private func pauseButtonRects() -> (resume: SDL_Rect, restart: SDL_Rect, menu: SDL_Rect) {
    let cardW = min(sc(420), windowWidth - sc(48))
    let cardH = sc(290)
    let cardX = (windowWidth - cardW) / 2
    let cardY = (windowHeight - cardH) / 2
    let btnW = cardW - sc(56)
    let btnH = sc(52)
    let x = cardX + sc(28)
    let resume = SDL_Rect(x: x, y: cardY + sc(78), w: btnW, h: btnH)
    let restart = SDL_Rect(x: x, y: cardY + sc(144), w: btnW, h: btnH)
    let menu = SDL_Rect(x: x, y: cardY + sc(210), w: btnW, h: btnH)
    return (resume, restart, menu)
  }

  private func handlePauseClick(x: Int32, y: Int32) {
    let rects = pauseButtonRects()
    if contains(rects.resume, x: x, y: y) {
      setPaused(false)
    } else if contains(rects.restart, x: x, y: y) {
      startRun(mode: selectedMode)
    } else if contains(rects.menu, x: x, y: y) {
      setPaused(false)
      screen = .menu
    }
  }

  private func handleKey(_ key: SDL_Keycode) {
    switch key {
    case SDL_Keycode(SDLK_ESCAPE.rawValue), SDL_Keycode(SDLK_p.rawValue):
      if screen == .playing {
        setPaused(!isPaused)
      } else if screen == .menu && (showHowToPlay || showDojoModal || showStickerBook) {
        showHowToPlay = false
        showDojoModal = false
        showStickerBook = false
      } else if screen == .gameOver, key == SDL_Keycode(SDLK_ESCAPE.rawValue) {
        screen = .menu
      } else if screen == .menu, key == SDL_Keycode(SDLK_ESCAPE.rawValue) {
        running = false
      }
    case SDL_Keycode(SDLK_h.rawValue):
      if screen == .menu {
        showDojoModal = false
        showHowToPlay.toggle()
      }
    case SDL_Keycode(SDLK_o.rawValue):
      if screen == .menu {
        showHowToPlay = false
        showStickerBook = false
        showDojoModal.toggle()
      }
    case SDL_Keycode(SDLK_s.rawValue):
      if screen == .menu {
        showHowToPlay = false
        showDojoModal = false
        showStickerBook.toggle()
      }
    case SDL_Keycode(SDLK_q.rawValue):
      if screen == .playing && isPaused {
        setPaused(false)
        screen = .menu
      }
    case SDL_Keycode(SDLK_m.rawValue):
      toggleMute()
    case SDL_Keycode(SDLK_b.rawValue):
      if screen == .menu {
        leaderboard.cycleBlade()
        saveLeaderboard()
      }
    case SDL_Keycode(SDLK_d.rawValue):
      if screen == .menu {
        leaderboard.cycleDojo()
        loadThemeAudio(restartMusic: true)
        saveLeaderboard()
      }
    case SDL_Keycode(SDLK_c.rawValue):
      leaderboard.hoverSliceEnabled.toggle()
      saveLeaderboard()
    case SDL_Keycode(SDLK_v.rawValue):
      leaderboard.reducedShake.toggle()
      saveLeaderboard()
    case SDL_Keycode(SDLK_x.rawValue):
      leaderboard.highContrastMode.toggle()
      saveLeaderboard()
    case SDL_Keycode(SDLK_k.rawValue):
      leaderboard.cycleColorAssist()
      saveLeaderboard()
    case SDL_Keycode(SDLK_r.rawValue), SDL_Keycode(SDLK_RETURN.rawValue):
      if screen != .playing || isPaused {
        startRun(mode: selectedMode)
      }
    case SDL_Keycode(SDLK_1.rawValue):
      if screen != .playing || isPaused { startRun(mode: .classic) }
    case SDL_Keycode(SDLK_2.rawValue):
      if screen != .playing || isPaused { startRun(mode: .zen) }
    case SDL_Keycode(SDLK_3.rawValue):
      if screen != .playing || isPaused { startRun(mode: .arcade) }
    default:
      break
    }
  }

  private func uiScale() -> Double {
    min(2.2, max(0.85, min(Double(windowWidth) / 1120.0, Double(windowHeight) / 760.0)))
  }

  private func sc(_ value: Int32) -> Int32 {
    Int32((Double(value) * uiScale()).rounded())
  }

  private func menuUtilityRects() -> (dojo: SDL_Rect, help: SDL_Rect) {
    let pillW = sc(168)
    let pillH = sc(46)
    let y = sc(20)
    let help = SDL_Rect(x: windowWidth - sc(24) - pillW, y: y, w: pillW, h: pillH)
    let dojo = SDL_Rect(x: help.x - sc(12) - pillW, y: y, w: pillW, h: pillH)
    return (dojo, help)
  }

  private func menuButtons() -> [ButtonRect] {
    let ringDiameter = min(sc(228), max(sc(158), (windowWidth - sc(144)) / 3))
    let gap = sc(38)
    let totalW = ringDiameter * 3 + gap * 2
    let startX = (windowWidth - totalW) / 2
    let y = min(windowHeight - ringDiameter - sc(100), windowHeight / 2 + sc(38))
    let classicSub: String
    let arcadeSub: String
    switch leaderboard.selectedDojoIndex {
    case 1:
      classicSub = "3 LIVES • DODGE GIANT BALLS"
      arcadeSub = "60 SEC • BOOSTS & -10 BALLS"
    case 2:
      classicSub = "3 LIVES • AVOID DUCKS"
      arcadeSub = "60 SEC • BONUSES & -10 DUCKS"
    default:
      classicSub = "3 LIVES • AVOID BOMBS"
      arcadeSub = "60 SEC • SWEETS & -10 BOMBS"
    }
    return [
      ButtonRect(
        mode: .classic,
        rect: SDL_Rect(x: startX, y: y, w: ringDiameter, h: ringDiameter),
        title: "CLASSIC",
        subtitle: classicSub
      ),
      ButtonRect(
        mode: .zen,
        rect: SDL_Rect(x: startX + ringDiameter + gap, y: y, w: ringDiameter, h: ringDiameter),
        title: "ZEN",
        subtitle: "90 SEC • PURE SLICING"
      ),
      ButtonRect(
        mode: .arcade,
        rect: SDL_Rect(x: startX + (ringDiameter + gap) * 2, y: y, w: ringDiameter, h: ringDiameter),
        title: "ARCADE",
        subtitle: arcadeSub
      ),
    ]
  }

  private func checkMenuSlice(from: Vector2, to: Vector2) {
    let w = Double(windowWidth)
    let h = Double(windowHeight)
    let p1 = (x: from.x * w, y: from.y * h)
    let p2 = (x: to.x * w, y: to.y * h)
    for button in menuButtons() {
      let cx = Double(button.rect.x + button.rect.w / 2)
      let cy = Double(button.rect.y + button.rect.h / 2)
      let r = Double(button.rect.w) * 0.44
      let vx = p2.x - p1.x
      let vy = p2.y - p1.y
      let lenSq = vx * vx + vy * vy
      guard lenSq > 1 else { continue }
      let t = min(1, max(0, ((cx - p1.x) * vx + (cy - p1.y) * vy) / lenSq))
      let dx = cx - (p1.x + vx * t)
      let dy = cy - (p1.y + vy * t)
      if dx * dx + dy * dy <= r * r {
        playSFX(sliceSFX, at: Vector2(x: cx / w, y: cy / h))
        startRun(mode: button.mode)
        return
      }
    }
  }

  private func gameOverLayout() -> (
    bannerY: Int32,
    leftRect: SDL_Rect,
    rightRect: SDL_Rect,
    play: SDL_Rect,
    modes: SDL_Rect
  ) {
    let totalPanelW = min(sc(960), windowWidth - sc(48))
    let panelGap = sc(24)
    let leftW = (totalPanelW - panelGap) * 44 / 100
    let rightW = totalPanelW - panelGap - leftW
    let colH = sc(312)
    let blockH = sc(96) + colH + sc(26) + sc(68)
    let bannerY = max(sc(64), (windowHeight - blockH) / 2 + sc(44))
    let panelTop = bannerY + sc(86)
    let leftX = (windowWidth - totalPanelW) / 2
    let rightX = leftX + leftW + panelGap
    let leftRect = SDL_Rect(x: leftX, y: panelTop, w: leftW, h: colH)
    let rightRect = SDL_Rect(x: rightX, y: panelTop, w: rightW, h: colH)
    let btnW = sc(240)
    let btnH = sc(68)
    let btnGap = sc(28)
    let btnY = panelTop + colH + sc(26)
    let play = SDL_Rect(x: windowWidth / 2 - btnW - btnGap / 2, y: btnY, w: btnW, h: btnH)
    let modes = SDL_Rect(x: windowWidth / 2 + btnGap / 2, y: btnY, w: btnW, h: btnH)
    return (bannerY, leftRect, rightRect, play, modes)
  }

  private func gameOverButtonRects() -> (play: SDL_Rect, modes: SDL_Rect) {
    let layout = gameOverLayout()
    return (layout.play, layout.modes)
  }

  private func dojoModalLayout() -> (card: SDL_Rect, themes: [SDL_Rect], rows: [SDL_Rect], closeBtn: SDL_Rect) {
    let cardW = min(sc(780), windowWidth - sc(48))
    let cardH = min(sc(710), windowHeight - sc(24))
    let card = SDL_Rect(x: (windowWidth - cardW) / 2, y: (windowHeight - cardH) / 2, w: cardW, h: cardH)
    let pad = sc(44)
    let btnW = sc(216)
    let btnH = sc(44)
    let bottomSafeY = card.y + cardH - sc(42)
    let closeBtn = SDL_Rect(x: card.x + (cardW - btnW) / 2, y: bottomSafeY - btnH, w: btnW, h: btnH)
    let rowsEndLimit = closeBtn.y - sc(36)
    let themeY = card.y + sc(84)
    let availH = max(sc(320), rowsEndLimit - themeY)
    let themeH = min(sc(118), max(sc(86), availH * 26 / 100))
    let themeGap = sc(16)
    let themeW = (cardW - pad * 2 - themeGap * 2) / 3
    var themes: [SDL_Rect] = []
    for t in 0..<3 {
      themes.append(SDL_Rect(x: card.x + pad + Int32(t) * (themeW + themeGap), y: themeY, w: themeW, h: themeH))
    }
    var rows: [SDL_Rect] = []
    let rowStartY = themeY + themeH + sc(16)
    let rowStep = max(sc(34), (rowsEndLimit - rowStartY) / 7)
    let rowH = max(sc(28), rowStep - sc(6))
    for i in 0..<7 {
      rows.append(
        SDL_Rect(x: card.x + pad, y: rowStartY + Int32(i) * rowStep, w: cardW - pad * 2, h: rowH)
      )
    }
    return (card, themes, rows, closeBtn)
  }

  private func handleMenuClick(x: Int32, y: Int32) {
    if showStickerBook {
      showStickerBook = false
      return
    }
    if showHowToPlay {
      showHowToPlay = false
      return
    }
    if showDojoModal {
      let modal = dojoModalLayout()
      if !contains(modal.card, x: x, y: y) || contains(modal.closeBtn, x: x, y: y) {
        showDojoModal = false
        return
      }
      for (tIdx, tRect) in modal.themes.enumerated() where contains(tRect, x: x, y: y) {
        leaderboard.selectedDojoIndex = tIdx
        loadThemeAudio(restartMusic: true)
        saveLeaderboard()
        return
      }
      for (idx, rowRect) in modal.rows.enumerated() where contains(rowRect, x: x, y: y) {
        switch idx {
        case 0: leaderboard.cycleBlade()
        case 1: toggleMute()
        case 2: leaderboard.hoverSliceEnabled.toggle()
        case 3: leaderboard.highContrastMode.toggle()
        case 4: leaderboard.reducedShake.toggle()
        case 5: leaderboard.cycleColorAssist()
        case 6: leaderboard.kidModeEnabled.toggle()
        default: break
        }
        saveLeaderboard()
        return
      }
      return
    }
    let utils = menuUtilityRects()
    if contains(utils.dojo, x: x, y: y) {
      showDojoModal = true
      return
    }
    if contains(utils.help, x: x, y: y) {
      showHowToPlay = true
      return
    }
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

  private func handleEvents(_ events: [SliceEvent]) {
    for event in events {
      switch event {
      case .sliced(let id, let kind, let pos, let angle, _):
        if kind == .target {
          playSFX(sliceChunks.randomElement() ?? sliceSFX, at: pos)
          spawnSplitHalves(at: pos, cutAngle: angle)
          cutFlashes.append(CutFlash(x: pos.x, y: pos.y, angle: angle, life: 0.16))
          let splatCol: (UInt8, UInt8, UInt8)
          switch leaderboard.selectedDojoIndex {
          case 1: splatCol = (135, 225, 255)
          case 2: splatCol = (110, 225, 95)
          default: splatCol = (255, 132, 28)
          }
          spawnDroplets(at: pos, cutAngle: angle, color: splatCol)
          splatters.append(makeSplatter(at: pos, seed: id, r: splatCol.0, g: splatCol.1, b: splatCol.2))
        }
      case .bossHit(_, let remainingHP, let pos):
        playSFX(sliceSFX, at: pos)
        hitStopRemaining = 0.025
        triggerShake(intensity: 6.0, duration: 0.14)
        callouts.append(
          FloatingCallout(
            text: "BOSS HIT! \(remainingHP) LEFT",
            x: pos.x,
            y: max(0.16, pos.y - 0.06),
            r: 255,
            g: 215,
            b: 65,
            life: 0.75,
            large: true
          )
        )
      case .combo(let count, let bonus, let pos):
        heroCheerRemaining = 0.55
        if !comboChimeChunks.isEmpty {
          let pitchIdx = min(comboChimeChunks.count - 1, max(0, count - 3))
          playSFX(comboChimeChunks[pitchIdx], at: pos)
        } else {
          playSFX(dingSFX, at: pos)
        }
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
        playSFX(dingSFX, at: pos)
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
        playSFX(dingSFX, at: pos)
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
        playSFX(explodeSFX, at: pos)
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
      case .ghostHit(let id, let kind, let remainingLives, let pos):
        damageFlashRemaining = 0.35
        if kind == .bomb {
          playSFX(explodeSFX, at: pos)
          triggerShake(intensity: 12, duration: 0.32)
          splatters.append(makeSplatter(at: pos, seed: id, r: 220, g: 55, b: 95))
        } else {
          playSFX(screamSFX, at: pos)
          triggerShake(intensity: 8, duration: 0.25)
          splatters.append(makeSplatter(at: pos, seed: id, r: 255, g: 125, b: 35))
        }
        let msg = engine.mode == .classic ? "OUCH! \(remainingLives) LEFT" : "HIT! -10"
        callouts.append(
          FloatingCallout(
            text: msg,
            x: pos.x,
            y: max(0.18, pos.y - 0.05),
            r: 255,
            g: 75,
            b: 75,
            life: 0.95,
            large: true
          )
        )
      case .gameOver:
        lastRunIsNewBest = recordCurrentScore()
        gameOverClock = 0
        playSFX(screamSFX)
        screen = .gameOver
      case .bombParried(let id, let bonus, let pos):
        runParries += 1
        playSFX(comboChimeChunks.last ?? dingSFX, at: pos)
        hitStopRemaining = 0.04
        triggerShake(intensity: 7.0, duration: 0.16)
        halves.append(
          SplitHalf(
            variant: -1,
            x: pos.x,
            y: pos.y,
            vx: (pos.x < 0.5 ? -0.55 : 0.55),
            vy: -0.95,
            rotation: 0,
            spin: 12.0,
            life: 0.75
          )
        )
        splatters.append(makeSplatter(at: pos, seed: id, r: 90, g: 245, b: 255))
        callouts.append(
          FloatingCallout(
            text: "PARRY! +\(bonus)",
            x: pos.x,
            y: max(0.18, pos.y - 0.04),
            r: 105,
            g: 250,
            b: 255,
            life: 1.05,
            large: true
          )
        )
      case .blitz(let level, let bonus, let pos):
        heroCheerRemaining = 0.55
        runBestBlitz = max(runBestBlitz, level)
        playSFX(comboChimeChunks.last ?? dingSFX, at: pos)
        triggerShake(intensity: min(12, Double(level) * 2.5), duration: 0.24)
        callouts.append(
          FloatingCallout(
            text: "BLITZ x\(level)! +\(bonus)",
            x: pos.x,
            y: max(0.16, pos.y - 0.12),
            r: 255,
            g: 238,
            b: 95,
            life: 1.15,
            large: true
          )
        )
      case .soulHarvestActivated(let pos):
        playSFX(comboChimeChunks.last ?? dingSFX, at: pos)
        hitStopRemaining = 0.045
        triggerShake(intensity: 9.0, duration: 0.28)
        callouts.append(
          FloatingCallout(
            text: "SOUL HARVEST 2X!",
            x: 0.5,
            y: 0.28,
            r: 85,
            g: 255,
            b: 165,
            life: 1.35,
            large: true
          )
        )
      case .bossFinisherReady(_, let pos):
        hitStopRemaining = 0.04
        callouts.append(
          FloatingCallout(
            text: "CLEAVE NOW!",
            x: pos.x,
            y: max(0.16, pos.y - 0.08),
            r: 255,
            g: 195,
            b: 75,
            life: 0.75,
            large: true
          )
        )
      case .closeCall(_, let bonus, let pos):
        playSFX(dingSFX, at: pos)
        callouts.append(
          FloatingCallout(
            text: "CLOSE CALL! +\(bonus)",
            x: pos.x,
            y: max(0.16, pos.y - 0.08),
            r: 105,
            g: 245,
            b: 255,
            life: 0.95,
            large: false
          )
        )
      case .pondBounce(let id, let pos):
        splatters.append(makeSplatter(at: pos, seed: id, r: 95, g: 215, b: 255))
        callouts.append(
          FloatingCallout(
            text: "BOUNCE!",
            x: pos.x,
            y: 0.86,
            r: 145,
            g: 240,
            b: 255,
            life: 0.65,
            large: false
          )
        )
      case .bossSplit(_, let pos):
        heroCheerRemaining = 0.55
        playSFX(comboChimeChunks.last ?? dingSFX, at: pos)
        triggerShake(intensity: 8.5, duration: 0.25)
        callouts.append(
          FloatingCallout(
            text: "TRIPLE SPLIT!",
            x: pos.x,
            y: max(0.16, pos.y - 0.10),
            r: 255,
            g: 175,
            b: 55,
            life: 1.0,
            large: true
          )
        )
      case .waveLaunched:
        break
      }
    }
  }

  private func spawnDroplets(at pos: Vector2, cutAngle: Double, color: (UInt8, UInt8, UInt8)) {
    for i in 0..<5 {
      let spread = (Double(i) - 2.0) * 0.22
      let a = cutAngle + spread
      let speed = 0.28 + Double(i % 3) * 0.14
      droplets.append(
        SliceDroplet(
          x: pos.x,
          y: pos.y,
          vx: cos(a) * speed,
          vy: sin(a) * speed - 0.12,
          radius: Double(3 + (i % 3)),
          r: color.0,
          g: color.1,
          b: color.2,
          life: 0.45
        )
      )
    }
  }

  private func hintLabel(_ base: String, key: String) -> String {
    lastInputDevice == .keyboard ? "\(base) (\(key))" : base
  }

  private func whooshChunk(forSpeed dist: Double) -> UnsafeMutablePointer<Mix_Chunk>? {
    guard whooshChunks.count == 3 else { return whooshSFX }
    if dist >= 0.11 { return whooshChunks[2] }
    if dist >= 0.07 { return whooshChunks[1] }
    return whooshChunks[0]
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
    guard !leaderboard.reducedShake else { return }
    shakeIntensity = max(shakeIntensity, intensity)
    shakeRemaining = max(shakeRemaining, duration)
  }

  private func updateEffects(dt: Double) {
    if screen == .playing, !isPaused {
      ghostSampleTimer += dt
      if ghostSampleTimer >= 0.05, currentGhostSamples.count < 1_800 {
        ghostSampleTimer = 0
        currentGhostSamples.append(GhostSample(x: ghostPos.x, y: ghostPos.y))
      }
    }
    if screen == .playing, engine.soulCharge >= 0.80, engine.soulFeverRemaining <= 0, !didTelegraphSoulCharge {
      didTelegraphSoulCharge = true
      playSFX(comboChimeChunks.first ?? dingSFX)
    } else if engine.soulCharge < 0.2 {
      didTelegraphSoulCharge = false
    }
    if screen == .playing, engine.soulFeverRemaining > 0 {
      ghostEchoCooldown -= dt
      if ghostEchoCooldown <= 0 {
        ghostEchoCooldown = 0.055
        ghostEchoes.append(GhostEcho(x: ghostPos.x, y: ghostPos.y, tilt: ghostTilt, life: 0.24))
      }
    }
    if screen == .playing, !showedFirstBombTip, leaderboard.totalSliced < 15,
      let bomb = engine.items.first(where: { $0.kind == .bomb })
    {
      showedFirstBombTip = true
      callouts.append(
        FloatingCallout(
          text: "FLICK FAST AT BOMBS TO PARRY!",
          x: min(0.75, max(0.25, bomb.position.x)),
          y: max(0.22, bomb.position.y - 0.10),
          r: 105,
          g: 250,
          b: 255,
          life: 2.0,
          large: false
        )
      )
    }

    for i in stride(from: trails.count - 1, through: 0, by: -1) {
      trails[i].life -= dt
      if trails[i].life <= 0 {
        trails[i] = trails[trails.count - 1]
        trails.removeLast()
      }
    }
    for i in stride(from: halves.count - 1, through: 0, by: -1) {
      halves[i].life -= dt
      if halves[i].life <= 0 {
        halves[i] = halves[halves.count - 1]
        halves.removeLast()
        continue
      }
      halves[i].x += halves[i].vx * dt
      halves[i].y += halves[i].vy * dt
      halves[i].vy += 1.45 * dt
      halves[i].rotation += halves[i].spin * dt
    }
    for i in stride(from: splatters.count - 1, through: 0, by: -1) {
      splatters[i].life -= dt
      if splatters[i].life <= 0 {
        splatters[i] = splatters[splatters.count - 1]
        splatters.removeLast()
      }
    }
    for i in stride(from: callouts.count - 1, through: 0, by: -1) {
      callouts[i].life -= dt
      if callouts[i].life <= 0 {
        callouts[i] = callouts[callouts.count - 1]
        callouts.removeLast()
        continue
      }
      callouts[i].y -= dt * 0.08
    }
    for i in stride(from: ghostEchoes.count - 1, through: 0, by: -1) {
      ghostEchoes[i].life -= dt
      if ghostEchoes[i].life <= 0 {
        ghostEchoes[i] = ghostEchoes[ghostEchoes.count - 1]
        ghostEchoes.removeLast()
      }
    }
    for i in stride(from: cutFlashes.count - 1, through: 0, by: -1) {
      cutFlashes[i].life -= dt
      if cutFlashes[i].life <= 0 {
        cutFlashes[i] = cutFlashes[cutFlashes.count - 1]
        cutFlashes.removeLast()
      }
    }
    for i in stride(from: droplets.count - 1, through: 0, by: -1) {
      droplets[i].life -= dt
      if droplets[i].life <= 0 {
        droplets[i] = droplets[droplets.count - 1]
        droplets.removeLast()
        continue
      }
      droplets[i].x += droplets[i].vx * dt
      droplets[i].y += droplets[i].vy * dt
      droplets[i].vy += 1.25 * dt
    }
  }

  private func themeHeroTexture() -> ManagedTexture? {
    switch leaderboard.selectedDojoIndex {
    case 1: return winterHeroTex
    case 2: return duckHeroTex
    default: return ectoplasmBladeTex != nil ? (phantomWieldingTex ?? phantomTex) : phantomTex
    }
  }

  private func themeTargetTexture(variant: Int) -> ManagedTexture? {
    switch leaderboard.selectedDojoIndex {
    case 1: return winterTargetTex
    case 2: return duckTargetTex
    default: return pumpkinTextures.isEmpty ? nil : pumpkinTextures[variant % pumpkinTextures.count]
    }
  }

  private func themeHalfTexture(_ variant: Int) -> ManagedTexture? {
    switch leaderboard.selectedDojoIndex {
    case 1: return variant.isMultiple(of: 2) ? winterHalfLeftTex : winterHalfRightTex
    case 2: return variant.isMultiple(of: 2) ? duckHalfLeftTex : duckHalfRightTex
    default: return pieceTextures.isEmpty ? nil : pieceTextures[variant % pieceTextures.count]
    }
  }

  private func themeHazardTexture() -> ManagedTexture? {
    switch leaderboard.selectedDojoIndex {
    case 1: return winterHazardTex
    case 2: return duckHazardTex
    default: return bombTex
    }
  }

  private func themePowerTexture(_ power: SpecialPowerKind) -> ManagedTexture? {
    switch leaderboard.selectedDojoIndex {
    case 1:
      return winterPowerTex
    case 2:
      switch power {
      case .freeze: return duckPower1Tex
      case .frenzy, .doubleScore: return duckPower2Tex ?? duckPower1Tex
      }
    default:
      guard !sweetTextures.isEmpty else { return nil }
      switch power {
      case .freeze: return sweetTextures[0 % sweetTextures.count]
      case .doubleScore: return sweetTextures[1 % sweetTextures.count]
      case .frenzy: return sweetTextures[2 % sweetTextures.count]
      }
    }
  }

  private func activeThemeBackdrop(fallback: ManagedTexture?) -> ManagedTexture? {
    switch leaderboard.selectedDojoIndex {
    case 1: return themeSnowmanTex ?? fallback
    case 2: return themeDucklingTex ?? fallback
    default: return fallback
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
      if let bg = activeThemeBackdrop(fallback: backgroundTex) {
        let tint = leaderboard.hauntTint
        SDL_SetTextureColorMod(bg.pointer, tint.0, tint.1, tint.2)
        drawCover(bg, into: fullRect, offsetX: shakeX, offsetY: shakeY, renderer: renderer)
        SDL_SetTextureColorMod(bg.pointer, 255, 255, 255)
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
      if isPaused {
        renderPauseOverlay(renderer: renderer)
      }
    case .gameOver:
      renderGameOver(renderer: renderer)
    }

    SDL_RenderPresent(renderer)
  }

  private func drawCircleOutline(
    renderer: OpaquePointer,
    cx: Int32,
    cy: Int32,
    radius: Int32,
    thickness: Int32
  ) {
    let inner = max(1, radius - thickness)
    let r2Out = radius * radius
    let r2In = inner * inner
    for dy in (-radius)...radius {
      let dxOut = Int32(Double(r2Out - dy * dy).squareRoot())
      if abs(dy) >= inner {
        SDL_RenderDrawLine(renderer, cx - dxOut, cy + dy, cx + dxOut, cy + dy)
      } else {
        let dxIn = Int32(Double(r2In - dy * dy).squareRoot())
        SDL_RenderDrawLine(renderer, cx - dxOut, cy + dy, cx - dxIn, cy + dy)
        SDL_RenderDrawLine(renderer, cx + dxIn, cy + dy, cx + dxOut, cy + dy)
      }
    }
  }

  private func renderMenu(renderer: OpaquePointer) {
    let full = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    if let bg = activeThemeBackdrop(fallback: splashTex ?? backgroundTex) {
      drawCover(bg, into: full, offsetX: 0, offsetY: 0, renderer: renderer)
    } else {
      SDL_SetRenderDrawColor(renderer, 18, 14, 30, 255)
      SDL_RenderClear(renderer)
    }

    var shade = full
    SDL_SetRenderDrawColor(renderer, 10, 6, 20, 130)
    SDL_RenderFillRect(renderer, &shade)

    // Clean textured Crypt & Rules pills in top-right (zero debug wireframe clutter).
    let utils = menuUtilityRects()
    drawButton(utils.dojo, title: hintLabel("SETTINGS", key: "O"), isPrimary: false, renderer: renderer)
    drawButton(utils.help, title: hintLabel("HOW TO PLAY", key: "H"), isPrimary: false, renderer: renderer)

    // Theme-specific hero (Ghost + Ectoplasm Sword in Halloween; Snowman in Winter; Duckling in Spring).
    let buttons = menuButtons()
    let ringTop = buttons.first?.rect.y ?? (windowHeight / 2)
    let heroSize = leaderboard.selectedDojoIndex == 1 ? sc(166) : sc(136)
    let heroY = max(heroSize / 2 + sc(26), ringTop - sc(215))
    let heroBob = Int32(sin(animationClock * 2.6) * 8.0)
    let heroTilt = sin(animationClock * 1.4) * 5.0
    if let hero = themeHeroTexture() {
      drawFit(
        hero,
        centerX: windowWidth / 2,
        centerY: heroY + heroBob,
        maxWidth: heroSize,
        maxHeight: heroSize,
        angleDeg: heroTilt,
        renderer: renderer
      )
    }
    if leaderboard.selectedDojoIndex == 0 {
      drawSwordInGhostHand(
        gx: windowWidth / 2,
        gy: heroY + heroBob,
        gSize: heroSize,
        ghostTiltDeg: heroTilt,
        swingDeg: sin(animationClock * 2.2) * 8.0,
        alpha: 255,
        renderer: renderer
      )
    }

    let menuTitle: String
    let menuTagline: String
    switch leaderboard.selectedDojoIndex {
    case 1:
      menuTitle = "SNOWMAN DODGE"
      menuTagline = "Slice flying snowballs. Dodge cheeky penguins. Catch frost stars!"
    case 2:
      menuTitle = "UGLY DUCKLING"
      menuTagline = "Slice spring leaves. Dodge naughty ducks. Reap meadow friends!"
    default:
      menuTitle = "PUMKIN RAID"
      menuTagline = "Slice cursed pumpkins. Dodge bombs. Reap Halloween sweets!"
    }
    drawText(
      menuTitle,
      font: fontLarge,
      x: windowWidth / 2,
      y: heroY + sc(74),
      color: SDL_Color(r: 255, g: 170, b: 45, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      menuTagline,
      font: fontSmall,
      x: windowWidth / 2,
      y: heroY + sc(130),
      color: SDL_Color(r: 225, g: 236, b: 255, a: 230),
      centered: true,
      scaleMultiplier: fittedScale(
        for: menuTagline,
        font: fontSmall,
        maxWidth: windowWidth - sc(64),
        preferred: 0.90
      ),
      renderer: renderer
    )
    let promptPulse = UInt8(190 + Int(sin(animationClock * 3.6) * 55.0))
    drawText(
      leaderboard.hoverSliceEnabled
        ? "SWIPE THROUGH A RING TO PLAY!"
        : "HOLD LEFT CLICK & SLICE A RING TO START!",
      font: fontSmall,
      x: windowWidth / 2,
      y: ringTop - sc(26),
      color: SDL_Color(r: 115, g: 248, b: 215, a: promptPulse),
      centered: true,
      scaleMultiplier: 0.88,
      renderer: renderer
    )

    // Fruit Ninja-style sliceable rotating Halloween Dojo Mode Rings.
    for (idx, button) in buttons.enumerated() {
      let r = button.rect
      let cx = r.x + r.w / 2
      let cy = r.y + r.h / 2
      let radius = r.w / 2 - sc(6)
      let hovered = contains(r, x: mouseX, y: mouseY)
      let accent: (UInt8, UInt8, UInt8)
      let centerTex: ManagedTexture?
      switch button.mode {
      case .classic:
        accent = (255, 175, 65)
        centerTex = themeTargetTexture(variant: 0)
      case .zen:
        accent = (85, 225, 155)
        centerTex = themePowerTexture(.doubleScore)
      case .arcade:
        accent = (85, 215, 255)
        centerTex = themePowerTexture(.frenzy)
      }

      let dir = idx.isMultiple(of: 2) ? 1.0 : -1.0
      if let ringTex = modeRingTex {
        SDL_SetTextureColorMod(ringTex.pointer, accent.0, accent.1, accent.2)
        SDL_SetTextureAlphaMod(ringTex.pointer, hovered ? 255 : 228)
        drawFit(
          ringTex,
          centerX: cx,
          centerY: cy,
          maxWidth: r.w,
          maxHeight: r.h,
          angleDeg: animationClock * 8.0 * dir,
          renderer: renderer
        )
        SDL_SetTextureColorMod(ringTex.pointer, 255, 255, 255)
        SDL_SetTextureAlphaMod(ringTex.pointer, 255)
      } else {
        SDL_SetRenderDrawColor(renderer, 16, 11, 28, hovered ? 238 : 205)
        fillCircle(renderer: renderer, cx: cx, cy: cy, radius: radius)
        SDL_SetRenderDrawColor(renderer, accent.0, accent.1, accent.2, hovered ? 255 : 210)
        drawCircleOutline(renderer: renderer, cx: cx, cy: cy, radius: radius, thickness: sc(5))
        SDL_SetRenderDrawColor(renderer, accent.0, accent.1, accent.2, 95)
        drawCircleOutline(renderer: renderer, cx: cx, cy: cy, radius: radius - sc(12), thickness: 2)
      }

      if let icon = centerTex {
        let bob = Int32(sin(animationClock * 3.0 + Double(idx)) * 4.0)
        drawFit(
          icon,
          centerX: cx,
          centerY: cy - sc(24) + bob,
          maxWidth: sc(74),
          maxHeight: sc(74),
          angleDeg: sin(animationClock * 1.5 + Double(idx)) * 12.0,
          renderer: renderer
        )
      }
      let titleScale = fittedScale(
        for: button.title,
        font: fontMedium,
        maxWidth: Int32(Double(r.w) * 0.66),
        preferred: 1.0
      )
      drawText(
        button.title,
        font: fontMedium,
        x: cx,
        y: cy + sc(18),
        color: SDL_Color(r: 255, g: 244, b: 215, a: 255),
        centered: true,
        scaleMultiplier: titleScale,
        renderer: renderer
      )
      let subScale = fittedScale(
        for: button.subtitle,
        font: fontSmall,
        maxWidth: Int32(Double(r.w) * 0.58),
        preferred: 0.78
      )
      drawText(
        button.subtitle,
        font: fontSmall,
        x: cx,
        y: cy + sc(50),
        color: SDL_Color(r: 198, g: 226, b: 255, a: 235),
        centered: true,
        scaleMultiplier: subScale,
        renderer: renderer
      )
      let best = leaderboard.bestScore(for: button.mode, world: leaderboard.selectedDojoIndex)
      drawText(
        "BEST: \(best)",
        font: fontSmall,
        x: cx,
        y: r.y + r.h + sc(12),
        color: SDL_Color(r: accent.0, g: accent.1, b: accent.2, a: 255),
        centered: true,
        scaleMultiplier: 0.92,
        renderer: renderer
      )
    }

    let dayIndex = Int(Date().timeIntervalSince1970 / 86_400)
    let daily = DailyChallengeSpec.forDay(dayIndex)
    let dailyDone = leaderboard.completedDailyDayIndex == dayIndex
    let dailyText =
      dailyDone
      ? "DAILY CHALLENGE DONE! STREAK x\(max(1, leaderboard.dailyStreak))"
      : daily.summary
    drawText(
      dailyText,
      font: fontSmall,
      x: windowWidth / 2,
      y: windowHeight - sc(58),
      color: dailyDone ? SDL_Color(r: 95, g: 245, b: 165, a: 245) : SDL_Color(r: 255, g: 215, b: 95, a: 235),
      centered: true,
      scaleMultiplier: fittedScale(
        for: dailyText,
        font: fontSmall,
        maxWidth: windowWidth - sc(48),
        preferred: 0.72
      ),
      renderer: renderer
    )

    let footerText = "FAST FLICKS PARRY HAZARDS • PRESS O FOR SETTINGS • PRESS H FOR RULES"
    drawText(
      footerText,
      font: fontSmall,
      x: windowWidth / 2,
      y: windowHeight - sc(34),
      color: SDL_Color(r: 165, g: 205, b: 235, a: 205),
      centered: true,
      scaleMultiplier: fittedScale(
        for: footerText,
        font: fontSmall,
        maxWidth: windowWidth - sc(48),
        preferred: 0.80
      ),
      renderer: renderer
    )

    // Live ectoplasm trail on menu so slicing rings feels instant!
    let w = Double(windowWidth)
    let h = Double(windowHeight)
    for seg in trails {
      let ratio = seg.life / 0.20
      let outerAlpha = UInt8(min(220, max(0, Int(ratio * 200))))
      let coreAlpha = UInt8(min(255, max(0, Int(ratio * 255))))
      let x1 = Int32(seg.from.x * w)
      let y1 = Int32(seg.from.y * h)
      let x2 = Int32(seg.to.x * w)
      let y2 = Int32(seg.to.y * h)
      SDL_SetRenderDrawColor(renderer, 55, 245, 165, outerAlpha)
      for ox in Int32(-2)...Int32(2) {
        SDL_RenderDrawLine(renderer, x1 + ox, y1, x2 + ox, y2)
        SDL_RenderDrawLine(renderer, x1, y1 + ox, x2, y2 + ox)
      }
      SDL_SetRenderDrawColor(renderer, 255, 255, 255, coreAlpha)
      SDL_RenderDrawLine(renderer, x1, y1, x2, y2)
    }

    if showHowToPlay {
      renderHowToPlayModal(renderer: renderer)
    } else if showStickerBook {
      renderStickerBookModal(renderer: renderer)
    } else if showDojoModal {
      renderDojoModal(renderer: renderer)
    }
  }

  private func themeModalAccent() -> (UInt8, UInt8, UInt8) {
    themePalette().accent
  }

  private func themePalette() -> (
    accent: (UInt8, UInt8, UInt8),
    panelMod: (UInt8, UInt8, UInt8),
    bannerMod: (UInt8, UInt8, UInt8),
    cardFill: (UInt8, UInt8, UInt8),
    primaryBtnMod: (UInt8, UInt8, UInt8)
  ) {
    switch leaderboard.selectedDojoIndex {
    case 1:
      return (
        accent: (95, 215, 255),
        panelMod: (185, 230, 255),
        bannerMod: (145, 225, 255),
        cardFill: (14, 28, 52),
        primaryBtnMod: (120, 215, 255)
      )
    case 2:
      return (
        accent: (115, 245, 125),
        panelMod: (205, 255, 210),
        bannerMod: (155, 245, 165),
        cardFill: (16, 36, 28),
        primaryBtnMod: (140, 245, 165)
      )
    default:
      return (
        accent: (255, 175, 65),
        panelMod: (255, 240, 228),
        bannerMod: (255, 205, 130),
        cardFill: (30, 18, 44),
        primaryBtnMod: (255, 220, 185)
      )
    }
  }

  private func drawModalShell(
    card: SDL_Rect,
    title: String,
    accent: (UInt8, UInt8, UInt8),
    renderer: OpaquePointer
  ) {
    var veil = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    SDL_SetRenderDrawColor(renderer, 6, 4, 14, 205)
    SDL_RenderFillRect(renderer, &veil)

    let pal = themePalette()
    drawDojoCard(card, headerHeight: sc(64), accent: accent, renderer: renderer)
    let bannerW = min(sc(430), card.w - sc(110))
    let bannerH = sc(40)
    if let seal = sealBannerTex {
      let bannerRect = SDL_Rect(
        x: card.x + (card.w - bannerW) / 2,
        y: card.y + sc(22),
        w: bannerW,
        h: bannerH
      )
      SDL_SetTextureColorMod(seal.pointer, pal.bannerMod.0, pal.bannerMod.1, pal.bannerMod.2)
      drawThreeSliceH(seal, into: bannerRect, renderer: renderer)
      SDL_SetTextureColorMod(seal.pointer, 255, 255, 255)
    }
    drawText(
      title,
      font: fontSmall,
      x: card.x + card.w / 2,
      y: card.y + sc(42),
      color: SDL_Color(r: 255, g: 238, b: 175, a: 255),
      centered: true,
      vCentered: true,
      scaleMultiplier: fittedScale(
        for: title,
        font: fontSmall,
        maxWidth: bannerW - sc(36),
        preferred: 0.88
      ),
      renderer: renderer
    )
  }

  private func renderStickerBookModal(renderer: OpaquePointer) {
    let cardW = min(sc(760), windowWidth - sc(48))
    let cardH = min(sc(610), windowHeight - sc(32))
    let card = SDL_Rect(
      x: (windowWidth - cardW) / 2,
      y: (windowHeight - cardH) / 2,
      w: cardW,
      h: cardH
    )
    let unlockedCount = StickerCatalog.unlocked(totalSlices: leaderboard.totalSliced).count
    drawModalShell(
      card: card,
      title: "STICKER BOOK (\(unlockedCount)/\(StickerCatalog.all.count))",
      accent: themeModalAccent(),
      renderer: renderer
    )
    let cols = 4
    let pad = sc(44)
    let gap = sc(14)
    let cellW = (cardW - pad * 2 - gap * Int32(cols - 1)) / Int32(cols)
    let cellH = sc(112)
    let startY = card.y + sc(86)
    for (idx, sticker) in StickerCatalog.all.enumerated() {
      let col = Int32(idx % cols)
      let row = Int32(idx / cols)
      var cell = SDL_Rect(
        x: card.x + pad + col * (cellW + gap),
        y: startY + row * (cellH + gap),
        w: cellW,
        h: cellH
      )
      let unlocked = leaderboard.totalSliced >= sticker.requiredSlices
      let pal = themePalette()
      SDL_SetRenderDrawColor(
        renderer,
        unlocked ? min(255, pal.cardFill.0 + 18) : pal.cardFill.0,
        unlocked ? min(255, pal.cardFill.1 + 18) : pal.cardFill.1,
        unlocked ? min(255, pal.cardFill.2 + 22) : pal.cardFill.2,
        230
      )
      SDL_RenderFillRect(renderer, &cell)
      let borderCol: (UInt8, UInt8, UInt8) = unlocked ? pal.accent : (82, 92, 125)
      SDL_SetRenderDrawColor(renderer, borderCol.0, borderCol.1, borderCol.2, unlocked ? 245 : 140)
      SDL_RenderDrawRect(renderer, &cell)
      drawText(
        sticker.world.seasonName,
        font: fontSmall,
        x: cell.x + cellW / 2,
        y: cell.y + sc(24),
        color: SDL_Color(r: unlocked ? 130 : 120, g: unlocked ? 235 : 130, b: 255, a: 230),
        centered: true,
        scaleMultiplier: 0.62,
        renderer: renderer
      )
      drawText(
        sticker.title,
        font: fontSmall,
        x: cell.x + cellW / 2,
        y: cell.y + sc(56),
        color: SDL_Color(r: unlocked ? 255 : 155, g: unlocked ? 238 : 160, b: unlocked ? 170 : 180, a: 255),
        centered: true,
        scaleMultiplier: fittedScale(for: sticker.title, font: fontSmall, maxWidth: cellW - sc(14), preferred: 0.68),
        renderer: renderer
      )
      drawText(
        unlocked ? "UNLOCKED!" : "\(sticker.requiredSlices) SLICES",
        font: fontSmall,
        x: cell.x + cellW / 2,
        y: cell.y + sc(90),
        color: SDL_Color(r: unlocked ? 95 : 145, g: unlocked ? 245 : 150, b: unlocked ? 165 : 175, a: 240),
        centered: true,
        scaleMultiplier: 0.58,
        renderer: renderer
      )
    }
    let closeBtn = SDL_Rect(
      x: card.x + (cardW - sc(216)) / 2,
      y: card.y + cardH - sc(42) - sc(44),
      w: sc(216),
      h: sc(44)
    )
    drawButton(closeBtn, title: hintLabel("CLOSE", key: "ESC"), isPrimary: true, renderer: renderer)
  }

  private func renderDojoModal(renderer: OpaquePointer) {
    let modal = dojoModalLayout()
    drawModalShell(
      card: modal.card,
      title: "SETTINGS & GAME WORLDS",
      accent: themeModalAccent(),
      renderer: renderer
    )

    let themeSpecs: [(String, String, ManagedTexture?, (UInt8, UInt8, UInt8))] = [
      ("PUMPKIN RAID", "HALLOWEEN", phantomWieldingTex ?? phantomTex, (255, 152, 48)),
      ("SNOWMAN DODGE", "WINTER", winterHeroTex, (95, 215, 255)),
      ("UGLY DUCKLING", "SPRING", duckHeroTex, (115, 245, 125)),
    ]
    for (idx, tRect) in modal.themes.enumerated() {
      let spec = themeSpecs[idx]
      let selected = leaderboard.selectedDojoIndex == idx
      let hovered = contains(tRect, x: mouseX, y: mouseY)
      let scale = (selected || hovered) ? 1.03 : 1.0
      let tw = Int32((Double(tRect.w) * scale).rounded())
      let th = Int32((Double(tRect.h) * scale).rounded())
      var r = SDL_Rect(
        x: tRect.x - (tw - tRect.w) / 2,
        y: tRect.y - (th - tRect.h) / 2,
        w: tw,
        h: th
      )
      if let cardTex = secondaryButtonTex {
        if selected {
          SDL_SetTextureColorMod(cardTex.pointer, spec.3.0, spec.3.1, spec.3.2)
        } else {
          let tint: UInt8 = hovered ? 215 : 145
          SDL_SetTextureColorMod(cardTex.pointer, tint, tint, tint)
        }
        drawNineSlice(cardTex, into: r, cornerDest: sc(14), renderer: renderer)
        SDL_SetTextureColorMod(cardTex.pointer, 255, 255, 255)
      } else {
        SDL_SetRenderDrawColor(renderer, 26, 18, 44, selected ? 245 : 200)
        SDL_RenderFillRect(renderer, &r)
      }
      if let icon = spec.2 {
        let iconMax = min(sc(62), r.h * 46 / 100)
        drawFit(
          icon,
          centerX: r.x + r.w / 2,
          centerY: r.y + r.h * 34 / 100,
          maxWidth: iconMax,
          maxHeight: iconMax,
          angleDeg: 0,
          renderer: renderer
        )
      }
      drawText(
        spec.0,
        font: fontSmall,
        x: r.x + r.w / 2,
        y: r.y + r.h * 68 / 100,
        color: SDL_Color(r: 255, g: 248, b: 228, a: 255),
        centered: true,
        vCentered: true,
        scaleMultiplier: fittedScale(for: spec.0, font: fontSmall, maxWidth: r.w - sc(18), preferred: 0.66),
        renderer: renderer
      )
      drawText(
        selected ? "ACTIVE • \(spec.1)" : spec.1,
        font: fontSmall,
        x: r.x + r.w / 2,
        y: r.y + r.h * 86 / 100,
        color: SDL_Color(r: spec.3.0, g: spec.3.1, b: spec.3.2, a: 255),
        centered: true,
        vCentered: true,
        scaleMultiplier: 0.56,
        renderer: renderer
      )
    }

    let entries: [(String, String, (UInt8, UInt8, UInt8), Bool)] = [
      (hintLabel("SWIPE TRAIL", key: "B"), leaderboard.bladeLabel, leaderboard.bladeAccent, false),
      (hintLabel("SOUND & MUSIC", key: "M"), isMuted ? "MUTED" : "ON", isMuted ? (255, 95, 95) : (85, 245, 165), true),
      (
        hintLabel("HOVER-TO-SLICE", key: "C"),
        leaderboard.hoverSliceEnabled ? "ON" : "OFF",
        leaderboard.hoverSliceEnabled ? (85, 245, 165) : (165, 185, 215),
        true
      ),
      (
        hintLabel("HIGH-CONTRAST HAZARDS", key: "X"),
        leaderboard.highContrastMode ? "ON" : "OFF",
        leaderboard.highContrastMode ? (110, 225, 255) : (165, 185, 215),
        true
      ),
      (
        hintLabel("REDUCED SCREEN SHAKE", key: "V"),
        leaderboard.reducedShake ? "ON" : "OFF",
        leaderboard.reducedShake ? (110, 225, 255) : (165, 185, 215),
        true
      ),
      (
        hintLabel("COLOR ASSIST", key: "K"),
        leaderboard.colorAssist.label,
        leaderboard.bladeAccent,
        false
      ),
      (
        "KID MODE (NO FAIL)",
        leaderboard.kidModeEnabled ? "ON" : "OFF",
        leaderboard.kidModeEnabled ? (255, 205, 85) : (165, 185, 215),
        true
      ),
    ]
    for (idx, rowRect) in modal.rows.enumerated() {
      let item = entries[idx]
      let hovered = contains(rowRect, x: mouseX, y: mouseY)
      var r = rowRect
      let pal = themePalette()
      SDL_SetRenderDrawColor(
        renderer,
        hovered ? min(255, pal.cardFill.0 + 14) : pal.cardFill.0,
        hovered ? min(255, pal.cardFill.1 + 14) : pal.cardFill.1,
        hovered ? min(255, pal.cardFill.2 + 18) : pal.cardFill.2,
        225
      )
      SDL_RenderFillRect(renderer, &r)
      SDL_SetRenderDrawColor(
        renderer,
        hovered ? item.2.0 : pal.accent.0 / 2,
        hovered ? item.2.1 : pal.accent.1 / 2,
        hovered ? item.2.2 : pal.accent.2 / 2,
        hovered ? 225 : 155
      )
      SDL_RenderDrawRect(renderer, &r)
      var accentBar = SDL_Rect(x: r.x + sc(2), y: r.y + sc(5), w: sc(5), h: r.h - sc(10))
      SDL_SetRenderDrawColor(renderer, item.2.0, item.2.1, item.2.2, hovered ? 255 : 210)
      SDL_RenderFillRect(renderer, &accentBar)
      drawText(
        item.0,
        font: fontSmall,
        x: r.x + sc(18),
        y: r.y + r.h / 2,
        color: SDL_Color(r: 238, g: 244, b: 255, a: 255),
        centered: false,
        vCentered: true,
        scaleMultiplier: 0.78,
        renderer: renderer
      )
      let pillW = item.3 ? sc(86) : sc(184)
      var pill = SDL_Rect(x: r.x + r.w - sc(10) - pillW, y: r.y + sc(5), w: pillW, h: r.h - sc(10))
      if let pillTex = secondaryButtonTex {
        SDL_SetTextureColorMod(pillTex.pointer, item.2.0, item.2.1, item.2.2)
        drawThreeSliceH(pillTex, into: pill, renderer: renderer)
        SDL_SetTextureColorMod(pillTex.pointer, 255, 255, 255)
      } else {
        SDL_SetRenderDrawColor(renderer, item.2.0 / 4, item.2.1 / 4, item.2.2 / 4, 230)
        SDL_RenderFillRect(renderer, &pill)
      }
      drawText(
        item.1,
        font: fontSmall,
        x: pill.x + pill.w / 2,
        y: pill.y + pill.h / 2,
        color: SDL_Color(r: 255, g: 248, b: 235, a: 255),
        centered: true,
        vCentered: true,
        scaleMultiplier: fittedScale(for: item.1, font: fontSmall, maxWidth: pill.w - sc(16), preferred: 0.66),
        renderer: renderer
      )
    }

    let cryptFooter = leaderboard.nextUnlockSummary()
    let footerY = modal.closeBtn.y - sc(16)
    drawText(
      cryptFooter,
      font: fontSmall,
      x: modal.card.x + modal.card.w / 2,
      y: footerY,
      color: SDL_Color(r: 185, g: 215, b: 248, a: 225),
      centered: true,
      vCentered: true,
      scaleMultiplier: fittedScale(
        for: cryptFooter,
        font: fontSmall,
        maxWidth: modal.card.w - sc(48),
        preferred: 0.66
      ),
      renderer: renderer
    )
    drawButton(modal.closeBtn, title: hintLabel("DONE", key: "ESC"), isPrimary: true, renderer: renderer)
  }

  private func renderHowToPlayModal(renderer: OpaquePointer) {
    let cardW = min(sc(720), windowWidth - sc(48))
    let cardH = min(sc(560), windowHeight - sc(36))
    let card = SDL_Rect(x: (windowWidth - cardW) / 2, y: (windowHeight - cardH) / 2, w: cardW, h: cardH)
    let accent = themeModalAccent()
    let modalTitle: String
    let rows: [(ManagedTexture?, String, String, (UInt8, UInt8, UInt8))]
    switch leaderboard.selectedDojoIndex {
    case 1:
      modalTitle = "HOW TO PLAY • SNOWMAN DODGE"
      rows = [
        (winterHeroTex, "SLEDDING SNOWMAN", "Swipe across flying snowballs to burst them & chain 3X combos!", (95, 215, 255)),
        (winterTargetTex, "PACKED SNOWBALLS", "Slice snowballs before they drop! Colliding with the Snowman costs a life.", (225, 248, 255)),
        (winterHazardTex, "GIANT AVALANCHE BALLS", "Huge spiky snowballs! Instant Game Over in Classic; -10 pts in Arcade.", (255, 85, 115)),
        (winterPowerTex, "SKIING SNOWMAN BOOSTS", "Slows snowstorms (Freeze), doubles points (2X), or triggers Snow Frenzy!", (125, 245, 195)),
      ]
    case 2:
      modalTitle = "HOW TO PLAY • UGLY DUCKLING"
      rows = [
        (duckHeroTex, "SPRING POND SPLASH", "Swipe across the pond to slice floating targets & chain 3X combos!", (115, 245, 125)),
        (duckTargetTex, "MEADOW TARGETS", "Slice before they fall! Bumping into your Duckling Hero also costs a life.", (255, 225, 105)),
        (duckHazardTex, "NAUGHTY DUCKS", "Watch out! Instant Game Over in Classic; -10 points in Arcade.", (255, 85, 115)),
        (duckPower1Tex, "GOLDEN DUCK POWER-UPS", "Triggers Pond Freeze, Double Points (2X), or Spring Frenzy waves!", (95, 225, 255)),
      ]
    default:
      modalTitle = "HOW TO PLAY • PUMPKIN RAID"
      rows = [
        (ectoplasmBladeTex, "ECTOPLASM SLASH", "Hold & drag anywhere to cleave pumpkins & chain 3X combos.", (85, 240, 175)),
        (pumpkinTextures.first, "HAUNTED PUMPKINS", "Slice before they drop! Colliding with the Ghost also costs a life.", (255, 175, 65)),
        (bombTex, "CURSED BOMBS", "Instant Game Over in Classic; -10 points in Arcade.", (240, 75, 115)),
        (sweetTextures.count >= 3 ? sweetTextures[2] : sweetTextures.first, "HALLOWEEN SWEETS", "Peppermint = Freeze, Green Candy = 2X Score, Candy Corn = Frenzy!", (95, 225, 255)),
      ]
    }
    drawModalShell(card: card, title: modalTitle, accent: accent, renderer: renderer)
    let pad = sc(44)
    let closeBtn = SDL_Rect(
      x: card.x + (cardW - sc(216)) / 2,
      y: card.y + cardH - sc(42) - sc(44),
      w: sc(216),
      h: sc(44)
    )
    let listTop = card.y + sc(84)
    let listBottom = closeBtn.y - sc(20)
    let rowStep = max(sc(66), (listBottom - listTop) / 4)
    let rowH = max(sc(58), rowStep - sc(10))
    let pal = themePalette()
    for (idx, row) in rows.enumerated() {
      var r = SDL_Rect(x: card.x + pad, y: listTop + Int32(idx) * rowStep, w: cardW - pad * 2, h: rowH)
      SDL_SetRenderDrawColor(renderer, pal.cardFill.0, pal.cardFill.1, pal.cardFill.2, 225)
      SDL_RenderFillRect(renderer, &r)
      SDL_SetRenderDrawColor(renderer, row.3.0, row.3.1, row.3.2, 130)
      SDL_RenderDrawRect(renderer, &r)
      var accentBar = SDL_Rect(x: r.x + sc(2), y: r.y + sc(6), w: sc(5), h: r.h - sc(12))
      SDL_SetRenderDrawColor(renderer, row.3.0, row.3.1, row.3.2, 220)
      SDL_RenderFillRect(renderer, &accentBar)
      if let icon = row.0 {
        drawFit(
          icon,
          centerX: r.x + sc(42),
          centerY: r.y + r.h / 2,
          maxWidth: min(sc(48), r.h - sc(14)),
          maxHeight: min(sc(48), r.h - sc(14)),
          angleDeg: 0,
          renderer: renderer
        )
      }
      drawText(
        row.1,
        font: fontSmall,
        x: r.x + sc(80),
        y: r.y + r.h * 32 / 100,
        color: SDL_Color(r: row.3.0, g: row.3.1, b: row.3.2, a: 255),
        centered: false,
        vCentered: true,
        scaleMultiplier: 0.86,
        renderer: renderer
      )
      drawText(
        row.2,
        font: fontSmall,
        x: r.x + sc(80),
        y: r.y + r.h * 68 / 100,
        color: SDL_Color(r: 228, g: 236, b: 252, a: 240),
        centered: false,
        vCentered: true,
        scaleMultiplier: fittedScale(
          for: row.2,
          font: fontSmall,
          maxWidth: r.w - sc(98),
          preferred: 0.74
        ),
        renderer: renderer
      )
    }
    drawButton(closeBtn, title: hintLabel("GOT IT", key: "ESC"), isPrimary: true, renderer: renderer)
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

    // Offscreen directional telegraphs for incoming side/top spawns.
    let margin = sc(22)
    let pulseR = sc(10) + Int32(abs(sin(animationClock * 10.0)) * Double(sc(4)))
    for item in engine.items {
      let offX = item.position.x < 0.02 || item.position.x > 0.98
      let offY = item.position.y < 0.02
      guard offX || offY else { continue }
      let tx = min(windowWidth - margin, max(margin, Int32(item.position.x * w)))
      let ty = min(windowHeight - margin, max(margin, Int32(item.position.y * h)))
      let col: (UInt8, UInt8, UInt8)
      switch item.kind {
      case .bomb: col = (255, 55, 95)
      case .power: col = (85, 235, 255)
      case .target: col = (255, 165, 45)
      }
      SDL_SetRenderDrawColor(renderer, col.0, col.1, col.2, 220)
      fillCircle(renderer: renderer, cx: tx, cy: ty, radius: pulseR)
      SDL_SetRenderDrawColor(renderer, 255, 255, 255, 240)
      fillCircle(renderer: renderer, cx: tx, cy: ty, radius: max(2, pulseR / 3))
    }

    // Active tossed items (strict aspect-fit).
    for item in engine.items {
      let cx = Int32(item.position.x * w) + shakeX
      let cy = Int32(item.position.y * h) + shakeY
      let maxDim = Int32(item.radius * minDim * 2.35)
      let deg = item.rotation * 180.0 / .pi

      switch item.kind {
      case .target:
        let isBoss = item.maxHitPoints > 1
        if isBoss {
          let pulse = Int32(sin(animationClock * 8.0) * 6.0)
          SDL_SetRenderDrawColor(renderer, 255, 185, 45, 72)
          fillCircle(renderer: renderer, cx: cx, cy: cy, radius: maxDim / 2 + sc(8) + pulse)
        }
        if let tex = themeTargetTexture(variant: item.variant) {
          if isBoss {
            SDL_SetTextureColorMod(tex.pointer, 255, 210, 145)
          } else {
            SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
          }
          drawFit(
            tex,
            centerX: cx,
            centerY: cy,
            maxWidth: maxDim,
            maxHeight: maxDim,
            angleDeg: deg,
            renderer: renderer
          )
          SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
        }
        if isBoss {
          let pipW = sc(22)
          let pipH = sc(8)
          let pipGap = sc(6)
          let totalW = Int32(item.maxHitPoints) * pipW + Int32(item.maxHitPoints - 1) * pipGap
          let startX = cx - totalW / 2
          let barY = cy - maxDim / 2 - sc(18)
          var bgBar = SDL_Rect(x: startX - 3, y: barY - 3, w: totalW + 6, h: pipH + 6)
          SDL_SetRenderDrawColor(renderer, 14, 8, 20, 210)
          SDL_RenderFillRect(renderer, &bgBar)
          for i in 0..<item.maxHitPoints {
            var pip = SDL_Rect(
              x: startX + Int32(i) * (pipW + pipGap),
              y: barY,
              w: pipW,
              h: pipH
            )
            if i < item.hitPoints {
              SDL_SetRenderDrawColor(renderer, 255, 210, 55, 245)
            } else {
              SDL_SetRenderDrawColor(renderer, 55, 35, 45, 190)
            }
            SDL_RenderFillRect(renderer, &pip)
          }
          // Boss Finisher directional slash guide during 0.35x slow-mo.
          if engine.bossFinisherRemaining > 0 && item.hitPoints == 1 {
            let guideLen = maxDim / 2 + sc(16)
            SDL_SetRenderDrawColor(renderer, 85, 255, 175, 240)
            for off in Int32(-2)...Int32(2) {
              SDL_RenderDrawLine(
                renderer,
                cx - guideLen,
                cy + guideLen / 2 + off,
                cx + guideLen,
                cy - guideLen / 2 + off
              )
            }
          }
        }
      case .bomb:
        let pulse = Int32(sin(animationClock * 10.0) * 5.0)
        SDL_SetRenderDrawColor(renderer, 205, 45, 240, 88)
        fillCircle(renderer: renderer, cx: cx, cy: cy, radius: maxDim / 2 + 8 + pulse)
        if leaderboard.highContrastMode {
          SDL_SetRenderDrawColor(renderer, 255, 255, 255, 235)
          fillCircle(renderer: renderer, cx: cx, cy: cy, radius: maxDim / 2 + 4)
        }
        let hzDim = leaderboard.selectedDojoIndex == 1 ? Int32(Double(maxDim) * 1.28) : maxDim
        if let bomb = themeHazardTexture() {
          drawFit(bomb, centerX: cx, centerY: cy, maxWidth: hzDim, maxHeight: hzDim, angleDeg: deg, renderer: renderer)
        }
        if leaderboard.selectedDojoIndex == 0 {
          // Crackling fuse sparks near top-right fuse tip on Halloween bombs.
          let fuseX = cx + Int32(Double(hzDim) * 0.24)
          let fuseY = cy - Int32(Double(hzDim) * 0.34)
          for spark in 0..<4 {
            let phase = animationClock * 18.0 + Double(spark) * 1.7 + Double(item.id)
            let sx = fuseX + Int32((cos(phase * 1.3) * 8.0).rounded())
            let sy = fuseY + Int32((sin(phase * 1.9) * 8.0).rounded())
            SDL_SetRenderDrawColor(renderer, 255, spark.isMultiple(of: 2) ? 245 : 155, 65, 235)
            fillCircle(renderer: renderer, cx: sx, cy: sy, radius: max(2, hzDim / 26))
          }
        }
      case .power(let power):
        let glow: (UInt8, UInt8, UInt8)
        switch power {
        case .freeze:
          glow = (80, 228, 255)
        case .frenzy:
          glow = (255, 218, 48)
        case .doubleScore:
          glow = (85, 245, 125)
        }
        SDL_SetRenderDrawColor(renderer, glow.0, glow.1, glow.2, 80)
        fillCircle(renderer: renderer, cx: cx, cy: cy, radius: maxDim / 2 + 6)
        if let tex = themePowerTexture(power) {
          drawFit(
            tex,
            centerX: cx,
            centerY: cy,
            maxWidth: maxDim,
            maxHeight: maxDim,
            angleDeg: deg,
            renderer: renderer
          )
        } else if let orb = powerOrbTex {
          SDL_SetTextureColorMod(orb.pointer, glow.0, glow.1, glow.2)
          drawFit(
            orb,
            centerX: cx,
            centerY: cy,
            maxWidth: maxDim,
            maxHeight: maxDim,
            angleDeg: deg,
            renderer: renderer
          )
          SDL_SetTextureColorMod(orb.pointer, 255, 255, 255)
        }
      }
    }

    // Directional slice droplets along cutAngle.
    for drop in droplets {
      let alpha = UInt8(min(255, max(0, Int(drop.life / 0.45 * 255))))
      SDL_SetRenderDrawColor(renderer, drop.r, drop.g, drop.b, alpha)
      fillCircle(
        renderer: renderer,
        cx: Int32(drop.x * w) + shakeX,
        cy: Int32(drop.y * h) + shakeY,
        radius: Int32(drop.radius.rounded())
      )
    }

    // Flying split halves & parried bombs (aspect-fit).
    for half in halves {
      let alpha = UInt8(min(255, max(0, Int(half.life / 0.95 * 255))))
      let maxDim = Int32(0.115 * minDim)
      let hx = Int32(half.x * w) + shakeX
      let hy = Int32(half.y * h) + shakeY
      if half.variant == -1, let bomb = themeHazardTexture() {
        SDL_SetTextureColorMod(bomb.pointer, 110, 245, 255)
        SDL_SetTextureAlphaMod(bomb.pointer, alpha)
        drawFit(
          bomb,
          centerX: hx,
          centerY: hy,
          maxWidth: maxDim,
          maxHeight: maxDim,
          angleDeg: half.rotation * 180.0 / .pi,
          renderer: renderer
        )
        SDL_SetTextureColorMod(bomb.pointer, 255, 255, 255)
        SDL_SetTextureAlphaMod(bomb.pointer, 255)
      } else if let tex = themeHalfTexture(half.variant) {
        SDL_SetTextureAlphaMod(tex.pointer, alpha)
        drawFit(
          tex,
          centerX: hx,
          centerY: hy,
          maxWidth: maxDim,
          maxHeight: maxDim,
          angleDeg: half.rotation * 180.0 / .pi,
          renderer: renderer
        )
        SDL_SetTextureAlphaMod(tex.pointer, 255)
      }
    }

    // Crisp cut-seam flashes along slice angle.
    for flash in cutFlashes {
      let alpha = UInt8(min(255, max(0, Int(flash.life / 0.16 * 255))))
      let fx = Int32(flash.x * w) + shakeX
      let fy = Int32(flash.y * h) + shakeY
      let len = 0.085 * minDim
      let dx = Int32((cos(flash.angle) * len).rounded())
      let dy = Int32((sin(flash.angle) * len).rounded())
      SDL_SetRenderDrawColor(renderer, 165, 255, 215, alpha)
      SDL_RenderDrawLine(renderer, fx - dx, fy - dy, fx + dx, fy + dy)
    }

    // Soul Harvest ghost afterimages.
    let baseGSize = Int32(0.115 * minDim)
    let gSize = leaderboard.selectedDojoIndex == 1 ? Int32((Double(baseGSize) * 1.24).rounded()) : baseGSize
    if let hero = themeHeroTexture() {
      for echo in ghostEchoes {
        let eAlpha = UInt8(min(130, max(0, Int(echo.life / 0.24 * 130))))
        SDL_SetTextureColorMod(hero.pointer, 95, 255, 185)
        SDL_SetTextureAlphaMod(hero.pointer, eAlpha)
        drawFit(
          hero,
          centerX: Int32(echo.x * w) + shakeX,
          centerY: Int32(echo.y * h) + shakeY,
          maxWidth: gSize,
          maxHeight: gSize,
          angleDeg: echo.tilt,
          renderer: renderer
        )
        SDL_SetTextureColorMod(hero.pointer, 255, 255, 255)
        SDL_SetTextureAlphaMod(hero.pointer, 255)
      }
    }

    // Theme Hero (Ghost + Sword in Halloween; Snowman in Winter; Duckling in Spring).
    let cheerBounce = heroCheerRemaining > 0 ? Int32(abs(sin(animationClock * 18.0)) * Double(sc(16))) : 0
    let cheerSize = heroCheerRemaining > 0 ? Int32(Double(gSize) * 1.14) : gSize
    let gx = Int32(ghostPos.x * w) + shakeX
    let gy = Int32(ghostPos.y * h + sin(animationClock * 4.5) * 6.0) - cheerBounce + shakeY
    let hurting = engine.ghostHitCooldown > 0
    if hurting {
      SDL_SetRenderDrawColor(renderer, 255, 75, 75, 95)
      fillCircle(renderer: renderer, cx: gx, cy: gy, radius: cheerSize / 2)
    }
    let blinkAlpha: UInt8 =
      hurting && Int(animationClock * 16).isMultiple(of: 2) ? 95 : 255
    if let hero = themeHeroTexture() {
      SDL_SetTextureAlphaMod(hero.pointer, blinkAlpha)
      drawFit(
        hero,
        centerX: gx,
        centerY: gy,
        maxWidth: cheerSize,
        maxHeight: cheerSize,
        angleDeg: ghostTilt,
        renderer: renderer
      )
      SDL_SetTextureAlphaMod(hero.pointer, 255)
    }
    let feverActive = engine.soulFeverRemaining > 0
    if feverActive {
      let auraR = gSize / 2 + sc(16) + Int32(sin(animationClock * 12.0) * 5.0)
      SDL_SetRenderDrawColor(renderer, 65, 255, 165, 85)
      fillCircle(renderer: renderer, cx: gx, cy: gy, radius: auraR)
    }
    if leaderboard.selectedDojoIndex == 0 {
      let swordSwing = sin(ectoplasmSlashAngle) * (ectoplasmSlashGlow * 36.0)
      drawSwordInGhostHand(
        gx: gx,
        gy: gy,
        gSize: feverActive ? Int32((Double(gSize) * 1.25).rounded()) : gSize,
        ghostTiltDeg: ghostTilt,
        swingDeg: swordSwing,
        alpha: blinkAlpha,
        renderer: renderer
      )
    }
    if damageFlashRemaining > 0 {
      var flash = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
      let alpha = UInt8(min(140, Int(damageFlashRemaining / 0.35 * 140)))
      SDL_SetRenderDrawColor(renderer, 220, 28, 36, alpha)
      SDL_RenderFillRect(renderer, &flash)
    }

    // Glowing multi-layer velocity-tapered blade trail tinted by equipped BladeStyle.
    if !activeGhostSamples.isEmpty {
      let gIdx = Int(engine.elapsedSeconds * 20.0)
      if gIdx >= 1 && gIdx < activeGhostSamples.count {
        let gp = activeGhostSamples[gIdx]
        let gPrev = activeGhostSamples[gIdx - 1]
        let gxR = Int32(gp.x * w) + shakeX
        let gyR = Int32(gp.y * h) + shakeY
        SDL_SetRenderDrawColor(renderer, 185, 155, 255, 110)
        SDL_RenderDrawLine(renderer, Int32(gPrev.x * w) + shakeX, Int32(gPrev.y * h) + shakeY, gxR, gyR)
        fillCircle(renderer: renderer, cx: gxR, cy: gyR, radius: sc(8))
      }
    }
    if lastInputDevice == .gamepad {
      let rx = Int32(padCursor.x * w) + shakeX
      let ry = Int32(padCursor.y * h) + shakeY
      SDL_SetRenderDrawColor(renderer, 110, 245, 255, 200)
      drawCircleOutline(renderer: renderer, cx: rx, cy: ry, radius: sc(18), thickness: 2)
    }
    let accent = leaderboard.bladeAccent
    for seg in trails {
      let ratio = seg.life / 0.20
      let outerAlpha = UInt8(min(210, max(0, Int(ratio * 190))))
      let coreAlpha = UInt8(min(255, max(0, Int(ratio * 255))))
      let spread = max(1, Int32((seg.width * ratio * 1.8).rounded()))
      let x1 = Int32(seg.from.x * w)
      let y1 = Int32(seg.from.y * h)
      let x2 = Int32(seg.to.x * w)
      let y2 = Int32(seg.to.y * h)
      SDL_SetRenderDrawColor(renderer, accent.0, accent.1, accent.2, outerAlpha)
      for ox in (-spread)...spread {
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
    if engine.soulFeverRemaining > 0 || engine.powerState.isFrenzy {
      var topVignette = SDL_Rect(x: 0, y: 0, w: windowWidth, h: sc(126))
      SDL_SetRenderDrawColor(renderer, 6, 4, 16, 128)
      SDL_RenderFillRect(renderer, &topVignette)
    }
    drawText(
      "\(engine.score)",
      font: fontScoreLarge ?? fontMedium,
      x: sc(28),
      y: sc(16),
      color: SDL_Color(r: 255, g: 228, b: 128, a: 255),
      centered: false,
      renderer: renderer
    )

    // Soul Harvest gauge under score.
    let barW = sc(170)
    let barH = sc(10)
    var soulBg = SDL_Rect(x: sc(28), y: sc(102), w: barW, h: barH)
    SDL_SetRenderDrawColor(renderer, 16, 12, 28, 200)
    SDL_RenderFillRect(renderer, &soulBg)
    let soulPct =
      engine.soulFeverRemaining > 0
      ? min(1.0, engine.soulFeverRemaining / 4.0)
      : min(1.0, engine.soulCharge)
    var soulFill = SDL_Rect(
      x: sc(28),
      y: sc(102),
      w: Int32((Double(barW) * soulPct).rounded()),
      h: barH
    )
    if engine.soulFeverRemaining > 0 {
      SDL_SetRenderDrawColor(renderer, 85, 255, 165, 255)
    } else {
      SDL_SetRenderDrawColor(renderer, 82, 216, 255, 235)
    }
    SDL_RenderFillRect(renderer, &soulFill)
    SDL_SetRenderDrawColor(renderer, 255, 255, 255, 90)
    SDL_RenderDrawRect(renderer, &soulBg)
    drawText(
      engine.soulFeverRemaining > 0 ? "SOUL FEVER 2X!" : "SOUL HARVEST",
      font: fontSmall,
      x: sc(28),
      y: sc(116),
      color: engine.soulFeverRemaining > 0
        ? SDL_Color(r: 85, g: 255, b: 165, a: 255)
        : SDL_Color(r: 170, g: 220, b: 245, a: 210),
      centered: false,
      scaleMultiplier: 0.68,
      renderer: renderer
    )

    if engine.mode == .classic {
      let lives = engine.lives
      let lifeR = sc(14)
      for i in 0..<3 {
        let cx = windowWidth - sc(128) + Int32(i) * sc(40)
        let cy = sc(38)
        if i < lives {
          SDL_SetRenderDrawColor(renderer, 255, 138, 28, 255)
          fillCircle(renderer: renderer, cx: cx, cy: cy, radius: lifeR)
          SDL_SetRenderDrawColor(renderer, 255, 232, 130, 235)
          fillCircle(
            renderer: renderer,
            cx: cx - lifeR / 4,
            cy: cy - lifeR / 4,
            radius: max(3, lifeR / 3)
          )
        } else {
          SDL_SetRenderDrawColor(renderer, 42, 24, 38, 195)
          fillCircle(renderer: renderer, cx: cx, cy: cy, radius: lifeR)
          SDL_SetRenderDrawColor(renderer, 255, 72, 72, 245)
          let xr = lifeR / 2
          SDL_RenderDrawLine(renderer, cx - xr, cy - xr, cx + xr, cy + xr)
          SDL_RenderDrawLine(renderer, cx - xr, cy + xr, cx + xr, cy - xr)
        }
      }
    } else if let remaining = engine.remainingSeconds {
      let secs = Int(ceil(remaining))
      let timeText = "\(secs)s"
      let tm = measureText(timeText, font: fontScoreLarge ?? fontMedium)
      drawText(
        timeText,
        font: fontScoreLarge ?? fontMedium,
        x: windowWidth - sc(28) - tm.w,
        y: sc(16),
        color: secs <= 10
          ? SDL_Color(r: 255, g: 92, b: 92, a: 255)
          : SDL_Color(r: 185, g: 235, b: 255, a: 255),
        centered: false,
        renderer: renderer
      )
    }

    let hintText = isMuted ? "MUTED (M)" : "PAUSE (P) • MUTE (M)"
    let hm = measureText(hintText, font: fontSmall)
    drawText(
      hintText,
      font: fontSmall,
      x: windowWidth - sc(28) - hm.w,
      y: sc(74),
      color: SDL_Color(r: 195, g: 215, b: 245, a: 190),
      centered: false,
      renderer: renderer
    )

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

  private func drawThreeSliceH(
    _ tex: ManagedTexture,
    into dest: SDL_Rect,
    renderer: OpaquePointer
  ) {
    let sCap = max(1, min(tex.width / 3, tex.height * 45 / 100))
    let dCap = min(
      dest.w / 3,
      max(4, Int32((Double(dest.h) * (Double(sCap) / Double(max(1, tex.height)))).rounded()))
    )
    let midSrcW = max(1, tex.width - sCap * 2)
    let midDstW = max(0, dest.w - dCap * 2)
    var sLeft = SDL_Rect(x: 0, y: 0, w: sCap, h: tex.height)
    var dLeft = SDL_Rect(x: dest.x, y: dest.y, w: dCap, h: dest.h)
    var sMid = SDL_Rect(x: sCap, y: 0, w: midSrcW, h: tex.height)
    var dMid = SDL_Rect(x: dest.x + dCap, y: dest.y, w: midDstW, h: dest.h)
    var sRight = SDL_Rect(x: tex.width - sCap, y: 0, w: sCap, h: tex.height)
    var dRight = SDL_Rect(x: dest.x + dest.w - dCap, y: dest.y, w: dCap, h: dest.h)
    SDL_RenderCopy(renderer, tex.pointer, &sLeft, &dLeft)
    if midDstW > 0 {
      SDL_RenderCopy(renderer, tex.pointer, &sMid, &dMid)
    }
    SDL_RenderCopy(renderer, tex.pointer, &sRight, &dRight)
  }

  private func drawNineSlice(
    _ tex: ManagedTexture,
    into dest: SDL_Rect,
    cornerDest: Int32,
    renderer: OpaquePointer
  ) {
    let sC = max(1, min(tex.width, tex.height) * 14 / 100)
    let dC = max(4, min(cornerDest, min(dest.w, dest.h) / 3))
    let sMidW = max(1, tex.width - sC * 2)
    let sMidH = max(1, tex.height - sC * 2)
    let dMidW = max(0, dest.w - dC * 2)
    let dMidH = max(0, dest.h - dC * 2)
    let sx = [0, sC, tex.width - sC]
    let sw = [sC, sMidW, sC]
    let sy = [0, sC, tex.height - sC]
    let sh = [sC, sMidH, sC]
    let dx = [dest.x, dest.x + dC, dest.x + dest.w - dC]
    let dw = [dC, dMidW, dC]
    let dy = [dest.y, dest.y + dC, dest.y + dest.h - dC]
    let dh = [dC, dMidH, dC]
    for row in 0..<3 where dh[row] > 0 {
      for col in 0..<3 where dw[col] > 0 {
        var src = SDL_Rect(x: sx[col], y: sy[row], w: sw[col], h: sh[row])
        var dst = SDL_Rect(x: dx[col], y: dy[row], w: dw[col], h: dh[row])
        SDL_RenderCopy(renderer, tex.pointer, &src, &dst)
      }
    }
  }

  private func drawButton(
    _ rect: SDL_Rect,
    title: String,
    isPrimary: Bool,
    renderer: OpaquePointer
  ) {
    let hovered = contains(rect, x: mouseX, y: mouseY)
    let scale = hovered ? 1.04 : 1.0
    let drawW = Int32((Double(rect.w) * scale).rounded())
    let drawH = Int32((Double(rect.h) * scale).rounded())
    let r = SDL_Rect(
      x: rect.x - (drawW - rect.w) / 2,
      y: rect.y - (drawH - rect.h) / 2,
      w: drawW,
      h: drawH
    )
    if let tex = isPrimary ? primaryButtonTex : secondaryButtonTex {
      let mod: Double = hovered ? 1.0 : 0.89
      let tint = isPrimary ? themePalette().primaryBtnMod : (255, 255, 255)
      SDL_SetTextureColorMod(
        tex.pointer,
        UInt8(Double(tint.0) * mod),
        UInt8(Double(tint.1) * mod),
        UInt8(Double(tint.2) * mod)
      )
      drawThreeSliceH(tex, into: r, renderer: renderer)
      SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
    } else {
      var fillR = r
      SDL_SetRenderDrawColor(
        renderer,
        isPrimary ? 210 : 48,
        isPrimary ? 105 : 36,
        isPrimary ? 28 : 68,
        240
      )
      SDL_RenderFillRect(renderer, &fillR)
    }
    drawText(
      title,
      font: fontSmall,
      x: rect.x + rect.w / 2,
      y: rect.y + rect.h / 2,
      color: SDL_Color(r: 255, g: 245, b: 225, a: 255),
      centered: true,
      vCentered: true,
      scaleMultiplier: 0.78,
      renderer: renderer
    )
  }

  private func drawDojoCard(
    _ rect: SDL_Rect,
    headerHeight: Int32,
    accent: (UInt8, UInt8, UInt8),
    renderer: OpaquePointer
  ) {
    var bg = rect
    if let panel = panelTex {
      let pm = themePalette().panelMod
      SDL_SetTextureColorMod(panel.pointer, pm.0, pm.1, pm.2)
      drawNineSlice(panel, into: rect, cornerDest: sc(46), renderer: renderer)
      SDL_SetTextureColorMod(panel.pointer, 255, 255, 255)
      return
    }
    var shadow = SDL_Rect(x: rect.x + 6, y: rect.y + 8, w: rect.w, h: rect.h)
    SDL_SetRenderDrawColor(renderer, 4, 2, 10, 145)
    SDL_RenderFillRect(renderer, &shadow)
    SDL_SetRenderDrawColor(renderer, 20, 14, 30, 242)
    SDL_RenderFillRect(renderer, &bg)
    var header = SDL_Rect(x: rect.x, y: rect.y, w: rect.w, h: headerHeight)
    SDL_SetRenderDrawColor(renderer, 34, 24, 52, 255)
    SDL_RenderFillRect(renderer, &header)
    var outer = rect
    SDL_SetRenderDrawColor(renderer, accent.0, accent.1, accent.2, 235)
    SDL_RenderDrawRect(renderer, &outer)
  }

  private func dojoRank(for score: Int) -> (title: String, nextTarget: Int) {
    switch score {
    case ..<100: return ("GRAVEYARD WISP", 100)
    case 100..<250: return ("HAUNTED APPRENTICE", 250)
    case 250..<500: return ("SHADOW REAPER", 500)
    case 500..<900: return ("PUMPKIN SLAYER", 900)
    default: return ("PHANTOM LORD", max(1_200, score))
    }
  }

  private func renderPauseOverlay(renderer: OpaquePointer) {
    var veil = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    SDL_SetRenderDrawColor(renderer, 8, 5, 16, 175)
    SDL_RenderFillRect(renderer, &veil)

    let cardW = min(sc(420), windowWidth - sc(48))
    let cardH = sc(290)
    let card = SDL_Rect(x: (windowWidth - cardW) / 2, y: (windowHeight - cardH) / 2, w: cardW, h: cardH)
    drawDojoCard(card, headerHeight: sc(52), accent: (255, 178, 58), renderer: renderer)
    drawText(
      "PAUSED",
      font: fontMedium,
      x: card.x + card.w / 2,
      y: card.y + sc(26),
      color: SDL_Color(r: 255, g: 222, b: 120, a: 255),
      centered: true,
      vCentered: true,
      renderer: renderer
    )

    let rects = pauseButtonRects()
    let items: [(SDL_Rect, String, Bool)] = [
      (rects.resume, "RESUME (P)", true),
      (rects.restart, "RESTART (R)", false),
      (rects.menu, "MAIN MENU (Q)", false),
    ]
    for (rect, label, isPrimary) in items {
      let hovered = contains(rect, x: mouseX, y: mouseY)
      if let tex = isPrimary ? primaryButtonTex : secondaryButtonTex {
        let mod: UInt8 = hovered ? 255 : 225
        SDL_SetTextureColorMod(tex.pointer, mod, mod, mod)
        drawFit(
          tex,
          centerX: rect.x + rect.w / 2,
          centerY: rect.y + rect.h / 2,
          maxWidth: rect.w,
          maxHeight: rect.h,
          angleDeg: 0,
          renderer: renderer
        )
        SDL_SetTextureColorMod(tex.pointer, 255, 255, 255)
      } else {
        var r = rect
        SDL_SetRenderDrawColor(renderer, isPrimary ? 210 : 48, isPrimary ? 105 : 36, isPrimary ? 28 : 68, 240)
        SDL_RenderFillRect(renderer, &r)
      }
      drawText(
        label,
        font: fontSmall,
        x: rect.x + rect.w / 2,
        y: rect.y + rect.h / 2,
        color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
        centered: true,
        vCentered: true,
        renderer: renderer
      )
    }
  }

  private func renderGameOver(renderer: OpaquePointer) {
    let full = SDL_Rect(x: 0, y: 0, w: windowWidth, h: windowHeight)
    if let bg = activeThemeBackdrop(fallback: gameOverBackdropTex) {
      drawCover(bg, into: full, offsetX: 0, offsetY: 0, renderer: renderer)
    }
    var shade = full
    SDL_SetRenderDrawColor(renderer, 8, 5, 16, 175)
    SDL_RenderFillRect(renderer, &shade)

    let accent: (UInt8, UInt8, UInt8)
    switch engine.mode {
    case .classic: accent = (255, 178, 58)
    case .zen: accent = (85, 228, 158)
    case .arcade: accent = (82, 216, 255)
    }

    let layout = gameOverLayout()
    let bannerY = layout.bannerY
    let headerText: String
    switch engine.endReason {
    case .bomb: headerText = "BOMB DETONATED!"
    case .ghostHit: headerText = "GHOST KNOCKED OUT!"
    case .timeUp: headerText = "TIME UP!"
    case .threeDrops, nil: headerText = "GAME OVER"
    }
    let measuredTitle = measureText(headerText, font: fontLarge)
    let cartoucheW = min(windowWidth - sc(32), max(sc(560), measuredTitle.w + sc(160)))
    let cartoucheH = max(sc(96), measuredTitle.h + sc(42))
    var cartouche = SDL_Rect(
      x: windowWidth / 2 - cartoucheW / 2,
      y: bannerY - cartoucheH / 2,
      w: cartoucheW,
      h: cartoucheH
    )
    if let banner = gameOverBannerTex {
      SDL_RenderCopy(renderer, banner.pointer, nil, &cartouche)
    } else {
      SDL_SetRenderDrawColor(renderer, 20, 12, 26, 240)
      SDL_RenderFillRect(renderer, &cartouche)
      SDL_SetRenderDrawColor(renderer, accent.0, accent.1, accent.2, 240)
      SDL_RenderDrawRect(renderer, &cartouche)
    }
    drawText(
      headerText,
      font: fontLarge,
      x: windowWidth / 2,
      y: bannerY,
      color: SDL_Color(r: 255, g: 224, b: 145, a: 255),
      centered: true,
      vCentered: true,
      renderer: renderer
    )
    if lastRunIsNewBest {
      let pop = gameOverClock < 0.35 ? 0.6 + 0.4 * (gameOverClock / 0.35) : 1.0
      let sealW = Int32((Double(sc(256)) * pop).rounded())
      let sealH = Int32((Double(sc(34)) * pop).rounded())
      var seal = SDL_Rect(
        x: windowWidth / 2 - sealW / 2,
        y: bannerY + cartoucheH / 2 + sc(2),
        w: sealW,
        h: sealH
      )
      if let sealTex = sealBannerTex {
        SDL_RenderCopy(renderer, sealTex.pointer, nil, &seal)
      } else {
        SDL_SetRenderDrawColor(renderer, 185, 118, 12, 235)
        SDL_RenderFillRect(renderer, &seal)
      }
      drawText(
        "NEW HIGH SCORE!",
        font: fontSmall,
        x: windowWidth / 2,
        y: seal.y + seal.h / 2,
        color: SDL_Color(r: 255, g: 248, b: 205, a: 255),
        centered: true,
        vCentered: true,
        renderer: renderer
      )
    }

    let leftRect = layout.leftRect
    let rightRect = layout.rightRect
    let panelTop = leftRect.y
    let colH = leftRect.h
    let leftX = leftRect.x
    let hdrH = sc(44)

    drawDojoCard(leftRect, headerHeight: hdrH, accent: accent, renderer: renderer)
    drawDojoCard(rightRect, headerHeight: hdrH, accent: accent, renderer: renderer)

    // Left Card: Final Score count-up roll, Mode, Dojo Rank bar, Sliced & Combo stats.
    let rollT = min(1.0, gameOverClock / 0.85)
    let rollEase = 1.0 - pow(1.0 - rollT, 3.0)
    let shownScore = Int((Double(engine.score) * rollEase).rounded())

    let modeLabel = LeaderboardStore.key(for: engine.mode).uppercased()
    drawText(
      "\(modeLabel) MODE",
      font: fontSmall,
      x: leftRect.x + leftRect.w / 2,
      y: leftRect.y + hdrH / 2,
      color: SDL_Color(r: accent.0, g: accent.1, b: accent.2, a: 255),
      centered: true,
      vCentered: true,
      renderer: renderer
    )
    drawText(
      "\(shownScore)",
      font: fontScoreLarge ?? fontMedium,
      x: leftRect.x + leftRect.w / 2,
      y: leftRect.y + sc(54),
      color: SDL_Color(r: 255, g: 235, b: 138, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      "FINAL SCORE",
      font: fontSmall,
      x: leftRect.x + leftRect.w / 2,
      y: leftRect.y + sc(116),
      color: SDL_Color(r: 185, g: 205, b: 235, a: 215),
      centered: true,
      renderer: renderer
    )

    // Dojo Rank & XP progress bar.
    let rank = dojoRank(for: shownScore)
    drawText(
      rank.title,
      font: fontSmall,
      x: leftRect.x + leftRect.w / 2,
      y: leftRect.y + sc(146),
      color: SDL_Color(r: 255, g: 210, b: 95, a: 255),
      centered: true,
      renderer: renderer
    )
    let barW = leftRect.w - sc(48)
    var barTrack = SDL_Rect(x: leftRect.x + sc(24), y: leftRect.y + sc(176), w: barW, h: sc(10))
    SDL_SetRenderDrawColor(renderer, 42, 32, 58, 255)
    SDL_RenderFillRect(renderer, &barTrack)
    let pct = min(1.0, max(0.06, Double(shownScore) / Double(max(1, rank.nextTarget))))
    var barFill = SDL_Rect(x: barTrack.x, y: barTrack.y, w: Int32(Double(barW) * pct), h: barTrack.h)
    SDL_SetRenderDrawColor(renderer, accent.0, accent.1, accent.2, 245)
    SDL_RenderFillRect(renderer, &barFill)

    // Clean key-value stat rows.
    drawText(
      "SLICED",
      font: fontSmall,
      x: leftRect.x + sc(24),
      y: leftRect.y + sc(204),
      color: SDL_Color(r: 175, g: 192, b: 220, a: 225),
      centered: false,
      renderer: renderer
    )
    drawText(
      "\(engine.slicedCount)",
      font: fontSmall,
      x: leftRect.x + leftRect.w - sc(44),
      y: leftRect.y + sc(204),
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      renderer: renderer
    )
    drawText(
      "BEST COMBO",
      font: fontSmall,
      x: leftRect.x + sc(24),
      y: leftRect.y + sc(236),
      color: SDL_Color(r: 175, g: 192, b: 220, a: 225),
      centered: false,
      renderer: renderer
    )
    drawText(
      "\(engine.bestCombo)X",
      font: fontSmall,
      x: leftRect.x + leftRect.w - sc(44),
      y: leftRect.y + sc(236),
      color: SDL_Color(r: 255, g: 222, b: 95, a: 255),
      centered: true,
      renderer: renderer
    )

    let reasonText: String
    switch engine.endReason {
    case .threeDrops: reasonText = "Dropped 3 Pumpkins"
    case .ghostHit: reasonText = "Ghost Lost All Lives!"
    case .bomb: reasonText = "Sliced a Cursed Bomb!"
    case .timeUp: reasonText = "Round Complete!"
    case nil: reasonText = ""
    }
    drawText(
      reasonText,
      font: fontSmall,
      x: leftRect.x + leftRect.w / 2,
      y: leftRect.y + sc(268),
      color: SDL_Color(r: 255, g: 158, b: 140, a: 240),
      centered: true,
      renderer: renderer
    )
    if !lastUnlockedStickers.isEmpty {
      let stickerBanner = "NEW STICKER: " + lastUnlockedStickers.map(\.title).joined(separator: ", ")
      drawText(
        stickerBanner,
        font: fontSmall,
        x: windowWidth / 2,
        y: layout.play.y - sc(46),
        color: SDL_Color(r: 255, g: 224, b: 105, a: 255),
        centered: true,
        scaleMultiplier: fittedScale(
          for: stickerBanner,
          font: fontSmall,
          maxWidth: windowWidth - sc(48),
          preferred: 0.78
        ),
        renderer: renderer
      )
    }
    let missionsLine = leaderboard.missionProgressLine()
    drawText(
      missionsLine,
      font: fontSmall,
      x: windowWidth / 2,
      y: layout.play.y - sc(26),
      color: SDL_Color(r: 120, g: 242, b: 205, a: 235),
      centered: true,
      scaleMultiplier: fittedScale(
        for: missionsLine,
        font: fontSmall,
        maxWidth: windowWidth - sc(48),
        preferred: 0.78
      ),
      renderer: renderer
    )

    // Right Card: Fruit Ninja Dojo Top-5 Leaderboard with Rank Medals & Columns.
    drawText(
      "\(leaderboard.dojoLabel) LEADERBOARD",
      font: fontSmall,
      x: rightRect.x + rightRect.w / 2,
      y: rightRect.y + hdrH / 2,
      color: SDL_Color(r: accent.0, g: accent.1, b: accent.2, a: 255),
      centered: true,
      vCentered: true,
      renderer: renderer
    )
    let colRankX = rightRect.x + sc(44)
    let colScoreX = rightRect.x + rightRect.w * 36 / 100
    let colSlicedX = rightRect.x + rightRect.w * 64 / 100
    let colComboX = rightRect.x + rightRect.w * 86 / 100
    drawText(
      "RANK",
      font: fontSmall,
      x: colRankX,
      y: rightRect.y + sc(54),
      color: SDL_Color(r: 145, g: 162, b: 195, a: 210),
      centered: true,
      renderer: renderer
    )
    drawText(
      "SCORE",
      font: fontSmall,
      x: colScoreX,
      y: rightRect.y + sc(54),
      color: SDL_Color(r: 145, g: 162, b: 195, a: 210),
      centered: true,
      renderer: renderer
    )
    drawText(
      "SLICED",
      font: fontSmall,
      x: colSlicedX,
      y: rightRect.y + sc(54),
      color: SDL_Color(r: 145, g: 162, b: 195, a: 210),
      centered: true,
      renderer: renderer
    )
    drawText(
      "COMBO",
      font: fontSmall,
      x: colComboX,
      y: rightRect.y + sc(54),
      color: SDL_Color(r: 145, g: 162, b: 195, a: 210),
      centered: true,
      renderer: renderer
    )

    let entries = leaderboard.entries(for: engine.mode, world: leaderboard.selectedDojoIndex)
    var highlightedCurrent = false
    for idx in 0..<5 {
      let rowTop = rightRect.y + sc(86) + Int32(idx) * sc(41)
      let rowH = sc(35)
      let isCurrent =
        idx < entries.count
        && !highlightedCurrent
        && entries[idx].score == engine.score
        && entries[idx].sliced == engine.slicedCount
        && entries[idx].combo == engine.bestCombo
      if isCurrent { highlightedCurrent = true }

      var rowRect = SDL_Rect(x: rightRect.x + sc(12), y: rowTop, w: rightRect.w - sc(24), h: rowH)
      if isCurrent {
        SDL_SetRenderDrawColor(renderer, 165, 112, 18, 120)
        SDL_RenderFillRect(renderer, &rowRect)
        SDL_SetRenderDrawColor(renderer, 255, 215, 75, 220)
        SDL_RenderDrawRect(renderer, &rowRect)
      } else if idx.isMultiple(of: 2) {
        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 14)
        SDL_RenderFillRect(renderer, &rowRect)
      }

      // Rank Medal Badge (#1 Gold, #2 Silver, #3 Bronze, #4/#5 Slate).
      let medalColor: (UInt8, UInt8, UInt8)
      switch idx {
      case 0: medalColor = (255, 205, 55)
      case 1: medalColor = (205, 218, 232)
      case 2: medalColor = (212, 132, 72)
      default: medalColor = (72, 82, 112)
      }
      SDL_SetRenderDrawColor(renderer, medalColor.0, medalColor.1, medalColor.2, 235)
      fillCircle(renderer: renderer, cx: colRankX, cy: rowTop + rowH / 2, radius: sc(13))
      drawText(
        "\(idx + 1)",
        font: fontSmall,
        x: colRankX,
        y: rowTop + rowH / 2,
        color: idx < 3
          ? SDL_Color(r: 25, g: 18, b: 10, a: 255)
          : SDL_Color(r: 235, g: 242, b: 255, a: 255),
        centered: true,
        vCentered: true,
        renderer: renderer
      )

      if idx < entries.count {
        let entry = entries[idx]
        let textCol =
          isCurrent
          ? SDL_Color(r: 255, g: 235, b: 105, a: 255)
          : SDL_Color(r: 238, g: 245, b: 255, a: 245)
        drawText(
          "\(entry.score)",
          font: fontSmall,
          x: colScoreX,
          y: rowTop + rowH / 2,
          color: textCol,
          centered: true,
          vCentered: true,
          renderer: renderer
        )
        drawText(
          "\(entry.sliced)",
          font: fontSmall,
          x: colSlicedX,
          y: rowTop + rowH / 2,
          color: textCol,
          centered: true,
          vCentered: true,
          renderer: renderer
        )
        drawText(
          "\(entry.combo)X",
          font: fontSmall,
          x: colComboX,
          y: rowTop + rowH / 2,
          color: SDL_Color(r: accent.0, g: accent.1, b: accent.2, a: 255),
          centered: true,
          vCentered: true,
          renderer: renderer
        )
      } else {
        for dashX in [colScoreX, colSlicedX, colComboX] {
          drawText(
            "—",
            font: fontSmall,
            x: dashX,
            y: rowTop + rowH / 2,
            color: SDL_Color(r: 120, g: 132, b: 158, a: 170),
            centered: true,
            vCentered: true,
            renderer: renderer
          )
        }
      }
    }

    // Authentic Theme Hero reaction beside scoreboard when horizontal margin allows.
    if leftX >= sc(128), let hero = themeHeroTexture() {
      let bob = Int32(sin(animationClock * 2.4) * 8.0)
      drawFit(
        hero,
        centerX: leftX - sc(64),
        centerY: panelTop + colH / 2 + bob,
        maxWidth: sc(108),
        maxHeight: sc(108),
        angleDeg: sin(animationClock * 1.5) * 6.0,
        renderer: renderer
      )
    }

    let rects = layout
    let playHover = contains(rects.play, x: mouseX, y: mouseY)
    if let primary = primaryButtonTex {
      let mod: UInt8 = playHover ? 255 : 230
      SDL_SetTextureColorMod(primary.pointer, mod, mod, mod)
      drawFit(
        primary,
        centerX: rects.play.x + rects.play.w / 2,
        centerY: rects.play.y + rects.play.h / 2,
        maxWidth: rects.play.w,
        maxHeight: rects.play.h,
        angleDeg: 0,
        renderer: renderer
      )
      SDL_SetTextureColorMod(primary.pointer, 255, 255, 255)
    } else {
      var p = rects.play
      SDL_SetRenderDrawColor(renderer, 220, 110, 28, 240)
      SDL_RenderFillRect(renderer, &p)
    }
    drawText(
      "PLAY AGAIN",
      font: fontSmall,
      x: rects.play.x + rects.play.w / 2,
      y: rects.play.y + rects.play.h / 2,
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      vCentered: true,
      renderer: renderer
    )

    let modesHover = contains(rects.modes, x: mouseX, y: mouseY)
    if let secondary = secondaryButtonTex {
      let mod: UInt8 = modesHover ? 255 : 225
      SDL_SetTextureColorMod(secondary.pointer, mod, mod, mod)
      drawFit(
        secondary,
        centerX: rects.modes.x + rects.modes.w / 2,
        centerY: rects.modes.y + rects.modes.h / 2,
        maxWidth: rects.modes.w,
        maxHeight: rects.modes.h,
        angleDeg: 0,
        renderer: renderer
      )
      SDL_SetTextureColorMod(secondary.pointer, 255, 255, 255)
    } else {
      var m = rects.modes
      SDL_SetRenderDrawColor(renderer, 52, 38, 72, 240)
      SDL_RenderFillRect(renderer, &m)
    }
    drawText(
      "MAIN MENU",
      font: fontSmall,
      x: rects.modes.x + rects.modes.w / 2,
      y: rects.modes.y + rects.modes.h / 2,
      color: SDL_Color(r: 255, g: 255, b: 255, a: 255),
      centered: true,
      vCentered: true,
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

  /// Renders the Ectoplasm Sword pivoted around its grip inside the Ghost's outstretched hand.
  private func drawSwordInGhostHand(
    gx: Int32,
    gy: Int32,
    gSize: Int32,
    ghostTiltDeg: Double,
    swingDeg: Double,
    alpha: UInt8,
    renderer: OpaquePointer
  ) {
    guard let ecto = ectoplasmBladeTex else { return }
    let rad = ghostTiltDeg * .pi / 180.0
    let dx0 = Double(gSize) * 0.41
    let dy0 = Double(gSize) * -0.18
    let handX = gx + Int32((dx0 * cos(rad) - dy0 * sin(rad)).rounded())
    let handY = gy + Int32((dx0 * sin(rad) + dy0 * cos(rad)).rounded())
    let swordSize = max(16, Int32((Double(gSize) * 1.15).rounded()))
    let pivotX = Int32((Double(swordSize) * 0.26).rounded())
    let pivotY = Int32((Double(swordSize) * 0.74).rounded())
    let totalAngle = ghostTiltDeg * 1.25 + swingDeg
    var dst = SDL_Rect(x: handX - pivotX, y: handY - pivotY, w: swordSize, h: swordSize)
    var pivot = SDL_Point(x: pivotX, y: pivotY)
    SDL_SetTextureAlphaMod(ecto.pointer, alpha)
    SDL_RenderCopyEx(
      renderer,
      ecto.pointer,
      nil,
      &dst,
      totalAngle,
      &pivot,
      SDL_FLIP_NONE
    )
    SDL_SetTextureAlphaMod(ecto.pointer, 255)
    if let hand = ghostHandTex {
      let handSize = max(18, Int32((Double(gSize) * 0.42).rounded()))
      var handDst = SDL_Rect(
        x: handX - handSize / 2,
        y: handY - handSize / 2,
        w: handSize,
        h: handSize
      )
      SDL_SetTextureAlphaMod(hand.pointer, alpha)
      SDL_RenderCopyEx(
        renderer,
        hand.pointer,
        nil,
        &handDst,
        totalAngle,
        nil,
        SDL_FLIP_NONE
      )
      SDL_SetTextureAlphaMod(hand.pointer, 255)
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

  private func fittedScale(
    for text: String,
    font: OpaquePointer?,
    maxWidth: Int32,
    preferred: Double
  ) -> Double {
    let m = measureText(text, font: font)
    guard m.w > 0, maxWidth > 0 else { return preferred }
    return min(preferred, Double(maxWidth) / Double(m.w))
  }

  private func measureText(_ text: String, font: OpaquePointer?) -> (w: Int32, h: Int32) {
    guard let font, !text.isEmpty else { return (0, 0) }
    var rawW: Int32 = 0
    var rawH: Int32 = 0
    TTF_SizeUTF8(font, text, &rawW, &rawH)
    let scale = uiScale() / 1.75
    return (
      max(1, Int32((Double(rawW) * scale).rounded())),
      max(1, Int32((Double(rawH) * scale).rounded()))
    )
  }

  private func drawText(
    _ text: String,
    font: OpaquePointer?,
    x: Int32,
    y: Int32,
    color: SDL_Color,
    centered: Bool,
    vCentered: Bool = false,
    scaleMultiplier: Double = 1.0,
    renderer: OpaquePointer
  ) {
    guard let font, !text.isEmpty,
      let surface = TTF_RenderUTF8_Blended(font, text, color)
    else { return }
    defer { SDL_FreeSurface(surface) }
    guard let texture = SDL_CreateTextureFromSurface(renderer, surface) else { return }
    defer { SDL_DestroyTexture(texture) }
    let scale = (uiScale() / 1.75) * scaleMultiplier
    let w = max(1, Int32((Double(surface.pointee.w) * scale).rounded()))
    let h = max(1, Int32((Double(surface.pointee.h) * scale).rounded()))
    var dst = SDL_Rect(
      x: centered ? x - w / 2 : x,
      y: vCentered ? y - h / 2 : y,
      w: w,
      h: h
    )
    SDL_RenderCopy(renderer, texture, nil, &dst)
  }

  private func playSFX(_ chunk: UnsafeMutablePointer<Mix_Chunk>?, at position: Vector2? = nil) {
    guard audioReady, let chunk else { return }
    let channel = Mix_PlayChannel(-1, chunk, 0)
    guard channel >= 0 else { return }
    if let pos = position {
      let pan = min(1.0, max(-1.0, (pos.x - 0.5) * 1.85))
      let left = UInt8(min(255, max(28, Int((1.0 - max(0.0, pan)) * 255.0))))
      let right = UInt8(min(255, max(28, Int((1.0 + min(0.0, pan)) * 255.0))))
      Mix_SetPanning(channel, left, right)
      let dist = UInt8(min(90, Int(abs(pos.y - 0.5) * 60.0)))
      Mix_SetDistance(channel, dist)
    } else {
      Mix_SetPanning(channel, 255, 255)
      Mix_SetDistance(channel, 0)
    }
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

exit(PumkinRaidLinuxApp().run())
