/// One app as shown in the list.
public struct Channel: Equatable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let isOnCall: Bool
    /// What the listener hears now, after mute and Call Mode.
    public let volume: Volume
    public let isMuted: Bool
}

/// Every volume decision Knobby makes. Holds no audio or UI code.
public struct Mixer: Equatable, Sendable {
    /// Volumes to remember between launches, by app. Apps left at 100% are not stored.
    public private(set) var savedVolumes: [String: Int]
    public private(set) var isCallModeOn = false

    private var apps: [PlayingApp] = []
    private var selection: String?
    private var muted: Set<String> = []
    /// Changes made during a call. Dropped when the call ends, so the usual volumes return.
    private var callVolumes: [String: Volume] = [:]

    public init(savedVolumes: [String: Int] = [:]) {
        self.savedVolumes = savedVolumes
    }

    // MARK: Reading

    public var channels: [Channel] {
        apps.map { app in
            let isMuted = muted.contains(app.id)
            return Channel(
                id: app.id,
                name: app.name,
                isOnCall: app.isOnCall,
                volume: isMuted ? Volume(0) : unmutedVolume(of: app),
                isMuted: isMuted
            )
        }
    }

    public var selected: Channel? {
        channels.first { $0.id == selection }
    }

    /// Call Mode only changes volumes while someone is actually on a call.
    public var isCallActive: Bool {
        isCallModeOn && apps.contains(where: \.isOnCall)
    }

    // MARK: Changing

    /// Replaces the list of playing apps. Apps already listed keep their place, so rows do not jump.
    public mutating func setPlaying(_ playing: [PlayingApp]) {
        let known = apps.compactMap { old in playing.first { $0.id == old.id } }
        let new = playing.filter { app in !apps.contains { $0.id == app.id } }
        apps = known + new

        if !apps.contains(where: { $0.id == selection }) {
            selection = apps.first?.id
        }
        endCallIfOver()
    }

    public mutating func select(_ id: String) {
        guard apps.contains(where: { $0.id == id }) else { return }
        selection = id
    }

    /// Setting a volume also unmutes, as moving a slider does everywhere else on the Mac.
    public mutating func setVolume(_ volume: Volume, for id: String) {
        guard apps.contains(where: { $0.id == id }) else { return }
        muted.remove(id)
        if isCallActive {
            callVolumes[id] = volume
        } else {
            savedVolumes[id] = volume == .unchanged ? nil : volume.percent
        }
    }

    public mutating func toggleMute(_ id: String) {
        guard apps.contains(where: { $0.id == id }) else { return }
        if muted.remove(id) == nil { muted.insert(id) }
    }

    public mutating func toggleCallMode() {
        isCallModeOn.toggle()
        endCallIfOver()
    }

    // MARK: Private

    private func unmutedVolume(of app: PlayingApp) -> Volume {
        let usual = savedVolumes[app.id].map { Volume($0) } ?? .unchanged
        guard isCallActive else { return usual }
        return callVolumes[app.id] ?? CallMode.volume(usual: usual, isOnCall: app.isOnCall)
    }

    private mutating func endCallIfOver() {
        if !isCallActive { callVolumes = [:] }
    }
}
