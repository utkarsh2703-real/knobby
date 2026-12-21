import CoreAudio
import Synchronization

/// Copies an app's sound to the speakers at the chosen volume.
///
/// `render` runs on the real-time audio thread. It must never allocate, lock or wait, or the sound crackles.
final class GainRenderer: Sendable {
    /// How far the gain moves towards its target per frame. About 5 ms at 48 kHz, enough to avoid clicks.
    private static let smoothing: Float = 0.004
    /// Boosted sound above this level is rounded off instead of being cut flat.
    private static let limiterThreshold: Float = 0.8
    /// A gain this close to its target is there. Without it a mute fades forever and never reaches zero.
    private static let settled: Float = 0.0001

    private let targetBits: Atomic<UInt32>
    private let currentBits: Atomic<UInt32>
    private let heard = Atomic<Bool>(false)

    /// Starts at the app's original loudness by default, so taking over does not cause a jump.
    init(gain: Float, startingAt start: Float = 1) {
        targetBits = Atomic(gain.bitPattern)
        currentBits = Atomic(start.bitPattern)
    }

    func setGain(_ gain: Float) {
        targetBits.store(gain.bitPattern, ordering: .relaxed)
    }

    /// True once any sound has arrived. Stays false when macOS withholds audio access.
    var hasHeardSound: Bool { heard.load(ordering: .relaxed) }

    /// `input` holds the tapped sound. `output` belongs to the speakers and may have a different channel layout.
    func render(input: UnsafePointer<AudioBufferList>, output: UnsafeMutablePointer<AudioBufferList>) {
        let outputs = UnsafeMutableAudioBufferListPointer(output)
        for buffer in outputs {
            if let data = buffer.mData { memset(data, 0, Int(buffer.mDataByteSize)) }
        }

        // The tap is always the last input. Any others belong to the output device.
        let inputs = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        guard let source = inputs.last, let samples = source.mData?.assumingMemoryBound(to: Float.self),
              source.mNumberChannels > 0
        else { return }

        let channels = Int(source.mNumberChannels)
        let frames = Int(source.mDataByteSize) / (MemoryLayout<Float>.size * channels)
        let target = Float(bitPattern: targetBits.load(ordering: .relaxed))
        let start = Float(bitPattern: currentBits.load(ordering: .relaxed))
        var end = start
        var peak: Float = 0

        // The sound is stereo, so it goes to the first two output channels.
        var outputChannel = 0
        for buffer in outputs {
            let stride = Int(buffer.mNumberChannels)
            guard stride > 0, let destination = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
            let count = min(frames, Int(buffer.mDataByteSize) / (MemoryLayout<Float>.size * stride))
            for channel in 0..<stride where outputChannel < 2 {
                let sourceChannel = min(outputChannel, channels - 1)
                var gain = start
                for frame in 0..<count {
                    gain += (target - gain) * Self.smoothing
                    let sample = samples[frame * channels + sourceChannel]
                    peak = max(peak, abs(sample))
                    destination[frame * stride + channel] = Self.limit(sample * gain)
                }
                end = abs(target - gain) < Self.settled ? target : gain
                outputChannel += 1
            }
        }
        currentBits.store(end.bitPattern, ordering: .relaxed)
        if peak > 0 { heard.store(true, ordering: .relaxed) }
    }

    /// Leaves normal levels alone and eases louder ones towards 1, which is the loudest a speaker accepts.
    static func limit(_ sample: Float) -> Float {
        let size = abs(sample)
        guard size > limiterThreshold else { return sample }
        let room = 1 - limiterThreshold
        let excess = (size - limiterThreshold) / room
        let limited = limiterThreshold + room * (excess / (1 + excess))
        return sample < 0 ? -limited : limited
    }
}
