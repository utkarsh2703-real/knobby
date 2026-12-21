/// The Mac's own volume, which applies on top of every app's volume.
public struct MacVolume: Equatable, Sendable {
    public static let maximum = 100

    public let percent: Int
    public let isMuted: Bool

    public init(percent: Int, isMuted: Bool) {
        self.percent = min(max(percent, 0), Self.maximum)
        self.isMuted = isMuted
    }
}
