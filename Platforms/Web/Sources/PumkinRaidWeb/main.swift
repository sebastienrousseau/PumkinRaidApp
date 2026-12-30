import Foundation
import SwiftCoreGames
import JavaScriptEventLoop
import JavaScriptKit
import SwiftCore

private func markStartup(_ phase: String) {
  JSObject.global.document.documentElement.object?.dataset.object?.swiftPhase = .string(phase)
}

markStartup("executor")
JavaScriptEventLoop.installGlobalExecutor()
markStartup("game-construction")

private struct TrailPoint {
  var x: Double
  var y: Double
  var life: Double
}

private struct Particle {
  var x: Double
  var y: Double
  var vx: Double
  var vy: Double
  var size: Double
  var color: String
  var life: Double
  var maxLife: Double
}

private struct FloatingText {
  var x: Double
  var y: Double
  var text: String
  var color: String
  var scale: Double
  var life: Double
  var maxLife: Double
}

private struct Shockwave {
  var x: Double
  var y: Double
  var radius: Double
  var maxRadius: Double
  var color: String
  var life: Double
}

private final class BrowserGame {
  private let window = JSObject.global
  private let document = JSObject.global.document
  private let canvas: JSObject
  private let context: JSObject
  private var simulation: GameSimulation
  private var fruitEngine = SliceEngine(seed: 0, mode: .classic, world: .pumpkinRaid)
  private var activeWorld: GameWorldTheme = .pumpkinRaid
  private var kidModeEnabled = false
  private var currentMode = GameMode.classicRaid
  private var inputRouter = SemanticInputRouter()
  private var pointerIsActive = false
  private var lastPointerPosition: Vector2?
  private var lastTimestamp = 0.0
  private var accumulator = 0.0
  private var running = false
  private var frameClosure: JSClosure?
  private var eventClosures: [JSClosure] = []

  // Juicy visual effects state
  private var sliceTrail: [TrailPoint] = []
  private var particles: [Particle] = []
  private var popups: [FloatingText] = []
  private var shockwaves: [Shockwave] = []
  private var screenShake = 0.0
  private var damageFlash = 0.0
  private var lastKnownPositions: [Int: Vector2] = [:]
  private var vfxRNG = SwiftCore.SeededRandomNumberGenerator(seed: 0x5055_4D4B_494E_4658)

  init?() {
    markStartup("simulation")
    let initialSimulation = GameSimulation(seed: 0)
    markStartup("dom")
    guard
      let canvas = document.getElementById("game").object,
      let context = canvas.getContext!("2d").object
    else { return nil }
    self.canvas = canvas
    self.context = context
    self.simulation = initialSimulation
    markStartup("input")
    installInput()
    markStartup("mode-buttons")
    installModeButtons()
    markStartup("resize")
    resize()
    updateBestScore()
    markStartup("ready")
  }

  private func installModeButtons() {
    let buttons: [(String, GameMode)] = [
      ("play", .classicRaid),
      ("moon", .moonRush),
      ("zen", .spiritZen),
      ("daily", .dailyHaunt),
      ("boss", .bossRaid),
    ]
    for (identifier, mode) in buttons {
      guard let button = document.getElementById(identifier).object else { continue }
      let closure = JSClosure { [weak self] _ in
        self?.start(mode: mode)
        return .undefined
      }
      _ = button.addEventListener!("click", closure)
      eventClosures.append(closure)
    }
  }

