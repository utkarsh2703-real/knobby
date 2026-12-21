import KnobbyAudio
import KnobbyCore
import Observation

/// The one object views talk to. Joins the volume rules, the audio engine and storage.
@MainActor @Observable
final class MixerModel {
    private(set) var mixer: Mixer
    /// True when macOS appears to be blocking audio access, so volumes can't work.
    private(set) var isAudioBlocked = false

    @ObservationIgnored private let engine: AudioEngine
    @ObservationIgnored private let store: VolumeStore

    init(engine: AudioEngine, store: VolumeStore) {
        self.engine = engine
        self.store = store
        mixer = Mixer(savedVolumes: store.load())
    }

    func start() {
        engine.onAppsChanged = { [weak self] apps in self?.change { $0.setPlaying(apps) } }
        engine.onBlockedChanged = { [weak self] in self?.isAudioBlocked = $0 }
        engine.start()
    }

    func stop() { engine.stop() }

    func select(_ id: String) { change { $0.select(id) } }
    func setVolume(_ percent: Int, for id: String) { change { $0.setVolume(Volume(percent), for: id) } }
    func toggleMute(_ id: String) { change { $0.toggleMute(id) } }
    func toggleCallMode() { change { $0.toggleCallMode() } }

    /// Every change goes through here, so the sound and the saved volumes always match the screen.
    private func change(_ edit: (inout Mixer) -> Void) {
        var next = mixer
        edit(&next)
        guard next != mixer else { return }
        if next.savedVolumes != mixer.savedVolumes { store.save(next.savedVolumes) }
        mixer = next
        engine.setVolumes(Dictionary(uniqueKeysWithValues: next.channels.map { ($0.id, $0.volume) }))
    }
}
