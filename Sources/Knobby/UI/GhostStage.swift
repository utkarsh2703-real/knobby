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
    private(set) var laptop = StageProp()
    private(set) var disco = StageProp()
    private(set) var knock = Knock()
    /// True while anything takes up space next to the ghost.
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
        if disco != motion.disco { disco = motion.disco }
        // Its timer keeps running while the ghost is away, so skip it then.
        if motion.knock.presence > 0 || knock.presence > 0 { knock = motion.knock }
        let isShared = companion.presence > 0 || laptop.presence > 0 || disco.presence > 0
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
        let interval = stage.pose.isAtBar || stage.knock.presence > 0 ? nil : Self.calmInterval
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
            if stage.disco.presence > 0 {
                DiscoSceneView(presence: stage.disco.presence, time: stage.pose.animationTime)
                    .position(x: DiscoSceneView.size.width / 2, y: DiscoSceneView.size.height / 2)
            }
            if stage.laptop.presence > 0 {
                DeskView(presence: stage.laptop.presence, time: stage.pose.animationTime)
                    .position(x: DeskView.size.width / 2, y: DeskView.size.height / 2)
            }
            if stage.companion.presence > 0 {
                GhostView(pose: stage.companion.pose, character: .girlfriend)
                    .scaleEffect(CallCompanion.scale)
                    .position(stage.companion.position)
            }
            // The ghost leaves its chair to knock, so the chair stays behind it then.
            if stage.knock.presence == 0 { ghost }
            if stage.laptop.presence > 0 {
                ChairView(presence: stage.laptop.presence)
                    .position(ChairView.position)
            }
            if stage.knock.presence > 0 {
                KnockScene(knock: stage.knock)
                ghost
            }
        }
        .allowsHitTesting(false)
    }

    private var ghost: some View {
        GhostView(pose: stage.pose)
            .scaleEffect(stage.scale)
            .position(stage.position)
    }
}
