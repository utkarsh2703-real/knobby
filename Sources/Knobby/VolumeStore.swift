import Foundation

/// Remembers each app's volume between launches.
struct VolumeStore {
    private static let key = "volumes"
    let defaults: UserDefaults

    func load() -> [String: Int] {
        defaults.dictionary(forKey: Self.key) as? [String: Int] ?? [:]
    }

    func save(_ volumes: [String: Int]) {
        defaults.set(volumes, forKey: Self.key)
    }
}
