import AudioToolbox
import CoreAudio
import KnobbyCore

/// Reads and changes the Mac's own volume, the one the volume keys control.
@MainActor
final class MacVolumeControl {
    var onChange: (MacVolume?) -> Void = { _ in }

    /// The volume macOS shows in the menu bar, which works for every kind of output.
    private static let volumeSelector = kAudioHardwareServiceDeviceProperty_VirtualMainVolume

    private var device = AudioObjectID(kAudioObjectUnknown)
    private var observations: [PropertyObservation] = []

    /// Follows a new output device. Each one has its own volume.
    func follow(_ device: AudioObjectID) {
        self.device = device
        observations = [Self.volumeSelector, kAudioDevicePropertyMute].map { selector in
            device.observe(selector, scope: kAudioObjectPropertyScopeOutput) { [weak self] in self?.report() }
        }
        report()
    }

    func stop() { observations = [] }

    func set(_ volume: MacVolume) {
        // Only touch what differs, so muting does not also nudge the volume.
        guard let current = read(), current != volume else { return }
        if current.percent != volume.percent {
            device.setOutputSetting(Self.volumeSelector, to: Float(volume.percent) / 100)
        }
        if current.isMuted != volume.isMuted {
            device.setOutputSetting(kAudioDevicePropertyMute, to: UInt32(volume.isMuted ? 1 : 0))
        }
    }

    func read() -> MacVolume? {
        guard let level = device.outputSetting(Self.volumeSelector, initial: Float(0)) else { return nil }
        let isMuted = device.outputSetting(kAudioDevicePropertyMute, initial: UInt32(0)) == 1
        return MacVolume(percent: Int((level * 100).rounded()), isMuted: isMuted)
    }

    private func report() { onChange(read()) }
}
