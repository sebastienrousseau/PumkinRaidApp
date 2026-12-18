import AVFoundation
import OSLog
import SwiftCoreWave

@MainActor
final class AudioManager {
  static let shared = AudioManager()
  static let maximumEffectVoices = 12

  private let logger = Logger(subsystem: "com.sebastienrousseau.PumkinRaidApp", category: "Audio")
  private let spatialEngine = AVAudioEngine()
  private let environmentNode = AVAudioEnvironmentNode()
  private var musicPlayer: AVAudioPlayer?
  private var effectPlayers: [AVAudioPlayer] = []
  private var spatialNodes: [AVAudioPlayerNode] = []
  private var effectData: [String: Data] = [:]
  private var effectBuffers: [String: AVAudioPCMBuffer] = [:]
  private var variationCounter = 0
  private var currentIntensity = -1
  private var isFrenzyActive = false
  private var spatialReady = false

  private init() {
    configureSession()
    preloadEffects([
      "bow_wah", "creaking_door", "ding", "explode", "female_scream", "slice", "whoosh",
    ])
    configureSpatialEngine()
  }

  func startMusic(enabled: Bool) {
    guard enabled else {
      stopMusic()
      return
    }
    if let musicPlayer {
      if !musicPlayer.isPlaying { musicPlayer.play() }
      return
    }
    guard let url = resourceURL(name: "mysterious_house", extensions: ["mp3"]) else {
      logger.error("Music resource is missing")
      return
    }
    do {
      let player = try AVAudioPlayer(contentsOf: url)
      player.numberOfLoops = -1
      player.volume = 0.82
      player.enableRate = true
      player.rate = 1
      player.prepareToPlay()
      guard player.play() else {
        logger.error("Music player could not start")
        return
      }
      musicPlayer = player
    } catch {
      logger.error("Failed to load music: \(error.localizedDescription, privacy: .public)")
    }
  }

  /// Adjusts the available music bed without changing gameplay. New stems can be
  /// added later without changing scene call sites.
  func setIntensity(_ normalized: Double) {
    let bucket = min(4, max(0, Int(normalized * 4)))
    guard bucket != currentIntensity else { return }
    currentIntensity = bucket
    let amount = Float(bucket) / 4
    musicPlayer?.setVolume(0.72 + amount * 0.22, fadeDuration: 0.35)
    let baseRate: Float = isFrenzyActive ? 1.12 : (0.96 + amount * 0.08)
    musicPlayer?.rate = baseRate
  }

  /// Ramps music tempo and energy while Frenzy mode is active.
  func setFrenzy(_ active: Bool) {
    guard isFrenzyActive != active else { return }
    isFrenzyActive = active
    musicPlayer?.rate = active ? 1.12 : 1.0
    musicPlayer?.setVolume(active ? 0.96 : 0.82, fadeDuration: 0.25)
  }

  /// Plays a pitch-scaled chime as combos climb using SwiftCoreWave.PitchScale.
  func playComboChime(combo: Int, enabled: Bool, normalizedX: Double? = nil) {
    let rate = PitchScale.pentatonic.playbackRate(forStep: combo)
    play("ding", enabled: enabled, normalizedX: normalizedX, rateOverride: rate)
  }

  func stopMusic() {
    musicPlayer?.stop()
    musicPlayer = nil
    currentIntensity = -1
    isFrenzyActive = false
  }

  func stopAll() {
    stopMusic()
    for player in effectPlayers { player.stop() }
    effectPlayers.removeAll(keepingCapacity: true)
    for node in spatialNodes {
      node.stop()
      spatialEngine.detach(node)
    }
    spatialNodes.removeAll(keepingCapacity: true)
  }

