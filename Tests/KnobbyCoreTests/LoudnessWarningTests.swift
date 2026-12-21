import Testing
@testable import KnobbyCore

private func isTooLoud(mac: MacVolume?, app: Int, isPlaying: Bool = true) -> Bool {
    var mixer = Mixer(savedVolumes: ["spotify": app])
    mixer.setMac(mac)
    if isPlaying { mixer.setPlaying([PlayingApp(id: "spotify", name: "Spotify", isOnCall: false)]) }
    return mixer.isTooLoud
}

@Suite struct LoudnessWarningTests {
    @Test func countsTheMacAndTheAppTogether() {
        #expect(isTooLoud(mac: MacVolume(percent: 90, isMuted: false), app: 100))
        #expect(!isTooLoud(mac: MacVolume(percent: 89, isMuted: false), app: 100))
        #expect(isTooLoud(mac: MacVolume(percent: 60, isMuted: false), app: 150))
        #expect(!isTooLoud(mac: MacVolume(percent: 100, isMuted: false), app: 50))
    }

    @Test func silenceIsNeverTooLoud() {
        #expect(!isTooLoud(mac: MacVolume(percent: 100, isMuted: true), app: 150))
        #expect(!isTooLoud(mac: MacVolume(percent: 100, isMuted: false), app: 100, isPlaying: false))
    }

    @Test func outputsWithoutAVolumeOnlyWarnAboutBoosts() {
        #expect(!isTooLoud(mac: nil, app: 100))
        #expect(isTooLoud(mac: nil, app: 120))
    }
}
