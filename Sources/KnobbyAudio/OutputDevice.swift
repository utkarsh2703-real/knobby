import CoreAudio

/// Watches which speakers or headphones the Mac is using.
@MainActor
final class OutputDevice {
    var onChange: () -> Void = {}

    private var defaultObservation: PropertyObservation?
    private var rateObservation: PropertyObservation?

    func start() {
        defaultObservation = AudioObjectID.system.observe(kAudioHardwarePropertyDefaultOutputDevice) { [weak self] in
            self?.observeRate()
            self?.onChange()
        }
        observeRate()
    }

    func stop() {
        defaultObservation = nil
        rateObservation = nil
    }

    /// Permanent identifier of the current device.
    func uid() throws -> String {
        try currentDevice().string(kAudioDevicePropertyDeviceUID)
    }

    /// Bluetooth headphones change sample rate when a call starts, which leaves existing taps out of step.
    private func observeRate() {
        rateObservation = try? currentDevice().observe(kAudioDevicePropertyNominalSampleRate) { [weak self] in
            self?.onChange()
        }
    }

    private func currentDevice() throws -> AudioObjectID {
        try AudioObjectID.system.number(kAudioHardwarePropertyDefaultOutputDevice)
    }
}
