import CoreAudio
import Foundation
import KnobbyCore
import Testing
@testable import KnobbyAudio

/// Runs the renderer on plain arrays laid out the way Core Audio would.
/// Each inner array is one buffer; `channels` gives its channel count.
private func render(
    _ renderer: GainRenderer,
    input: [(channels: Int, samples: [Float])],
    outputChannels: [Int],
    frames: Int
) -> [[Float]] {
    let inputList = AudioBufferList.allocate(maximumBuffers: max(input.count, 1))
    let outputList = AudioBufferList.allocate(maximumBuffers: outputChannels.count)
    inputList.count = input.count
    defer {
        inputList.forEach { $0.mData?.deallocate() }
        outputList.forEach { $0.mData?.deallocate() }
        free(inputList.unsafeMutablePointer)
        free(outputList.unsafeMutablePointer)
    }

    func buffer(channels: Int, samples: [Float]) -> AudioBuffer {
        let data = UnsafeMutablePointer<Float>.allocate(capacity: samples.count)
        data.initialize(from: samples, count: samples.count)
        return AudioBuffer(
            mNumberChannels: UInt32(channels),
            mDataByteSize: UInt32(samples.count * MemoryLayout<Float>.size),
            mData: data
        )
    }
    for (index, item) in input.enumerated() {
        inputList[index] = buffer(channels: item.channels, samples: item.samples)
    }
    for (index, channels) in outputChannels.enumerated() {
        // Filled with junk, to prove unused channels are cleared.
        outputList[index] = buffer(channels: channels, samples: Array(repeating: 9, count: frames * channels))
    }

    renderer.render(input: inputList.unsafePointer, output: outputList.unsafeMutablePointer)
    return outputList.map { buffer in
        Array(UnsafeBufferPointer(
            start: buffer.mData?.assumingMemoryBound(to: Float.self),
            count: Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
        ))
    }
}

@Suite struct GainRendererTests {
    @Test func fullVolumeCopiesTheSoundExactly() {
        let samples: [Float] = [0.1, -0.2, 0.3, -0.4]
        let result = render(GainRenderer(gain: 1), input: [(2, samples)], outputChannels: [2], frames: 2)
        #expect(result == [samples])
    }

    @Test func gainSettlesOnTheTargetWithoutAJump() {
        let frames = 4800
        let input = [Float](repeating: 0.5, count: frames * 2)
        let result = render(GainRenderer(gain: 0.25), input: [(2, input)], outputChannels: [2], frames: frames)[0]
        #expect(abs(result[0] - 0.5) < 0.01)
        #expect(abs(result[frames * 2 - 1] - 0.125) < 0.001)
        #expect(zip(result, result.dropFirst(2)).allSatisfy { abs($0 - $1) < 0.01 })
    }

    @Test func muteReachesSilence() {
        let input = [Float](repeating: 1, count: 9600)
        let renderer = GainRenderer(gain: 0)
        _ = render(renderer, input: [(2, input)], outputChannels: [2], frames: 4800)
        let settled = render(renderer, input: [(2, input)], outputChannels: [2], frames: 4800)[0]
        #expect(settled.allSatisfy { $0 == 0 })
    }

    @Test func boostNeverExceedsFullScale() {
        let input = [Float](repeating: 1, count: 9600)
        let result = render(GainRenderer(gain: 2.25), input: [(2, input)], outputChannels: [2], frames: 4800)[0]
        #expect(result.allSatisfy { $0 <= 1 })
        #expect(result[9599] > 0.9)
    }

    @Test func limiterIsSmoothAndSymmetric() {
        #expect(GainRenderer.limit(0.8) == 0.8)
        #expect(GainRenderer.limit(0.801) > 0.8)
        #expect(GainRenderer.limit(-3) == -GainRenderer.limit(3))
        #expect(GainRenderer.limit(3) > GainRenderer.limit(2))
    }

    @Test func separateOutputBuffersGetLeftAndRight() {
        let result = render(
            GainRenderer(gain: 1), input: [(2, [0.1, 0.2, 0.1, 0.2])], outputChannels: [1, 1], frames: 2
        )
        #expect(result == [[0.1, 0.1], [0.2, 0.2]])
    }

    @Test func extraOutputChannelsAreSilent() {
        let result = render(GainRenderer(gain: 1), input: [(2, [0.1, 0.2])], outputChannels: [4], frames: 1)
        #expect(result == [[0.1, 0.2, 0, 0]])
    }

    @Test func onlyTheTapIsPlayedNotOtherInputs() {
        let microphone: (Int, [Float]) = (1, [0.7])
        let result = render(
            GainRenderer(gain: 1), input: [microphone, (2, [0.1, 0.2])], outputChannels: [2], frames: 1
        )
        #expect(result == [[0.1, 0.2]])
    }

    @Test func missingInputGivesSilence() {
        #expect(render(GainRenderer(gain: 1), input: [], outputChannels: [2], frames: 1) == [[0, 0]])
    }

