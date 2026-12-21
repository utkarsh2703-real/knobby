import CoreGraphics
import Foundation

/// The ghost's girlfriend, who floats in while Call Mode is on so the two can chat on the phone.
struct CallCompanion: Equatable, Sendable {
    private static let mascotSpot = CGPoint(x: 46, y: 56)
    private static let ownSpot = CGPoint(x: 122, y: 57)
    private static let togetherScale = 0.76
    /// How far above the screen she waits.
    private static let entranceHeight = 110.0
    /// Seconds each of them talks before the other answers.
    private static let turnLength = 1.7

    /// 0 when away, 1 when she has arrived.
    private(set) var presence = 0.0
    private(set) var pose = GhostPose()

    var scale: Double { Self.togetherScale * 0.94 }

    var position: CGPoint {
        CGPoint(x: Self.ownSpot.x, y: Self.ownSpot.y - (1 - presence) * Self.entranceHeight)
    }

    /// Where the mascot rests: its usual place, or shifted over to make room for her.
    func mascotHome(usual: CGPoint) -> CGPoint {
        CGPoint(
            x: usual.x + (Self.mascotSpot.x - usual.x) * presence,
            y: usual.y + (Self.mascotSpot.y - usual.y) * presence
        )
    }

    var mascotScale: Double { 1 + (Self.togetherScale - 1) * presence }

    static func isMascotTalking(at time: Double) -> Bool {
        Int(time / turnLength).isMultiple(of: 2)
    }

    /// `smoothing` is how much of the remaining distance to cover, from 0 to 1.
    mutating func step(isCallModeOn: Bool, time: Double, smoothing: Double) {
        let goal = isCallModeOn ? 1.0 : 0
        presence += (goal - presence) * smoothing
        if abs(goal - presence) < 0.005 { presence = goal }

        pose = GhostPose()
        pose.expression = .idle
        pose.isOnPhone = true
        pose.isTalking = !Self.isMascotTalking(at: time)
        // Offset, so the two do not bob in step.
        pose.animationTime = time + 0.9
    }
}