  private func installInput() {
    let keyDown = JSClosure { [weak self] arguments in
      guard let self, let event = arguments.first?.object else { return .undefined }
      let key = (event.key.string ?? "").lowercased()
      self.setKey(key, pressed: true, isRepeat: event.repeat.boolean == true)
      if ["arrowleft", "arrowright", "arrowup", "arrowdown", " "].contains(key) {
        _ = event.preventDefault!()
      }
      return .undefined
    }
    let keyUp = JSClosure { [weak self] arguments in
      guard let self, let event = arguments.first?.object else { return .undefined }
      self.setKey((event.key.string ?? "").lowercased(), pressed: false, isRepeat: false)
      return .undefined
    }
    let pointerDown = JSClosure { [weak self] arguments in
      guard let self, self.running, let event = arguments.first?.object else { return .undefined }
      let point = self.normalizedPointer(event)
      self.pointerIsActive = true
      self.lastPointerPosition = point
      self.sliceTrail.append(TrailPoint(x: point.x, y: point.y, life: 0.24))
      self.inputRouter.beginPointer(
        at: point,
        timestamp: (event.timeStamp.number ?? 0) / 1_000,
        controlsGhost: true
      )
      _ = event.preventDefault!()
      return .undefined
    }
    let pointerMove = JSClosure { [weak self] arguments in
      guard let self, self.pointerIsActive, let event = arguments.first?.object else {
        return .undefined
      }
      let point = self.normalizedPointer(event)
      self.sliceTrail.append(TrailPoint(x: point.x, y: point.y, life: 0.24))
      if self.sliceTrail.count > 26 {
        self.sliceTrail.removeFirst(self.sliceTrail.count - 26)
      }
      if let previous = self.lastPointerPosition {
        let dx = point.x - previous.x
        let dy = point.y - previous.y
        if (dx * dx + dy * dy) >= 0.0004 {
          self.inputRouter.enqueue(.slice(from: previous, to: point))
          if !self.simulation.state.isPaused, !self.fruitEngine.isGameOver {
            let cw = max(1.0, self.canvas.width.number ?? 1280.0)
            let ch = max(1.0, self.canvas.height.number ?? 720.0)
            let sliceEvents = self.fruitEngine.slice(
              from: previous,
              to: point,
              isFreshFlick: true,
              aspectRatio: cw / ch
            )
            for event in sliceEvents {
              switch event {
              case .sliced:
                self.playSeasonalAudio(base: "slice")
              case .combo:
                self.playSeasonalAudio(base: "ding")
              default:
                break
              }
            }
          }
        }
      }
      self.lastPointerPosition = point
      self.inputRouter.movePointer(to: point)
      _ = event.preventDefault!()
      return .undefined
    }
    let pointerUp = JSClosure { [weak self] arguments in
      guard let self, self.pointerIsActive, let event = arguments.first?.object else {
        return .undefined
      }
      let end = self.normalizedPointer(event)
      self.inputRouter.endPointer(at: end, timestamp: (event.timeStamp.number ?? 0) / 1_000)
      self.pointerIsActive = false
      self.lastPointerPosition = nil
      _ = event.preventDefault!()
      return .undefined
    }
    let resizeClosure = JSClosure { [weak self] _ in
      self?.resize()
      return .undefined
    }
    let blur = JSClosure { [weak self] _ in
      self?.inputRouter.cancelAll()
      self?.pointerIsActive = false
      self?.lastPointerPosition = nil
      if self?.running == true, self?.simulation.state.isPaused == false {
        self?.inputRouter.enqueue(.pause)
      }
      return .undefined
    }
    _ = window.addEventListener!("keydown", keyDown)
    _ = window.addEventListener!("keyup", keyUp)
    _ = canvas.addEventListener!("pointerdown", pointerDown)
    _ = canvas.addEventListener!("pointermove", pointerMove)
    _ = window.addEventListener!("pointerup", pointerUp)
    _ = window.addEventListener!("pointercancel", pointerUp)
    _ = canvas.addEventListener!("mousedown", pointerDown)
    _ = window.addEventListener!("mousemove", pointerMove)
    _ = window.addEventListener!("mouseup", pointerUp)
    _ = window.addEventListener!("resize", resizeClosure)
    _ = window.addEventListener!("blur", blur)
    eventClosures += [keyDown, keyUp, pointerDown, pointerMove, pointerUp, resizeClosure, blur]
  }

