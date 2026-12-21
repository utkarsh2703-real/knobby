import Testing
@testable import KnobbyCore

@Suite struct VolumeTests {
    @Test func staysInRange() {
        #expect(Volume(-5).percent == 0)
        #expect(Volume(900).percent == 150)
    }

    @Test func gainIsSilentAtZeroAndExactAt100() {
        #expect(Volume(0).gain == 0)
        #expect(Volume(100).gain == 1)
        #expect(Volume(50).gain == 0.25)
        #expect(Volume(150).gain == 2.25)
    }
}

@Suite struct AppIdentityTests {
    @Test(arguments: [
        ("/Applications/Google Chrome.app/Contents/Frameworks/X.framework/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper",
         "/Applications/Google Chrome.app"),
        ("/Applications/Firefox.app/Contents/MacOS/firefox", "/Applications/Firefox.app"),
    ])
    func helpersBelongToTheOutermostApp(path: String, app: String) {
        #expect(AppIdentity.enclosingApp(ofExecutable: path) == app)
    }

    @Test func systemHelpersMapToTheirApp() {
        #expect(AppIdentity.owner(ofSystemExecutable: "/usr/libexec/avconferenced") == "com.apple.FaceTime")
        #expect(AppIdentity.owner(ofSystemExecutable: "/usr/sbin/systemsoundserverd") == nil)
        #expect(AppIdentity.enclosingApp(ofExecutable: "/usr/libexec/avconferenced") == nil)
    }

    @Test func microphoneOrChatAppMeansCall() {
        #expect(AppIdentity.isOnCall(id: "com.google.Chrome", usesMicrophone: true))
        #expect(!AppIdentity.isOnCall(id: "com.google.Chrome", usesMicrophone: false))
        #expect(AppIdentity.isOnCall(id: "com.hnc.Discord", usesMicrophone: false))
    }

    @Test func dictationIsNotACall() {
        #expect(!AppIdentity.isOnCall(id: "com.electron.wispr-flow", usesMicrophone: true))
    }
}

@Suite struct PastimeTests {
    @Test func dependsOnTheAppAndACallComesFirst() {
        #expect(Pastime(appID: "com.spotify.client", isOnCall: false) == .music)
        #expect(Pastime(appID: "company.thebrowser.dia", isOnCall: false) == .video)
        #expect(Pastime(appID: "company.thebrowser.dia", isOnCall: true) == .call)
        #expect(Pastime(appID: "com.example.game", isOnCall: false) == .other)
        #expect([Pastime.music, .call, .other, .video].max() == .call)
        #expect([Pastime.music, .video].max() == .video)
    }
}

@Suite struct LingeringAppsTests {
    private let chrome = PlayingApp(id: "chrome", name: "Chrome", isOnCall: false)

    @Test func quietAppsStayBrieflyThenLeave() {
        var apps = LingeringApps()
        #expect(apps.update(playing: [chrome], now: 0) == [chrome])
        #expect(!apps.hasQuietApps(playing: [chrome]))
        #expect(apps.update(playing: [], now: 9.9) == [chrome])
        #expect(apps.hasQuietApps(playing: []))
        #expect(apps.update(playing: [], now: 10) == [])
        #expect(!apps.hasQuietApps(playing: []))
    }

    @Test func playingAgainRestartsTheWait() {
        var apps = LingeringApps()
        _ = apps.update(playing: [chrome], now: 0)
        _ = apps.update(playing: [chrome], now: 8)
        #expect(apps.update(playing: [], now: 17) == [chrome])
    }
}
