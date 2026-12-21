/// An app that is currently playing sound.
public struct PlayingApp: Equatable, Sendable, Identifiable {
    /// Bundle identifier, such as "com.hnc.Discord".
    public let id: String
    public let name: String
    /// True when the app is part of a call.
    public let isOnCall: Bool

    public init(id: String, name: String, isOnCall: Bool) {
        self.id = id
        self.name = name
        self.isOnCall = isOnCall
    }
}