  private func start(mode: GameMode) {
    currentMode = mode
    let seed =
      mode == .dailyHaunt
      ? dailySeed()
      : UInt64(Date.now.timeIntervalSince1970 * 1_000_000)
    simulation = GameSimulation(seed: seed, mode: mode)
    let fruitMode: ArcadeMode =
      mode == .spiritZen ? .zen : (mode == .classicRaid ? .classic : .arcade)
    fruitEngine = SliceEngine(
      seed: seed,
      mode: fruitMode,
      world: activeWorld,
      kidMode: kidModeEnabled
    )
    inputRouter.cancelAll()
    pointerIsActive = false
    lastPointerPosition = nil
    sliceTrail.removeAll()
    particles.removeAll()
    popups.removeAll()
    shockwaves.removeAll()
    lastKnownPositions.removeAll()
    screenShake = 0
    damageFlash = 0
    lastTimestamp = 0
    accumulator = 0
    running = true
    _ = document.getElementById("menu").object?.classList.add("hidden")
    _ = document.getElementById("music").object?.play?()
    scheduleFrame()
  }

  private func scheduleFrame() {
    if frameClosure == nil {
      frameClosure = JSClosure { [weak self] arguments in
        self?.tick(timestamp: arguments.first?.number ?? 0)
        return .undefined
      }
    }
    if let closure = frameClosure {
      _ = window.requestAnimationFrame?(closure)
    }
  }

  private func tick(timestamp: Double) {
    guard running else { return }
    let frameDelta = lastTimestamp == 0 ? 0 : min(0.1, (timestamp - lastTimestamp) / 1_000)
    lastTimestamp = timestamp
    accumulator += frameDelta
    let fixedDelta = 1 / Double(simulation.configuration.ticksPerSecond)
    var steps = 0
    while accumulator >= fixedDelta, steps < 6 {
      for pumpkin in simulation.state.pumpkins {
        lastKnownPositions[pumpkin.id] = pumpkin.position
      }
      let events = simulation.step(inputRouter.nextFrame())
      if !simulation.state.isPaused, !fruitEngine.isGameOver {
        _ = fruitEngine.step(deltaTime: fixedDelta, ghostPosition: simulation.state.ghost.position)
      }
      handleEvents(events)
      accumulator -= fixedDelta
      steps += 1
    }
    updateEffects(delta: frameDelta)
    render()
    updateHUD()
    if simulation.state.isGameOver {
      running = false
      saveBestScore(simulation.state.session.score)
      _ = document.getElementById("music").object?.pause?()
      _ = document.getElementById("menu").object?.classList.remove("hidden")
      document.getElementById("play").object?.innerText = .string("PLAY CLASSIC AGAIN")
    } else {
      scheduleFrame()
    }
  }

