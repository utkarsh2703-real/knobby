import KnobbyAudio
import KnobbyCore
import Observation

/// The one object views talk to. Joins the volume rules, the audio engine and storage.
@MainActor @Observable
final class MixerModel {
    private(set) var mixer: Mixer
    /// The sound each app plays with.
    private(set) var deck: TapeDeck
    /// True when macOS appears to be blocking audio access, so volumes can't work.
    private(set) var isAudioBlocked = false

    @ObservationIgnored private let engine: AudioEngine
    @ObservationIgnored private let store: VolumeStore
    @ObservationIgnored private let tapeStore: TapeStore

    init(engine: AudioEngine, store: VolumeStore, tapeStore: TapeStore) {
        self.engine = engine
        self.store = store
        self.tapeStore = tapeStore
        deck = tapeStore.load()
        mixer = Mixer(savedVolumes: store.load())
    }

    func start() {
        engine.onAppsChanged = { [weak self] apps in self?.change { $0.setPlaying(apps) } }
        engine.onMacVolumeChanged = { [weak self] volume in self?.followMac(volume) }
        engine.onBlockedChanged = { [weak self] in self?.isAudioBlocked = $0 }
        engine.setTones(deck.tones)
        engine.start()
    }

    func stop() { engine.stop() }

    func select(_ id: String) { change { $0.select(id) } }
    func setVolume(_ percent: Int, for id: String) { change { $0.setVolume(Volume(percent), for: id) } }
    func toggleMute(_ id: String) { change { $0.toggleMute(id) } }
    func toggleSelectedMute() {
        guard let id = mixer.selected?.id else { return }
        toggleMute(id)
    }
    func adjustSelectedVolume(by delta: Int) {
        guard let selected = mixer.selected else { return }
        setVolume(selected.volume.percent + delta, for: selected.id)
    }
    func toggleCallMode() { change { $0.toggleCallMode() } }

    func play(_ tape: Tape, for id: String) { changeDeck { $0.play(tape, for: id) } }
    func setMix(_ tone: Tone, for id: String) { changeDeck { $0.setMix(tone, for: id) } }

    private func changeDeck(_ edit: (inout TapeDeck) -> Void) {
        var next = deck
        edit(&next)
        guard next != deck else { return }
        deck = next
        tapeStore.save(next)
        engine.setTones(next.tones)
    }

    /// Only updates the screen. Sending the value back to macOS could fight with the volume keys.
    private func followMac(_ volume: MacVolume?) {
        guard volume != mixer.mac else { return }
        mixer.setMac(volume)
    }

    /// Every change made in Knobby goes through here, so the sound and the saved volumes always match the screen.
    private func change(_ edit: (inout Mixer) -> Void) {
        var next = mixer
        edit(&next)
        guard next != mixer else { return }
        if next.savedVolumes != mixer.savedVolumes { store.save(next.savedVolumes) }
        if let mac = next.mac, mac != mixer.mac { engine.setMacVolume(mac) }
        mixer = next
        engine.setVolumes(next.appVolumes)
    }
}
