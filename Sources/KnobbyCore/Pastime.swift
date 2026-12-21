/// What someone is probably doing with an app that plays sound. Later cases win when several apps play.
public enum Pastime: Int, Comparable, Sendable {
    case other, music, video, call

    private static let musicApps: Set<String> = [
        "com.spotify.client",
        "com.apple.Music",
        "com.tidal.desktop",
        "com.deezer.deezer-desktop",
    ]

    /// Video players, and browsers: macOS does not say which website is playing.
    private static let videoApps: Set<String> = [
        "com.apple.TV",
        "com.apple.QuickTimePlayerX",
        "org.videolan.vlc",
        "com.colliderli.iina",
        "com.apple.Safari",
        "com.google.Chrome",
        "org.mozilla.firefox",
        "company.thebrowser.dia",
        "company.thebrowser.Browser",
        "ai.perplexity.comet",
        "com.microsoft.edgemac",
        "com.brave.Browser",
        "com.operasoftware.Opera",
        "com.vivaldi.Vivaldi",
    ]

    public init(appID: String, isOnCall: Bool) {
        if isOnCall {
            self = .call
        } else if Self.videoApps.contains(appID) {
            self = .video
        } else if Self.musicApps.contains(appID) {
            self = .music
        } else {
            self = .other
        }
    }

    public static func < (a: Pastime, b: Pastime) -> Bool { a.rawValue < b.rawValue }
}
