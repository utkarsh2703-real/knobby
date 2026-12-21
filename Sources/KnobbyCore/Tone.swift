/// How much bass, middle and treble to add or take away, in decibels.
public struct Tone: Equatable, Hashable, Sendable {
    public static let range = -12...12
    public static let normal = Tone(bass: 0, middle: 0, treble: 0)

    public var bass: Int { didSet { bass = Self.clamp(bass) } }
    public var middle: Int { didSet { middle = Self.clamp(middle) } }
    public var treble: Int { didSet { treble = Self.clamp(treble) } }

    public init(bass: Int, middle: Int, treble: Int) {
        self.bass = Self.clamp(bass)
        self.middle = Self.clamp(middle)
        self.treble = Self.clamp(treble)
    }

    private static func clamp(_ level: Int) -> Int {
        min(max(level, range.lowerBound), range.upperBound)
    }
}
