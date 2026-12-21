import Observation
import SwiftUI

/// Publishes the ghost's motion in separate pieces, so a frame redraws only what moved.
/// Without this every frame would redraw the whole player.
@MainActor @Observable
final class GhostStage {
    private(set) var pose = GhostPose()
    private(set) var position = GhostMotion.defaultHome
    private(set) var scale = 1.0
    private(set) var reelAngle = 0.0
    private(set) var companion = CallCompanion()
    private(set) var laptop = Laptop()
    /// True while the girlfriend or the laptop takes up space next to the ghost.
    private(set) var isSharingSpace = false
    private(set) var displayedPercents: [String: Double] = [:]

    @ObservationIgnored private var motion = GhostMotion()

    func needsAnimation(for input: GhostMotionInput) -> Bool {
        motion.needsAnimation(for: input)
    }

    func step(_ input: GhostMotionInput) {
        motion.step(input)
        pose = motion.pose
        // Assigning an equal value would still redraw, so only pass on real changes.
        if position != motion.position { position = motion.position }
        if scale != motion.scale { scale = motion.scale }
        if reelAngle != motion.reelAngle { reelAngle = motion.reelAngle }
        // Her pose keeps changing even while she is away, so skip it then.
        if motion.companion.presence > 0 || companion.presence > 0 { companion = motion.companion }
        if laptop != motion.laptop { laptop = motion.laptop }
        let isShared = companion.presence > 0 || laptop.openness > 0
        if isSharingSpace != isShared { isSharingSpace = isShared }
        if displayedPercents != motion.displayedPercents { displayedPercents = motion.displayedPercents }
    }
}

/// Moves the stage forward while something is happening. Draws nothing itself.
struct GhostClock: View {
    /// Dancing on the spot looks the same at 30 frames a second and costs half as much.
    private static let calmInterval = 1.0 / 30

    let stage: GhostStage
    let input: (_ dt: Double) -> GhostMotionInput

    @State private var lastTick: Date?

    var body: some View {
        let isRunning = stage.needsAnimation(for: input(0))
        let interval = stage.pose.isAtBar ? nil : Self.calmInterval
        TimelineView(.animation(minimumInterval: interval, paused: !isRunning)) { timeline in
            Color.clear.onChange(of: timeline.date) { _, now in
                stage.step(input(lastTick.map { now.timeIntervalSince($0) } ?? 0))
                lastTick = now
            }
        }
        .accessibilityHidden(true)
    }
}

/// The ghost and whatever is beside it, placed where the stage says.
struct GhostLayer: View {
    let stage: GhostStage

    var body: some View {
        ZStack {
            if stage.laptop.openness > 0 {
                LaptopView(openness: stage.laptop.openness, time: stage.pose.animationTime)
                    .position(Laptop.position)
            }
            if stage.companion.presence > 0 {
                GhostView(pose: stage.companion.pose, character: .girlfriend)
                    .scaleEffect(CallCompanion.scale)
                    .position(stage.companion.position)
            }
            GhostView(pose: stage.pose)
                .scaleEffect(stage.scale)
                .position(stage.position)
        }
        .allowsHitTesting(false)
    }
}
