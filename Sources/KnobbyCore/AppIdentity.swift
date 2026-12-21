/// Works out which app a sound-playing process belongs to.
/// Browsers and chat apps play sound from helper processes, not from the app itself.
public enum AppIdentity {
    /// System processes that play sound for an app, by executable name.
    private static let systemHelpers = [
        "avconferenced": "com.apple.FaceTime",
        "com.apple.WebKit.GPU": "com.apple.Safari",
    ]

    /// Chat and meeting apps. They count as calls even if they release the microphone while muted.
    private static let callApps: Set<String> = [
        "com.apple.FaceTime",
        "com.hnc.Discord",
        "com.microsoft.teams2",
        "us.zoom.xos",
        "net.whatsapp.WhatsApp",
        "com.cisco.webexmeetingsapp",
    ]

    /// Dictation apps. They use the microphone and play sounds, but nobody is on a call.
    private static let dictationApps: Set<String> = ["com.electron.wispr-flow"]

    /// The bundle identifier of the app behind a system process, if there is one.
    public static func owner(ofSystemExecutable path: String) -> String? {
        path.split(separator: "/").last.flatMap { systemHelpers[String($0)] }
    }

    /// The outermost ".app" in a path, so "Chrome.app/…/Helper.app/…" gives "Chrome.app".
    public static func enclosingApp(ofExecutable path: String) -> String? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        guard let index = parts.firstIndex(where: { $0.hasSuffix(".app") }) else { return nil }
        return parts[...index].joined(separator: "/")
    }

    /// An app using the microphone while playing sound is on a call, which also covers calls in a browser.
    public static func isOnCall(id: String, usesMicrophone: Bool) -> Bool {
        (usesMicrophone && !dictationApps.contains(id)) || callApps.contains(id)
    }
}
