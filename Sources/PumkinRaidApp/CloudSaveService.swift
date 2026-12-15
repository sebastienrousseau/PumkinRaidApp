import Foundation

/// Apple-native cloud save adapter backed by `NSUbiquitousKeyValueStore` with
/// conflict-free merge semantics for `ArcadeLoadout`.
final class CloudSaveService: Sendable {
  static let shared = CloudSaveService()
  static let loadoutKey = "PumkinRaidApp.cloud.arcadeLoadout.v1"

  private init() {}

  func sync(local: ArcadeLoadout) -> ArcadeLoadout {
    #if os(iOS) || os(macOS) || os(tvOS)
      let store = NSUbiquitousKeyValueStore.default
      store.synchronize()
      let merged: ArcadeLoadout
      if let remoteData = store.data(forKey: Self.loadoutKey),
        let remote = VersionedSave<ArcadeLoadout>.decode(remoteData)
      {
        merged = ArcadeLoadout.merge(local: local, remote: remote)
      } else {
        merged = local
      }
      if let encoded = VersionedSave<ArcadeLoadout>.encode(merged) {
        store.set(encoded, forKey: Self.loadoutKey)
      }
      return merged
    #else
      return local
    #endif
  }
}