  private func handleEvents(_ events: [GameEvent]) {
    for event in events {
      switch event {
      case .destroyed(let id, let combo, let points):
        let pos = lastKnownPositions[id] ?? simulation.state.ghost.position
        spawnBurst(at: pos, color: combo >= 3 ? "#ffe16a" : "#ff8a2b", count: combo >= 3 ? 20 : 12)
        spawnPopup(
          at: pos,
          text: combo >= 2 ? "x\(combo)! +\(points)" : "+\(points)",
          color: combo >= 3 ? "#ffe16a" : "#ffffff",
          scale: combo >= 3 ? 1.35 : 1.0
        )
        screenShake = max(screenShake, combo >= 3 ? 9 : 4)
        playSliceSound(playbackRate: min(1.65, 1.0 + Double(max(0, combo - 1)) * 0.12))
      case .armoredHit(let id, _):
        let pos = lastKnownPositions[id] ?? simulation.state.ghost.position
        spawnBurst(at: pos, color: "#64e8ff", count: 10)
        spawnPopup(at: pos, text: "CRACK!", color: "#64e8ff", scale: 1.05)
        screenShake = max(screenShake, 5)
        playSliceSound(playbackRate: 0.78)
      case .cursedTriggered(let id, _):
        let pos = lastKnownPositions[id] ?? simulation.state.ghost.position
        spawnBurst(at: pos, color: "#ff2e63", count: 22)
        spawnPopup(at: pos, text: "CURSED!", color: "#ff4d7d", scale: 1.4)
        screenShake = max(screenShake, 14)
        damageFlash = 0.55
      case .damaged(_, _):
        screenShake = max(screenShake, 12)
        damageFlash = 0.45
      case .pickupCollected(_, let kind, let points):
        let pos = simulation.state.ghost.position
        let palette = ["#ffe16a", "#64e8ff", "#ff72c6"]
        let color = palette[abs(kind) % palette.count]
        spawnBurst(at: pos, color: color, count: 18)
        spawnPopup(at: pos, text: "SWEET! +\(points)", color: color, scale: 1.25)
        playSliceSound(playbackRate: 1.45)
      case .nearMiss(let id, let points):
        let pos = lastKnownPositions[id] ?? simulation.state.ghost.position
        spawnPopup(at: pos, text: "CLOSE! +\(points)", color: "#9beeff", scale: 0.95)
      case .dashed(let from, let to):
        sliceTrail.append(TrailPoint(x: from.x, y: from.y, life: 0.25))
        sliceTrail.append(TrailPoint(x: to.x, y: to.y, life: 0.28))
        spawnBurst(at: to, color: "#9beeff", count: 8)
      case .shrieked(let origin, _):
        shockwaves.append(
          Shockwave(x: origin.x, y: origin.y, radius: 0.03, maxRadius: 0.55, color: "#9beeff", life: 0.45)
        )
        screenShake = max(screenShake, 11)
        playSliceSound(playbackRate: 0.65)
      case .frenzyStarted(_):
        spawnPopup(at: Vector2(x: 0.5, y: 0.3), text: "FRENZY!", color: "#ffd07b", scale: 1.8)
        screenShake = max(screenShake, 8)
      default:
        break
      }
    }
  }

  private func playSliceSound(playbackRate: Double) {
    guard let sound = document.getElementById("slice-sound").object else { return }
    sound.currentTime = 0
    sound.playbackRate = .number(playbackRate)
    _ = sound.play?()
  }

  private func spawnBurst(at position: Vector2, color: String, count: Int) {
    for _ in 0..<count {
      let angle = vfxRNG.nextDouble() * Double.pi * 2
      let speed = 0.14 + vfxRNG.nextDouble() * 0.42
      let life = 0.28 + vfxRNG.nextDouble() * 0.35
      particles.append(
        Particle(
          x: position.x,
          y: position.y,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 0.12,
          size: 0.004 + vfxRNG.nextDouble() * 0.009,
          color: color,
          life: life,
          maxLife: life
        )
      )
    }
    if particles.count > 160 {
      particles.removeFirst(particles.count - 160)
    }
  }

  private func spawnPopup(at position: Vector2, text: String, color: String, scale: Double) {
    popups.append(
      FloatingText(
        x: position.x,
        y: position.y,
        text: text,
        color: color,
        scale: scale,
        life: 0.72,
        maxLife: 0.72
      )
    )
    if popups.count > 24 {
      popups.removeFirst(popups.count - 24)
    }
  }

