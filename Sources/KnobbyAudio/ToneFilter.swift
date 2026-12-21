import Foundation
import KnobbyCore

/// Bass, middle and treble controls for stereo sound.
/// Runs on the real-time audio thread, so everything is stored inline and nothing is allocated.
struct ToneFilter {
    /// The most a level moves per block of sound, in decibels. Bigger steps would be heard as clicks.
    private static let step: Float = 1
    private static let bassFrequency = 150.0
    private static let middleFrequency = 1200.0
    private static let trebleFrequency = 5000.0

    /// Bass, middle and treble as they sound now, on their way to the wanted tone.
    private(set) var levels = SIMD3<Float>.zero
    private var sampleRate = 0.0
    private var bass = Band()
    private var middle = Band()
    private var treble = Band()

    /// When false the sound can skip the filter and stay exactly as it was.
    var isActive: Bool { levels != .zero }

    /// Call once before each block of sound.
    mutating func prepare(target: SIMD3<Float>, sampleRate: Double) {
        // Keep the last valid rate if a device reports zero, negative or non-finite.
        let rate = sampleRate.isFinite && sampleRate > 0 ? sampleRate : self.sampleRate
        guard rate > 0 else { return }
        guard target != levels || rate != self.sampleRate else { return }
        let change = (target - levels).clamped(lowerBound: .init(repeating: -Self.step), upperBound: .init(repeating: Self.step))
        if !isActive {
            // Leftovers from the last time the filter ran would be heard as a click.
            bass.clear()
            middle.clear()
            treble.clear()
        }
        levels += change
        self.sampleRate = rate
        bass.setLowShelf(Self.bassFrequency, decibels: Double(levels.x), sampleRate: rate)
        middle.setPeak(Self.middleFrequency, decibels: Double(levels.y), sampleRate: rate)
        treble.setHighShelf(Self.trebleFrequency, decibels: Double(levels.z), sampleRate: rate)
    }

    /// `channel` is 0 for left and 1 for right.
    mutating func process(_ sample: Float, channel: Int) -> Float {
        treble.process(middle.process(bass.process(sample, channel), channel), channel)
    }

    /// How much to turn the sound down so the raised parts still fit without distorting.
    static func headroom(for levels: SIMD3<Float>) -> Float {
        pow(10, -max(levels.max(), 0) / 20)
    }
}

/// One standard second-order filter, using the well-known "Audio EQ Cookbook" formulas.
private struct Band {
    private var b0: Float = 1, b1: Float = 0, b2: Float = 0, a1: Float = 0, a2: Float = 0
    /// What each channel carries over to its next sample.
    private var first = SIMD2<Float>.zero, second = SIMD2<Float>.zero

    mutating func clear() {
        first = .zero
        second = .zero
    }

    mutating func process(_ x: Float, _ channel: Int) -> Float {
        let y = b0 * x + first[channel]
        let nextFirst = b1 * x - a1 * y + second[channel]
        let nextSecond = b2 * x - a2 * y
        // Reset only this channel if a bad sample overflows the filter, so sound resumes cleanly.
        guard y.isFinite, nextFirst.isFinite, nextSecond.isFinite else {
            first[channel] = 0
            second[channel] = 0
            return 0
        }
        // Vanishingly small leftovers after silence are very slow for the processor.
        first[channel] = abs(nextFirst) < 1e-20 ? 0 : nextFirst
        second[channel] = abs(nextSecond) < 1e-20 ? 0 : nextSecond
        return y
    }

    mutating func setPeak(_ frequency: Double, decibels: Double, sampleRate: Double) {
        let (a, c, alpha) = Self.shape(frequency, decibels, sampleRate, width: 0.6)
        set(b0: 1 + alpha * a, b1: -2 * c, b2: 1 - alpha * a, a0: 1 + alpha / a, a1: -2 * c, a2: 1 - alpha / a)
    }

    mutating func setLowShelf(_ frequency: Double, decibels: Double, sampleRate: Double) {
        let (a, c, alpha) = Self.shape(frequency, decibels, sampleRate, width: 0.707)
        let k = 2 * a.squareRoot() * alpha
        set(
            b0: a * ((a + 1) - (a - 1) * c + k), b1: 2 * a * ((a - 1) - (a + 1) * c), b2: a * ((a + 1) - (a - 1) * c - k),
            a0: (a + 1) + (a - 1) * c + k, a1: -2 * ((a - 1) + (a + 1) * c), a2: (a + 1) + (a - 1) * c - k
        )
    }

    mutating func setHighShelf(_ frequency: Double, decibels: Double, sampleRate: Double) {
        let (a, c, alpha) = Self.shape(frequency, decibels, sampleRate, width: 0.707)
        let k = 2 * a.squareRoot() * alpha
        set(
            b0: a * ((a + 1) + (a - 1) * c + k), b1: -2 * a * ((a - 1) + (a + 1) * c), b2: a * ((a + 1) + (a - 1) * c - k),
            a0: (a + 1) - (a - 1) * c + k, a1: 2 * ((a - 1) - (a + 1) * c), a2: (a + 1) - (a - 1) * c - k
        )
    }

    private static func shape(
        _ frequency: Double, _ decibels: Double, _ sampleRate: Double, width: Double
    ) -> (a: Double, c: Double, alpha: Double) {
        // Headsets on a call can run at low rates, where the treble would not fit.
        let angle = 2 * Double.pi * min(frequency, sampleRate * 0.4) / sampleRate
        return (pow(10, decibels / 40), cos(angle), sin(angle) / (2 * width))
    }

    private mutating func set(b0: Double, b1: Double, b2: Double, a0: Double, a1: Double, a2: Double) {
        self.b0 = Float(b0 / a0)
        self.b1 = Float(b1 / a0)
        self.b2 = Float(b2 / a0)
        self.a1 = Float(a1 / a0)
        self.a2 = Float(a2 / a0)
    }
}
