import CoreGraphics
import Foundation

/// The ghost's girlfriend, who floats in during calls so the two can chat on the phone.
struct CallCompanion: Equatable, Sendable {
    private static let ownSpot = CGPoint(x: 122, y: 57)
    static let scale = 0.71
    /// How far above the screen she waits.
    private static let entranceHeight = 110.0
    /// Seconds each of them talks before the other answers.
    private static let turnLength = 1.7

    /// 0 when away, 1 when she has arrived.
    private(set) var presence = 0.0
    private(set) var pose = GhostPose()

    var position: CGPoint {
        CGPoint(x: Self.ownSpot.x, y: Self.ownSpot.y - (1 - presence) * Self.entranceHeight)
    }

    static func isMascotTalking(at time: Double) -> Bool {
        Int(time / turnLength).isMultiple(of: 2)
    }

    /// `smoothing` is how much of the remaining distance to cover, from 0 to 1.
    mutating func step(isOnCall: Bool, time: Double, smoothing: Double) {
        let goal = isOnCall ? 1.0 : 0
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