  private func updateEffects(delta: Double) {
    guard delta > 0 else { return }
    screenShake = max(0, screenShake - delta * 34)
    damageFlash = max(0, damageFlash - delta * 1.8)

    sliceTrail = sliceTrail.compactMap { point in
      let next = point.life - delta
      return next > 0 ? TrailPoint(x: point.x, y: point.y, life: next) : nil
    }
    particles = particles.compactMap { particle in
      let next = particle.life - delta
      guard next > 0 else { return nil }
      return Particle(
        x: particle.x + particle.vx * delta,
        y: particle.y + particle.vy * delta,
        vx: particle.vx * 0.96,
        vy: particle.vy + 0.85 * delta,
        size: particle.size,
        color: particle.color,
        life: next,
        maxLife: particle.maxLife
      )
    }
    popups = popups.compactMap { popup in
      let next = popup.life - delta
      guard next > 0 else { return nil }
      return FloatingText(
        x: popup.x,
        y: popup.y - 0.11 * delta,
        text: popup.text,
        color: popup.color,
        scale: popup.scale,
        life: next,
        maxLife: popup.maxLife
      )
    }
    shockwaves = shockwaves.compactMap { wave in
      let next = wave.life - delta
      guard next > 0 else { return nil }
      return Shockwave(
        x: wave.x,
        y: wave.y,
        radius: wave.radius + (wave.maxRadius - wave.radius) * min(1, delta * 9),
        maxRadius: wave.maxRadius,
        color: wave.color,
        life: next
      )
    }
  }

  private func setKey(_ key: String, pressed: Bool, isRepeat: Bool) {
    switch key {
    case "arrowleft", "a": inputRouter.set(.left, pressed: pressed)
    case "arrowright", "d": inputRouter.set(.right, pressed: pressed)
    case "arrowup", "w": inputRouter.set(.up, pressed: pressed)
    case "arrowdown", "s": inputRouter.set(.down, pressed: pressed)
    case " " where !isRepeat: inputRouter.set(.dash, pressed: pressed)
    case "enter" where !isRepeat: inputRouter.set(.shriek, pressed: pressed)
    case "escape" where !isRepeat: inputRouter.set(.pause, pressed: pressed)
    default: break
    }
  }

  private func normalizedPointer(_ event: JSObject) -> Vector2 {
    let rect = canvas.getBoundingClientRect!().object!
    let width = max(1, rect.width.number ?? 1)
    let height = max(1, rect.height.number ?? 1)
    return Vector2(
      x: min(1, max(0, ((event.clientX.number ?? 0) - (rect.left.number ?? 0)) / width)),
      y: min(1, max(0, ((event.clientY.number ?? 0) - (rect.top.number ?? 0)) / height))
    )
  }

  private func resize() {
    let ratio = window.devicePixelRatio.number ?? 1
    let rect = canvas.getBoundingClientRect!().object!
    canvas.width = .number((rect.width.number ?? 640) * ratio)
    canvas.height = .number((rect.height.number ?? 960) * ratio)
    render()
  }

  private func render() {
    let width = canvas.width.number ?? 1
    let height = canvas.height.number ?? 1
    let minDim = min(width, height)
    _ = context.save!()

    if screenShake > 0.2 {
      let sx = (vfxRNG.nextDouble() - 0.5) * screenShake
      let sy = (vfxRNG.nextDouble() - 0.5) * screenShake
      _ = context.translate!(sx, sy)
    }

    _ = context.clearRect!(0, 0, width, height)
    let gradient = context.createLinearGradient!(0, 0, 0, height).object!
    _ = gradient.addColorStop!(0, "rgba(7,16,33,.28)")
    _ = gradient.addColorStop!(1, "rgba(32,6,14,.68)")
    context.fillStyle = .object(gradient)
    _ = context.fillRect!(0, 0, width, height)
    context.fillStyle = .string(modeTint(currentMode))
    _ = context.fillRect!(0, 0, width, height)

    drawShockwaves(width: width, height: height, minDim: minDim)
    drawPumpkins(width: width, height: height, minDim: minDim)
    drawPickup(width: width, height: height, minDim: minDim)
    drawSliceTrail(width: width, height: height, minDim: minDim)
    drawGhost(width: width, height: height, minDim: minDim)
    drawParticles(width: width, height: height, minDim: minDim)
    drawPopups(width: width, height: height, minDim: minDim)

    if damageFlash > 0.01 {
      context.fillStyle = .string("rgba(255,46,99,\(damageFlash * 0.45))")
      _ = context.fillRect!(0, 0, width, height)
    }

    _ = context.restore!()
  }