    @Test func noticesWhetherSoundArrived() {
        let renderer = GainRenderer(gain: 0)
        _ = render(renderer, input: [(2, [0, 0])], outputChannels: [2], frames: 1)
        #expect(!renderer.hasHeardSound)
        _ = render(renderer, input: [(2, [0, 0.1])], outputChannels: [2], frames: 1)
        #expect(renderer.hasHeardSound)
    }

    @Test func limiterReturnsFiniteSamplesInRangeForEveryExtremeValue() {
        let extremes: [Float] = [
            .nan, .signalingNaN, .infinity, -.infinity,
            .greatestFiniteMagnitude, -.greatestFiniteMagnitude, 1e38, -1e38,
        ]
        for value in extremes {
            let limited = GainRenderer.limit(value)
            #expect(limited.isFinite)
            #expect((-1...1).contains(limited))
        }
        #expect(GainRenderer.limit(.nan) == 0)
        #expect(GainRenderer.limit(.infinity) == 1)
        #expect(GainRenderer.limit(-.infinity) == -1)
    }

    @Test func recoversOnBothChannelsAfterABadSample() {
        let frames = 480
        let sampleRate = 48_000.0
        func sineBlock(startingAt offset: Int) -> [Float] {
            var samples = [Float](repeating: 0, count: frames * 2)
            for frame in 0..<frames {
                let value = Float(sin(2 * .pi * 440 * Double(offset + frame) / sampleRate)) * 0.25
                samples[frame * 2] = value
                samples[frame * 2 + 1] = value
            }
            return samples
        }

        for bad in [Float.nan, .infinity, -.infinity, 1e38] {
            let renderer = GainRenderer(gain: 0.5)
            renderer.setTone(Tone(bass: 12, middle: 6, treble: 12))
            var offset = 0
            for _ in 0..<20 {
                _ = render(renderer, input: [(2, sineBlock(startingAt: offset))], outputChannels: [2], frames: frames)
                offset += frames
            }

            var poisoned = sineBlock(startingAt: offset)
            poisoned[0] = bad
            poisoned[1] = bad
            let during = render(renderer, input: [(2, poisoned)], outputChannels: [2], frames: frames)[0]
            offset += frames
            #expect(during.allSatisfy { $0.isFinite && (-1...1).contains($0) })

            var lastBlock: [Float] = []
            for _ in 0..<25 {
                lastBlock = render(renderer, input: [(2, sineBlock(startingAt: offset))], outputChannels: [2], frames: frames)[0]
                offset += frames
                #expect(lastBlock.allSatisfy { $0.isFinite && (-1...1).contains($0) })
            }
            let leftPeak = stride(from: 0, to: lastBlock.count, by: 2).map { abs(lastBlock[$0]) }.max() ?? 0
            let rightPeak = stride(from: 1, to: lastBlock.count, by: 2).map { abs(lastBlock[$0]) }.max() ?? 0
            #expect(leftPeak > 0.01)
            #expect(rightPeak > 0.01)
        }
    }

    @Test func switchingBoostedAndNormalNeverSurges() {
        let frames = 480
        let sampleRate = 48_000.0
        let halfVolume = Volume(50).gain
        let margin = Float(pow(10, 0.5 / 20))
        let tones: [(from: Tone, to: Tone)] = [
            (Tone(bass: 12, middle: 0, treble: 0), .normal),
            (Tone(bass: 0, middle: 0, treble: 12), .normal),
            (Tone(bass: 12, middle: 0, treble: 12), .normal),
            (.normal, Tone(bass: 12, middle: 0, treble: 0)),
            (.normal, Tone(bass: 0, middle: 0, treble: 12)),
            (.normal, Tone(bass: 12, middle: 0, treble: 12)),
        ]

        for frequency in [100.0, 80.0, 8_000.0] {
            for (from, to) in tones {
                let renderer = GainRenderer(gain: halfVolume, startingAt: halfVolume)
                renderer.setTone(from)
                var offset = 0

                func nextBlock() -> [Float] {
                    var samples = [Float](repeating: 0, count: frames * 2)
                    for frame in 0..<frames {
                        let value = Float(sin(2 * .pi * frequency * Double(offset + frame) / sampleRate)) * 0.5
                        samples[frame * 2] = value
                        samples[frame * 2 + 1] = value
                    }
                    offset += frames
                    return render(renderer, input: [(2, samples)], outputChannels: [2], frames: frames)[0]
                }

                var beforePeak: Float = 0
                for block in 0..<60 {
                    let out = nextBlock()
                    if block >= 50 { beforePeak = max(beforePeak, out.map(abs).max() ?? 0) }
                }

                renderer.setTone(to)
                var transitionPeak: Float = 0
                var afterPeak: Float = 0
                for block in 0..<60 {
                    let out = nextBlock()
                    let blockPeak = out.map(abs).max() ?? 0
                    transitionPeak = max(transitionPeak, blockPeak)
                    if block >= 50 { afterPeak = max(afterPeak, blockPeak) }
                }

                let allowed = max(beforePeak, afterPeak) * margin
                #expect(transitionPeak <= allowed)
            }
        }
    }
}
