/// Keeps an app listed for a few seconds after it goes quiet,
/// so a paused video does not vanish while you reach for its volume.
public struct LingeringApps: Sendable {
    public static let lingerSeconds = 10.0

    private var lastHeard: [(app: PlayingApp, time: Double)] = []

    public init() {}

    /// Records who is playing at `now` and returns everyone who should be listed.
    public mutating func update(playing: [PlayingApp], now: Double) -> [PlayingApp] {
        for app in playing {
            if let index = lastHeard.firstIndex(where: { $0.app.id == app.id }) {
                lastHeard[index] = (app, now)
            } else {
                lastHeard.append((app, now))
            }
        }
        lastHeard.removeAll { now - $0.time >= Self.lingerSeconds }
        return lastHeard.map(\.app)
    }

    /// True while a quiet app is still listed, meaning `update` must be called again later.
    public func hasQuietApps(playing: [PlayingApp]) -> Bool {
        lastHeard.contains { entry in !playing.contains { $0.id == entry.app.id } }
    }
}