  private func drawPumpkins(width: Double, height: Double, minDim: Double) {
    let pulse = 0.5 + 0.5 * sin(Double(simulation.state.tick) * 0.16)
    for pumpkin in simulation.state.pumpkins {
      let x = pumpkin.position.x * width
      let y = pumpkin.position.y * height
      let radius = pumpkin.radius * minDim
      let frame = (Int(simulation.state.tick / 10 % 3) + pumpkin.id) % 3 + 1

      // Role aura ring so players instantly read Target / Armored / Cursed
      _ = context.beginPath!()
      _ = context.arc!(x, y, radius * (1.08 + 0.08 * pulse), 0, Double.pi * 2)
      switch pumpkin.kind {
      case .target:
        context.fillStyle = "rgba(255,148,40,0.16)"
        _ = context.fill!()
      case .armored:
        context.fillStyle = "rgba(100,232,255,0.20)"
        _ = context.fill!()
        context.strokeStyle = "#64e8ff"
        context.lineWidth = .number(max(2, minDim * 0.005))
        _ = context.stroke!()
      case .cursed:
        context.fillStyle = "rgba(255,46,99,0.28)"
        _ = context.fill!()
        context.strokeStyle = "#ff2e63"
        context.lineWidth = .number(max(2.5, minDim * 0.006))
        _ = context.stroke!()
      }

      drawSprite("pumpkin-sprite-\(frame)", fallback: "#ff9828", x: x, y: y, radius: radius)
    }
    for item in fruitEngine.items {
      let x = item.position.x * width
      let y = item.position.y * height
      let radius = item.radius * minDim
      _ = context.beginPath!()
      _ = context.arc!(x, y, radius, 0, Double.pi * 2)
      switch (activeWorld, item.kind) {
      case (_, .bomb):
        context.fillStyle = "rgba(255,60,96,0.82)"
      case (_, .power):
        context.fillStyle = "rgba(100,232,255,0.85)"
      case (.snowmanDodge, .target):
        context.fillStyle = "rgba(220,245,255,0.85)"
      case (.uglyDuckling, .target):
        context.fillStyle = "rgba(255,220,90,0.85)"
      case (.pumpkinRaid, .target):
        context.fillStyle = "rgba(255,152,48,0.85)"
      case (.tuxArctic, .target):
        context.fillStyle = "rgba(72,232,255,0.85)"
      }
      _ = context.fill!()
    }
  }

  private func playSeasonalAudio(base: String) {
    let suffix: String
    switch activeWorld {
    case .snowmanDodge: suffix = "-winter"
    case .uglyDuckling: suffix = "-spring"
    case .pumpkinRaid: suffix = ""
    case .tuxArctic: suffix = "-tux"
    }
    let path = "assets/\(base)\(suffix).wav"
    if let audioCtor = JSObject.global.Audio.function {
      let audio = audioCtor.new(path)
      _ = audio.play?()
    }
  }

