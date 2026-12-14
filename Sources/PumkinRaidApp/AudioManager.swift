import AVFoundation
import OSLog

@MainActor
final class AudioManager {
  static let shared = AudioManager()
  static let maximumEffectVoices = 12

  private let logger = Logger(subsystem: "com.sebastienrousseau.PumkinRaidApp", category: "Audio")
  private var musicPlayer: AVAudioPlayer?
  private var effectPlayers: [AVAudioPlayer] = []
  private var effectData: [String: Data] = [:]
  private var variationCounter = 0
  private var currentIntensity = -1
  private var isFrenzyActive = false

  private init() {
    configureSession()
    preloadEffects(["bow_wah", "creaking_door", "ding", "explode", "female_scream", "slice"])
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

  /// Plays a pitch-scaled chime as combos climb (pentatonic-inspired steps).
  func playComboChime(combo: Int, enabled: Bool) {
    let scaleRates: [Float] = [1.0, 1.12, 1.25, 1.33, 1.5, 1.68]
    let index = min(scaleRates.count - 1, max(0, combo - 1))
    play("ding", enabled: enabled, rateOverride: scaleRates[index])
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
  }

  func play(_ name: String, enabled: Bool, rateOverride: Float? = nil) {
    guard enabled else { return }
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

  private func preloadEffects(_ names: [String]) {
    for name in names {
      guard let url = resourceURL(name: name, extensions: ["wav", "aifc"]),
        let data = try? Data(contentsOf: url)
      else { continue }
      effectData[name] = data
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
        try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try session.setActive(true)
      } catch {
        logger.error(
          "Could not configure audio session: \(error.localizedDescription, privacy: .public)")
      }
    #endif
  }
}
