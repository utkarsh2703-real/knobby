import Testing
@testable import KnobbyCore

private let chrome = PlayingApp(id: "chrome", name: "Chrome", isOnCall: false)
private let spotify = PlayingApp(id: "spotify", name: "Spotify", isOnCall: false)
private let discord = PlayingApp(id: "discord", name: "Discord", isOnCall: true)

private func mixer(_ apps: PlayingApp..., saved: [String: Int] = [:]) -> Mixer {
    var mixer = Mixer(savedVolumes: saved)
    mixer.setPlaying(apps)
    return mixer
}

private func percents(_ mixer: Mixer) -> [String: Int] {
    Dictionary(uniqueKeysWithValues: mixer.channels.map { ($0.id, $0.volume.percent) })
}

@Suite struct MixerTests {
    @Test func newAppsStartUnchangedAndSavedAppsKeepTheirVolume() {
        #expect(percents(mixer(chrome, spotify, saved: ["spotify": 40])) == ["chrome": 100, "spotify": 40])
    }

    @Test func eachAppHasItsOwnVolume() {
        var mixer = mixer(chrome, discord)
        mixer.setVolume(Volume(60), for: "discord")
        #expect(percents(mixer) == ["chrome": 100, "discord": 60])
    }

    @Test func selectingNeverChangesAVolume() {
        var mixer = mixer(chrome, spotify, saved: ["chrome": 70])
        let before = percents(mixer)
        mixer.select("spotify")
        #expect(mixer.selected?.id == "spotify")
        #expect(percents(mixer) == before)
    }

    @Test func unknownAppsAreIgnored() {
        var mixer = mixer(chrome)
        let before = mixer
        mixer.select("gone")
        mixer.setVolume(Volume(10), for: "gone")
        mixer.toggleMute("gone")
        #expect(mixer == before)
    }

    @Test func rowsKeepTheirPlaceAndNewAppsJoinAtTheEnd() {
        var mixer = mixer(chrome, spotify)
        mixer.setPlaying([discord, spotify, chrome])
        #expect(mixer.channels.map(\.id) == ["chrome", "spotify", "discord"])
    }

    @Test func selectionMovesOnWhenTheSelectedAppStops() {
        var mixer = mixer(chrome, spotify)
        mixer.setPlaying([spotify])
        #expect(mixer.selected?.id == "spotify")
        mixer.setPlaying([])
        #expect(mixer.selected == nil)
    }

    @Test func volumeIsRememberedWhenAnAppComesBack() {
        var mixer = mixer(chrome)
        mixer.setVolume(Volume(30), for: "chrome")
        mixer.setPlaying([])
        mixer.setPlaying([chrome])
        #expect(percents(mixer) == ["chrome": 30])
    }

    @Test func muteIsSilentAndUnmuteRestores() {
        var mixer = mixer(chrome, saved: ["chrome": 70])
        mixer.toggleMute("chrome")
        #expect(percents(mixer) == ["chrome": 0])
        mixer.toggleMute("chrome")
        #expect(percents(mixer) == ["chrome": 70])
    }

    @Test func settingAVolumeUnmutes() {
        var mixer = mixer(chrome)
        mixer.toggleMute("chrome")
        mixer.setVolume(Volume(50), for: "chrome")
        #expect(mixer.channels[0].isMuted == false)
        #expect(percents(mixer) == ["chrome": 50])
    }

    @Test func resettingTo100ForgetsTheApp() {
        var mixer = mixer(chrome, saved: ["chrome": 70])
        mixer.setVolume(.unchanged, for: "chrome")
        #expect(mixer.savedVolumes.isEmpty)
    }
}

@Suite struct CallModeTests {
    @Test func liftsTheCallAndLowersTheRest() {
        var mixer = mixer(chrome, discord, spotify, saved: ["discord": 60, "spotify": 20])
        mixer.toggleCallMode()
        #expect(percents(mixer) == ["chrome": 35, "discord": 110, "spotify": 20])
    }

    @Test func doesNothingWithoutACall() {
        var mixer = mixer(chrome)
        mixer.toggleCallMode()
        #expect(mixer.isCallModeOn)
        #expect(!mixer.isCallActive)
        #expect(percents(mixer) == ["chrome": 100])
    }

    @Test func startsWhenACallAppJoinsAndEndsWhenItLeaves() {
        var mixer = mixer(chrome, saved: ["chrome": 80])
        mixer.toggleCallMode()
        mixer.setPlaying([chrome, discord])
        #expect(percents(mixer) == ["chrome": 35, "discord": 110])
        mixer.setPlaying([chrome])
        #expect(percents(mixer) == ["chrome": 80])
    }

    @Test func changesMadeDuringACallAreTemporary() {
        var mixer = mixer(chrome, discord)
        mixer.toggleCallMode()
        mixer.setVolume(Volume(50), for: "chrome")
        #expect(percents(mixer)["chrome"] == 50)
        mixer.toggleCallMode()
        #expect(percents(mixer) == ["chrome": 100, "discord": 100])
        #expect(mixer.savedVolumes.isEmpty)
        mixer.toggleCallMode()
        #expect(percents(mixer)["chrome"] == 35)
    }

    @Test func mutedAppsStayMuted() {
        var mixer = mixer(chrome, discord)
        mixer.toggleMute("chrome")
        mixer.toggleCallMode()
        #expect(percents(mixer)["chrome"] == 0)
    }
}

@Suite struct MacVolumeTests {
    private func mixerWithMac(_ apps: PlayingApp...) -> Mixer {
        var mixer = Mixer()
        mixer.setMac(MacVolume(percent: 40, isMuted: false))
        mixer.setPlaying(apps)
        return mixer
    }

    @Test func macComesFirstButAnAppIsSelected() {
        let mixer = mixerWithMac(chrome)
        #expect(mixer.channels.map(\.id) == [Mixer.macID, "chrome"])
        #expect(mixer.selected?.id == "chrome")
        #expect(mixerWithMac().selected?.id == Mixer.macID)
    }

    @Test func macAndAppVolumesAreIndependent() {
        var mixer = mixerWithMac(chrome)
        #expect(percents(mixer) == [Mixer.macID: 40, "chrome": 100])
        mixer.setVolume(Volume(70), for: Mixer.macID)
        #expect(percents(mixer) == [Mixer.macID: 70, "chrome": 100])
        #expect(mixer.appVolumes == ["chrome": .unchanged])
        #expect(mixer.savedVolumes.isEmpty)
    }

    @Test func macCannotBeBoosted() {
        var mixer = mixerWithMac()
        mixer.setVolume(Volume(150), for: Mixer.macID)
        #expect(mixer.mac?.percent == 100)
    }

    @Test func macMutes() {
        var mixer = mixerWithMac()
        mixer.toggleMute(Mixer.macID)
        #expect(percents(mixer) == [Mixer.macID: 0])
        #expect(mixer.mac == MacVolume(percent: 40, isMuted: true))
        mixer.setVolume(Volume(30), for: Mixer.macID)
        #expect(mixer.mac == MacVolume(percent: 30, isMuted: false))
    }

    @Test func callModeLeavesTheMacAlone() {
        var mixer = mixerWithMac(chrome, discord)
        mixer.toggleCallMode()
        #expect(mixer.mac?.percent == 40)
    }

    @Test func rowDisappearsWhenTheOutputHasNoVolume() {
        var mixer = mixerWithMac(chrome)
        mixer.select(Mixer.macID)
        mixer.setMac(nil)
        #expect(mixer.channels.map(\.id) == ["chrome"])
        #expect(mixer.selected?.id == "chrome")
    }
}