  private func drawPickup(width: Double, height: Double, minDim: Double) {
    guard let pickup = simulation.state.pickup else { return }
    let palette: [(String, String)] = [
      ("#ffe16a", "#ff8a00"),
      ("#64e8ff", "#0ea5e9"),
      ("#ff85d0", "#db2777"),
    ]
    let (light, dark) = palette[abs(pickup.kind) % palette.count]
    let bob = sin(Double(simulation.state.tick) * 0.14) * minDim * 0.008
    let x = pickup.position.x * width
    let y = pickup.position.y * height + bob
    let r = minDim * 0.028

    _ = context.save!()
    _ = context.translate!(x, y)
    _ = context.rotate!(sin(Double(simulation.state.tick) * 0.08) * 0.22)

    // Outer halo
    _ = context.beginPath!()
    _ = context.arc!(0, 0, r * 1.65, 0, Double.pi * 2)
    context.fillStyle = "rgba(255,255,255,0.16)"
    _ = context.fill!()

    // Twisted candy wrapper tails
    context.fillStyle = .string(dark)
    _ = context.beginPath!()
    _ = context.moveTo!(-r * 0.7, 0)
    _ = context.lineTo!(-r * 1.55, -r * 0.58)
    _ = context.lineTo!(-r * 1.55, r * 0.58)
    _ = context.closePath!()
    _ = context.fill!()

    _ = context.beginPath!()
    _ = context.moveTo!(r * 0.7, 0)
    _ = context.lineTo!(r * 1.55, -r * 0.58)
    _ = context.lineTo!(r * 1.55, r * 0.58)
    _ = context.closePath!()
    _ = context.fill!()

    // Glossy candy body
    let bodyGrad = context.createRadialGradient!(-r * 0.25, -r * 0.25, r * 0.1, 0, 0, r).object!
    _ = bodyGrad.addColorStop!(0, "#ffffff")
    _ = bodyGrad.addColorStop!(0.35, light)
    _ = bodyGrad.addColorStop!(1, dark)
    context.fillStyle = .object(bodyGrad)
    _ = context.beginPath!()
    _ = context.arc!(0, 0, r * 0.85, 0, Double.pi * 2)
    _ = context.fill!()

    // Specular highlight
    context.fillStyle = "rgba(255,255,255,0.75)"
    _ = context.beginPath!()
    _ = context.arc!(-r * 0.26, -r * 0.28, r * 0.22, 0, Double.pi * 2)
    _ = context.fill!()

    _ = context.restore!()
  }

  private func drawSliceTrail(width: Double, height: Double, minDim: Double) {
    guard sliceTrail.count >= 2 else { return }
    context.lineCap = "round"
    context.lineJoin = "round"
    for index in 1..<sliceTrail.count {
      let prev = sliceTrail[index - 1]
      let curr = sliceTrail[index]
      let alpha = min(1, curr.life / 0.24)
      context.strokeStyle = .string("rgba(155,238,255,\(alpha * 0.85))")
      context.lineWidth = .number(max(2, minDim * 0.014 * alpha))
      _ = context.beginPath!()
      _ = context.moveTo!(prev.x * width, prev.y * height)
      _ = context.lineTo!(curr.x * width, curr.y * height)
      _ = context.stroke!()

      context.strokeStyle = .string("rgba(255,255,255,\(alpha))")
      context.lineWidth = .number(max(1, minDim * 0.005 * alpha))
      _ = context.stroke!()
    }
  }

  private func drawGhost(width: Double, height: Double, minDim: Double) {
    let ghost = simulation.state.ghost.position
    document.documentElement.object?.dataset.object?.ghostX = .string(String(ghost.x))
    document.documentElement.object?.dataset.object?.ghostY = .string(String(ghost.y))
    let x = ghost.x * width
    let y = ghost.y * height
    let radius = minDim * 0.048
    drawSprite("ghost-sprite", fallback: "#f4f6ff", x: x, y: y, radius: radius)
  }

  /// Draws an image centred on a point, or a plain disc while it has not loaded.
  ///
  /// An image that failed to load is `complete` too, and drawing it throws, which
  /// would end the game. Only a decoded image has a width.
  private func drawSprite(_ id: String, fallback: String, x: Double, y: Double, radius: Double) {
    if let image = document.getElementById(id).object,
      image.complete.boolean == true, (image.naturalWidth.number ?? 0) > 0
    {
      _ = context.drawImage!(image, x - radius, y - radius, radius * 2, radius * 2)
      return
    }
    context.fillStyle = .string(fallback)
    _ = context.beginPath!()
    _ = context.arc!(x, y, radius, 0, Double.pi * 2)
    _ = context.fill!()
  }

