/// A cassette on the shelf. Each one gives an app a different sound.
/// The raw values are saved on disk, so they must not change.
public enum Tape: String, CaseIterable, Sendable {
    case normal, bass, voice, bright, night, mine

    public var name: String {
        switch self {
        case .normal: "Normal"
        case .bass: "Bass"
        case .voice: "Voice"
        case .bright: "Bright"
        case .night: "Night"
        case .mine: "My Mix"
        }
    }

    /// Nil for the user's own mix, which is different for every app.
    var preset: Tone? {
        switch self {
        case .normal: .normal
        case .bass: Tone(bass: 7, middle: -1, treble: 1)
        case .voice: Tone(bass: -6, middle: 5, treble: 2)
        case .bright: Tone(bass: -2, middle: 0, treble: 6)
        // Bass travels through walls, so it goes down the most.
        case .night: Tone(bass: -8, middle: 2, treble: -3)
        case .mine: nil
        }
    }
}

/// Remembers which tape each app plays through, and the user's own mix for each app.
public struct TapeDeck: Equatable, Sendable {
    /// Apps on the Normal tape are not stored.
    public private(set) var tapes: [String: Tape]
    public private(set) var mixes: [String: Tone]

    public init(tapes: [String: Tape] = [:], mixes: [String: Tone] = [:]) {
        self.tapes = tapes
        self.mixes = mixes
    }

    public func tape(for id: String) -> Tape { tapes[id] ?? .normal }

    public func tone(for id: String) -> Tone {
        tape(for: id).preset ?? mixes[id] ?? .normal
    }

    /// Only the apps whose sound is changed.
    public var tones: [String: Tone] {
        Dictionary(uniqueKeysWithValues: tapes.keys.map { ($0, tone(for: $0)) }).filter { $0.value != .normal }
    }

    public mutating func play(_ tape: Tape, for id: String) {
        // A first mix starts from the tape that was playing, so a preset can be adjusted.
        if tape == .mine, mixes[id] == nil { mixes[id] = tone(for: id) }
        tapes[id] = tape == .normal ? nil : tape
    }

    public mutating func setMix(_ tone: Tone, for id: String) {
        mixes[id] = tone
        tapes[id] = .mine
    }
}
