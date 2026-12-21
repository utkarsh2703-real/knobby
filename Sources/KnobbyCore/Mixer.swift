/// One row in the list: the Mac itself, or an app.
public struct Channel: Equatable, Sendable, Identifiable {
    public enum Kind: Sendable { case mac, app }

    public let kind: Kind
    public let id: String
    public let name: String
    public let isOnCall: Bool
    /// What the listener hears now, after mute and Call Mode.
    public let volume: Volume
    public let isMuted: Bool

    /// The Mac's volume can't be boosted.
    public var maximum: Int { kind == .mac ? MacVolume.maximum : Volume.range.upperBound }
}

/// Every volume decision Knobby makes. Holds no audio or UI code.
public struct Mixer: Equatable, Sendable {
    /// The Mac's row. Not a bundle identifier, so it can't clash with an app.
    public static let macID = "mac"

    /// Volumes to remember between launches, by app. Apps left at 100% are not stored.
    public private(set) var savedVolumes: [String: Int]
    public private(set) var isCallModeOn = false
    /// Nil when the output has no volume of its own, as with many monitors.
    public private(set) var mac: MacVolume?

    private var apps: [PlayingApp] = []
    /// The row the user picked. Without one, the first app is selected.
    private var selection: String?
    private var muted: Set<String> = []
    /// Changes made during a call. Dropped when the call ends, so the usual volumes return.
    private var callVolumes: [String: Volume] = [:]

    public init(savedVolumes: [String: Int] = [:]) {
        self.savedVolumes = savedVolumes
    }

    // MARK: Reading

    /// The Mac first, then every app.
    public var channels: [Channel] {
        let macChannel = mac.map { mac in
            Channel(
                kind: .mac,
                id: Self.macID,
                name: "Mac",
                isOnCall: false,
                volume: Volume(mac.isMuted ? 0 : mac.percent),
                isMuted: mac.isMuted
            )
        }
        return (macChannel.map { [$0] } ?? []) + appChannels
    }

    /// What each app should sound like, before the Mac's own volume.
    public var appVolumes: [String: Volume] {
        Dictionary(uniqueKeysWithValues: appChannels.map { ($0.id, $0.volume) })
    }

    private var appChannels: [Channel] {
        apps.map { app in
            let isMuted = muted.contains(app.id)
            return Channel(
                kind: .app,
                id: app.id,
                name: app.name,
                isOnCall: app.isOnCall,
                volume: isMuted ? Volume(0) : unmutedVolume(of: app),
                isMuted: isMuted
            )
        }
    }

    public var selected: Channel? {
        let channels = channels
        return channels.first { $0.id == selection } ?? channels.first { $0.kind == .app } ?? channels.first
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
        if !isListed(selection) { selection = nil }
        endCallIfOver()
    }

    /// Follows the Mac's volume when it changes outside Knobby, such as with the volume keys.
    public mutating func setMac(_ volume: MacVolume?) {
        mac = volume
        if !isListed(selection) { selection = nil }
    }

    public mutating func select(_ id: String) {
        guard isListed(id) else { return }
        selection = id
    }

    /// Setting a volume also unmutes, as moving a slider does everywhere else on the Mac.
    public mutating func setVolume(_ volume: Volume, for id: String) {
        guard isListed(id) else { return }
        if id == Self.macID {
            mac = MacVolume(percent: volume.percent, isMuted: false)
            return
        }
        muted.remove(id)
        if isCallActive {
            callVolumes[id] = volume
        } else {
            savedVolumes[id] = volume == .unchanged ? nil : volume.percent
        }
    }

    public mutating func toggleMute(_ id: String) {
        guard isListed(id) else { return }
        if id == Self.macID {
            mac = mac.map { MacVolume(percent: $0.percent, isMuted: !$0.isMuted) }
            return
        }
        if muted.remove(id) == nil { muted.insert(id) }
    }

    public mutating func toggleCallMode() {
        isCallModeOn.toggle()
        endCallIfOver()
    }

    // MARK: Private

    private func isListed(_ id: String?) -> Bool {
        id == Self.macID ? mac != nil : apps.contains { $0.id == id }
    }

    private func unmutedVolume(of app: PlayingApp) -> Volume {
        let usual = savedVolumes[app.id].map { Volume($0) } ?? .unchanged
        guard isCallActive else { return usual }
        return callVolumes[app.id] ?? CallMode.volume(usual: usual, isOnCall: app.isOnCall)
    }

    private mutating func endCallIfOver() {
        if !isCallActive { callVolumes = [:] }
    }
}