  private func drawShockwaves(width: Double, height: Double, minDim: Double) {
    for wave in shockwaves {
      let alpha = min(1, wave.life / 0.45)
      context.strokeStyle = .string("rgba(155,238,255,\(alpha * 0.75))")
      context.lineWidth = .number(max(2, minDim * 0.01 * alpha))
      _ = context.beginPath!()
      _ = context.arc!(wave.x * width, wave.y * height, wave.radius * minDim, 0, Double.pi * 2)
      _ = context.stroke!()
    }
  }

  private func drawParticles(width: Double, height: Double, minDim: Double) {
    for particle in particles {
      let alpha = min(1, particle.life / particle.maxLife)
      context.globalAlpha = .number(alpha)
      context.fillStyle = .string(particle.color)
      _ = context.beginPath!()
      _ = context.arc!(
        particle.x * width,
        particle.y * height,
        max(1.5, particle.size * minDim * alpha),
        0,
        Double.pi * 2
      )
      _ = context.fill!()
    }
    context.globalAlpha = 1
  }

  private func drawPopups(width: Double, height: Double, minDim: Double) {
    context.textAlign = "center"
    for popup in popups {
      let alpha = min(1, popup.life / popup.maxLife)
      let fontSize = max(14, Int((minDim * 0.032 * popup.scale).rounded()))
      context.globalAlpha = .number(alpha)
      context.font = .string("900 \(fontSize)px ui-rounded, 'Avenir Next', system-ui, sans-serif")
      context.strokeStyle = "rgba(0,0,0,0.8)"
      context.lineWidth = 4
      _ = context.strokeText!(popup.text, popup.x * width, popup.y * height)
      context.fillStyle = .string(popup.color)
      _ = context.fillText!(popup.text, popup.x * width, popup.y * height)
    }
    context.globalAlpha = 1
  }

  private func updateHUD() {
    let session = simulation.state.session
    document.getElementById("score").object?.innerText = .string("SCORE  \(session.score)")
    document.getElementById("lives").object?.innerText = .string("LIVES  \(session.lives)")
    document.getElementById("charges").object?.innerText = .string(
      "DASH  \(session.slices)  ·  SHRIEK  \(session.booms)"
    )
    document.getElementById("mode").object?.innerText = .string(modeTitle(currentMode))
  }

  private func modeTitle(_ mode: GameMode) -> String {
    switch mode {
    case .classicRaid: "CLASSIC RAID"
    case .moonRush: "MOON RUSH"
    case .spiritZen: "SPIRIT ZEN"
    case .dailyHaunt: "DAILY HAUNT"
    case .bossRaid: "BOSS RAID"
    }
  }

  private func modeTint(_ mode: GameMode) -> String {
    switch mode {
    case .classicRaid: "rgba(0,0,0,0)"
    case .moonRush: "rgba(255,96,16,.11)"
    case .spiritZen: "rgba(40,190,240,.11)"
    case .dailyHaunt: "rgba(140,48,235,.13)"
    case .bossRaid: "rgba(210,16,32,.16)"
    }
  }

  private func dailySeed() -> UInt64 {
    UTCDay(date: Date.now).seed()
  }

  private func saveBestScore(_ score: Int) {
    guard let storage = window.localStorage.object else { return }
    let key = "pumkinRaid.best.\(currentMode.rawValue)"
    let previous = Int(storage.getItem!(key).string ?? "0") ?? 0
    _ = storage.setItem!(key, String(max(score, previous)))
    updateBestScore()
  }

  private func updateBestScore() {
    guard let storage = window.localStorage.object else { return }
    let best =
      GameMode.allCases.map {
        Int(storage.getItem!("pumkinRaid.best.\($0.rawValue)").string ?? "0") ?? 0
      }.max() ?? 0
    document.getElementById("best").object?.innerText = .string(String(best))
  }
}

private let game = BrowserGame()
