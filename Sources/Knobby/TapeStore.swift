import Foundation
import KnobbyCore

/// Remembers each app's tape and mix between launches.
struct TapeStore {
    private static let tapesKey = "tapes"
    private static let mixesKey = "mixes"
    let defaults: UserDefaults

    func load() -> TapeDeck {
        let tapes = defaults.dictionary(forKey: Self.tapesKey) as? [String: String] ?? [:]
        let mixes = defaults.dictionary(forKey: Self.mixesKey) as? [String: [Int]] ?? [:]
        return TapeDeck(
            tapes: tapes.compactMapValues(Tape.init(rawValue:)),
            mixes: mixes.compactMapValues { levels in
                levels.count == 3 ? Tone(bass: levels[0], middle: levels[1], treble: levels[2]) : nil
            }
        )
    }

    func save(_ deck: TapeDeck) {
        defaults.set(deck.tapes.mapValues(\.rawValue), forKey: Self.tapesKey)
        defaults.set(deck.mixes.mapValues { [$0.bass, $0.middle, $0.treble] }, forKey: Self.mixesKey)
    }
}
