import Foundation
import KnobbyCore
import Testing
@testable import KnobbyAudio

/// Sends a steady note through the filter and returns how much louder it came out, in decibels.
private func change(_ tone: SIMD3<Float>, frequency: Double, sampleRate: Double = 48_000) -> Double {
    var filter = ToneFilter()
    var power = 0.0, count = 0.0
    var index = 0
    for block in 0..<200 {
        filter.prepare(target: tone, sampleRate: sampleRate)
        for _ in 0..<480 {
            let sample = Float(sin(2 * .pi * frequency * Double(index) / sampleRate))
            let result = filter.process(sample, channel: 0)
            // The first half gives the filter time to settle.
            if block >= 100 {
                power += Double(result * result)
                count += 1
            }
            index += 1
        }
    }
    // A full-size wave has an average power of one half.
    return 10 * log10(power / count / 0.5)
}

@Suite struct ToneFilterTests {
    @Test func eachLevelMovesItsOwnPartOfTheSound() {
        #expect(abs(change([8, 0, 0], frequency: 40) - 8) < 0.5)
        #expect(abs(change([8, 0, 0], frequency: 5000)) < 0.5)
        #expect(abs(change([0, -6, 0], frequency: 1200) + 6) < 0.5)
        #expect(abs(change([0, 0, 6], frequency: 16_000) - 6) < 0.7)
        #expect(abs(change([0, 0, 6], frequency: 100)) < 0.5)
    }

    @Test func staysStableAtHeadsetRates() {
        for rate in [8000.0, 16_000, 24_000, 96_000] {
            #expect(change([12, 12, 12], frequency: 500, sampleRate: rate) < 30)
        }
    }

    @Test func aNormalToneIsSkipped() {
        var filter = ToneFilter()
        filter.prepare(target: .zero, sampleRate: 48_000)
        #expect(!filter.isActive)
    }

    @Test func movesSmoothlyToANewToneAndBack() {
        var filter = ToneFilter()
        var last: Float = 0, biggestJump: Float = 0
        for block in 0..<100 {
            filter.prepare(target: block < 50 ? [12, 0, 0] : .zero, sampleRate: 48_000)
            for frame in 0..<480 {
                let sample = Float(sin(2 * .pi * 100 * Double(block * 480 + frame) / 48_000)) * 0.25
                let result = filter.isActive ? filter.process(sample, channel: 0) : sample
                biggestJump = max(biggestJump, abs(result - last))
                last = result
            }
        }
        // A 100 Hz note this loud moves by about 0.013 per sample by itself. A click would be far above that.
        #expect(biggestJump < 0.03)
        #expect(!filter.isActive)
    }

    @Test func raisedTonesAreTurnedDownToFit() {
        #expect(ToneFilter.headroom(for: [0, -6, 0]) == 1)
        #expect(abs(ToneFilter.headroom(for: [6, 0, 2]) - 0.501) < 0.001)
    }
}
