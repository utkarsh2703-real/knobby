/// A volume in percent. 100 leaves the app's sound untouched; above 100 is a boost.
public struct Volume: Equatable, Hashable, Sendable {
    public static let range = 0...150
    public static let unchanged = Volume(100)

    public let percent: Int

    public init(_ percent: Int) {
        self.percent = min(max(percent, Self.range.lowerBound), Self.range.upperBound)
    }

    /// The number each audio sample is multiplied by.
    /// Squared because loudness is not linear to the ear: 50% should sound about half as loud.
    public var gain: Float {
        let fraction = Float(percent) / 100
        return fraction * fraction
    }

    public var isBoost: Bool { percent > 100 }
}
