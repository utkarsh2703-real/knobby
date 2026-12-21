import CoreGraphics
import Foundation

/// The ghost flying up to the glass and knocking on it, to ask for less volume.
/// It happens once each time the sound gets too loud.
struct Knock: Equatable, Sendable {
    static let spot = CGPoint(x: 164, y: 238)
    static let scale = 1.7
    static let duration = 4.2
    /// A pause first, so it doesn't interrupt someone who is still turning the knob.
    private static let delay = 0.5
    /// Three knocks, then a moment to look at you.
    private static let roundLength = 1.5
    private static let knockLength = 0.32

    private enum Stage { case ready, waiting, knocking, done }
    private var stage = Stage.ready
    private var elapsed = 0.0

    /// 0 when away, 1 when it is at the glass.
    private(set) var presence = 0.0
    /// 0 with the fist pulled back, 1 when it touches the glass.
    private(set) var fist = 0.0

    var isKnocking: Bool { stage == .knocking }

    /// `isBusy` is true while the ghost has a bar to pull.
    mutating func step(isTooLoud: Bool, isBusy: Bool, dt: Double, smoothing: Double) {
        elapsed += dt
        switch stage {
        case _ where !isTooLoud: enter(.ready)
        case .ready: enter(.waiting)
        case .waiting where isBusy: elapsed = 0
        case .waiting where elapsed >= Self.delay: enter(.knocking)
        // Being answered counts, even if the volume is still high.
        case .knocking where isBusy || elapsed >= Self.duration: enter(.done)
        default: break
        }

        let goal = isKnocking ? 1.0 : 0
        presence += (goal - presence) * smoothing
        if abs(goal - presence) < 0.005 { presence = goal }

        let time = elapsed.truncatingRemainder(dividingBy: Self.roundLength)
        fist = isKnocking && time < Self.knockLength * 3 ? pow(sin(time / Self.knockLength * .pi), 2) : 0
    }

    private mutating func enter(_ next: Stage) {
        guard next != stage else { return }
        stage = next
        elapsed = 0
    }
}
