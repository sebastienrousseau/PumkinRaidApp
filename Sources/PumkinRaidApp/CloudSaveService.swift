import Foundation

/// Minimal key-value backing store abstraction so cloud sync logic can be tested deterministically.
protocol CloudKeyValueBacking: AnyObject {
  func data(forKey aKey: String) -> Data?
  func set(_ aData: Data?, forKey aKey: String)
  @discardableResult func synchronize() -> Bool
}

#if os(iOS) || os(macOS) || os(tvOS)
  extension NSUbiquitousKeyValueStore: CloudKeyValueBacking {}
#endif

/// Apple-native cloud save adapter backed by `NSUbiquitousKeyValueStore` with
/// conflict-free merge semantics for `ArcadeLoadout`.
final class CloudSaveService: Sendable {
  static let shared = CloudSaveService()
  static let loadoutKey = "PumkinRaidApp.cloud.arcadeLoadout.v1"

  private init() {}

  func sync(local: ArcadeLoadout) -> ArcadeLoadout {
    #if os(iOS) || os(macOS) || os(tvOS)
      return sync(local: local, using: NSUbiquitousKeyValueStore.default)
    #else
      return local
    #endif
  }

  func sync(local: ArcadeLoadout, using store: any CloudKeyValueBacking) -> ArcadeLoadout {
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
  }
}
