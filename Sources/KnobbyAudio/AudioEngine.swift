import KnobbyCore

/// Interface only for now; the audio work replaces this file.
@MainActor
public final class AudioEngine {
    public var onAppsChanged: ([PlayingApp]) -> Void = { _ in }
    public var onBlockedChanged: (Bool) -> Void = { _ in }
    public init() {}
    public func start() {}
    public func stop() {}
    public func setVolumes(_ volumes: [String: Volume]) {}
}