  func play(
    _ name: String,
    enabled: Bool,
    normalizedX: Double? = nil,
    normalizedY: Double? = nil,
    rateOverride: Float? = nil
  ) {
    guard enabled else { return }
    if let nx = normalizedX,
      rateOverride == nil,
      playSpatial(name, normalizedX: nx, normalizedY: normalizedY ?? 0.5)
    {
      return
    }
    do {
      let player: AVAudioPlayer
      if let data = effectData[name] {
        player = try AVAudioPlayer(data: data)
      } else if let url = resourceURL(name: name, extensions: ["wav", "aifc"]) {
        player = try AVAudioPlayer(contentsOf: url)
      } else {
        logger.error("Effect resource is missing: \(name, privacy: .public)")
        return
      }
      effectPlayers.removeAll { !$0.isPlaying }
      if effectPlayers.count >= Self.maximumEffectVoices {
        effectPlayers[0].stop()
        effectPlayers.removeFirst()
      }
      variationCounter &+= 1
      player.enableRate = true
      player.rate = rateOverride ?? [0.96, 1, 1.04][variationCounter % 3]
      if let nx = normalizedX {
        let gains = StereoPanGain.constantPowerGains(normalizedX: nx)
        player.pan = min(1.0, max(-1.0, gains.right - gains.left))
      }
      player.volume = 0.94
      player.prepareToPlay()
      guard player.play() else {
        logger.error("Effect could not start: \(name, privacy: .public)")
        return
      }
      effectPlayers.append(player)
      assert(effectPlayers.count <= Self.maximumEffectVoices)
    } catch {
      logger.error(
        "Failed to load effect \(name, privacy: .public): \(error.localizedDescription, privacy: .public)"
      )
    }
  }

  private func playSpatial(_ name: String, normalizedX: Double, normalizedY: Double) -> Bool {
    guard spatialReady, let buffer = effectBuffers[name] else { return false }
    while spatialNodes.count >= Self.maximumEffectVoices {
      let oldest = spatialNodes.removeFirst()
      oldest.stop()
      spatialEngine.detach(oldest)
    }
    let node = AVAudioPlayerNode()
    let nodeID = ObjectIdentifier(node)
    node.renderingAlgorithm = .HRTFHQ
    node.position = AVAudio3DPoint(
      x: Float((normalizedX - 0.5) * 4.0),
      y: Float((0.5 - normalizedY) * 2.5),
      z: -1.2
    )
    spatialEngine.attach(node)
    spatialEngine.connect(node, to: environmentNode, format: buffer.format)
    node.scheduleBuffer(buffer, at: nil, options: []) { [weak self] in
      Task { @MainActor in
        self?.detachSpatialNode(id: nodeID)
      }
    }
    node.play()
    spatialNodes.append(node)
    return true
  }

  private func detachSpatialNode(id: ObjectIdentifier) {
    guard let idx = spatialNodes.firstIndex(where: { ObjectIdentifier($0) == id }) else { return }
    let node = spatialNodes.remove(at: idx)
    spatialEngine.detach(node)
  }

  private func configureSpatialEngine() {
    spatialEngine.attach(environmentNode)
    environmentNode.listenerPosition = AVAudio3DPoint(x: 0, y: 0, z: 0)
    spatialEngine.connect(environmentNode, to: spatialEngine.mainMixerNode, format: nil)
    do {
      try spatialEngine.start()
      spatialReady = true
    } catch {
      spatialReady = false
    }
  }

  private func preloadEffects(_ names: [String]) {
    for name in names {
      guard let url = resourceURL(name: name, extensions: ["wav", "aifc"]),
        let data = try? Data(contentsOf: url)
      else { continue }
      effectData[name] = data
      if let file = try? AVAudioFile(forReading: url),
        let buffer = AVAudioPCMBuffer(
          pcmFormat: file.processingFormat,
          frameCapacity: AVAudioFrameCount(file.length)
        )
      {
        try? file.read(into: buffer)
        effectBuffers[name] = buffer
      }
    }
  }

  private func resourceURL(name: String, extensions: [String]) -> URL? {
    for fileExtension in extensions {
      if let url = Bundle.pumkinRaidResources.url(
        forResource: name,
        withExtension: fileExtension,
        subdirectory: "Audio"
      ) ?? Bundle.pumkinRaidResources.url(forResource: name, withExtension: fileExtension) {
        return url
      }
    }
    return nil
  }

  private func configureSession() {
    #if os(iOS) || os(tvOS)
      do {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(
          .playback,
          mode: .default,
          policy: .default,
          options: [.mixWithOthers]
        )
        if #available(iOS 15.0, tvOS 15.0, *) {
          try session.setSupportsMultichannelContent(true)
        }
        try session.setActive(true)
      } catch {
        logger.error(
          "Could not configure audio session: \(error.localizedDescription, privacy: .public)")
      }
    #endif
  }
}
