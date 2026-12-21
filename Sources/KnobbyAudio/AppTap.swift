import AudioToolbox
import CoreAudio
import KnobbyCore

/// Takes over one app's sound and plays it back through a `GainRenderer`.
///
/// macOS silences the app's own output only while Knobby reads it (`mutedWhenTapped`),
/// so if Knobby quits or crashes the app is heard normally again.
///
/// Safe to pass between threads: nothing changes between `init` and `deinit`.
final class AppTap: @unchecked Sendable {
    enum Mode {
        /// Replaces the app's sound with a copy at this gain and tone.
        case control(gain: Float, tone: Tone)
        /// Only checks whether sound arrives. The app plays on untouched.
        case listen
    }

    let processes: [AudioObjectID]
    let renderer: GainRenderer

    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var ioProc: AudioDeviceIOProcID?

    init(processes: [AudioObjectID], outputUID: String, mode: Mode) throws {
        self.processes = processes
        let muteBehavior: CATapMuteBehavior
        switch mode {
        case .control(let gain, let tone):
            renderer = GainRenderer(gain: gain)
            renderer.setTone(tone)
            muteBehavior = .mutedWhenTapped
        case .listen:
            renderer = GainRenderer(gain: 0, startingAt: 0)
            muteBehavior = .unmuted
        }
        do {
            try start(outputUID: outputUID, muteBehavior: muteBehavior)
        } catch {
            // deinit does not run when init throws.
            tearDown()
            throw error
        }
    }

    deinit { tearDown() }

    private func start(outputUID: String, muteBehavior: CATapMuteBehavior) throws {
        let description = CATapDescription(stereoMixdownOfProcesses: processes)
        description.name = "Knobby"
        description.isPrivate = true
        description.muteBehavior = muteBehavior
        try AudioError.check(AudioHardwareCreateProcessTap(description, &tap))

        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Knobby",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            // No input channels: a headset's microphone must never be opened.
            kAudioAggregateDeviceSubDeviceListKey: [
                [kAudioSubDeviceUIDKey: outputUID, kAudioSubDeviceInputChannelsKey: 0],
            ],
            kAudioAggregateDeviceTapListKey: [
                [kAudioSubTapUIDKey: description.uuid.uuidString, kAudioSubTapDriftCompensationKey: true],
            ],
        ]
        try AudioError.check(AudioHardwareCreateAggregateDevice(settings as CFDictionary, &device))

        if let rate = device.sampleRate { renderer.setSampleRate(rate) }
        let renderer = renderer
        try AudioError.check(AudioDeviceCreateIOProcIDWithBlock(&ioProc, device, nil) { _, input, _, output, _ in
            renderer.render(input: input, output: output)
        })
        try AudioError.check(AudioDeviceStart(device, ioProc))
    }

    private func tearDown() {
        if let ioProc {
            AudioDeviceStop(device, ioProc)
            AudioDeviceDestroyIOProcID(device, ioProc)
        }
        if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device) }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
    }
}
