import CoreGraphics
import Testing
@testable import Knobby

private let listBounds = CGRect(x: 8, y: 100, width: 312, height: 238)

private func row(_ id: String, target: Double, index: Int, isOnCall: Bool = false) -> GhostRowInput {
    GhostRowInput(
        id: id,
        targetPercent: target,
        frame: CGRect(x: 8, y: 100 + CGFloat(index) * 45, width: 312, height: 40),
        isOnCall: isOnCall
    )
}

private func input(
    dt: Double = 1.0 / 60.0,
    selectedId: String? = "chrome",
    rows: [GhostRowInput],
    draggedId: String? = nil,
    isCallModeOn: Bool = false,
    reduceMotion: Bool = false
) -> GhostMotionInput {
    GhostMotionInput(
        dt: dt,
        selectedId: selectedId,
        rows: rows,
        listBounds: listBounds,
        draggedId: draggedId,
        isCallModeOn: isCallModeOn,
        reduceMotion: reduceMotion
    )
}

@Suite struct GhostMotionTests {
    @Test func sleepsWhenNothingIsAudibleAndNeedsNoAnimationOnceSettled() {
        var motion = GhostMotion()
        let empty = input(selectedId: nil, rows: [])
        motion.step(empty)

        #expect(motion.position == GhostMotion.defaultHome)
        #expect(motion.scale == 1)
        #expect(motion.pose.expression == .sleeping)
        #expect(!motion.needsAnimation(for: empty))
    }

    @Test func newAppsStartAtTargetAndGhostWakesUp() {
        var motion = GhostMotion()
        let rows = [row("chrome", target: 100, index: 0)]
        motion.step(input(rows: rows))

        #expect(motion.displayedPercents["chrome"] == 100)
        #expect(motion.pose.expression == .idle)
        #expect(!motion.pose.isAtBar)
    }

    @Test func barWaitsForGhostToFlyOverPullAndReturnHome() {
        var motion = GhostMotion()
        motion.step(input(rows: [row("chrome", target: 100, index: 0)]))

        // Change target to 40%. On the very first frame, the ghost is still far from the bar,
        // so the displayed bar has not jumped yet.
        let changed = [row("chrome", target: 40, index: 0)]
        motion.step(input(rows: changed))
        #expect(motion.displayedPercents["chrome"] == 100)
        #expect(motion.pose.isAtBar)

        // Step until the ghost arrives and strains while pulling.
        var sawStraining = false
        for _ in 0..<180 {
            motion.step(input(rows: changed))
            if motion.pose.expression == .straining {
                sawStraining = true
            }
        }
        #expect(sawStraining)
        #expect(abs((motion.displayedPercents["chrome"] ?? -1) - 40) < 0.5)

        // After lingering (~0.65s) and flying back, the ghost returns home at full scale.
        for _ in 0..<180 {
            motion.step(input(rows: changed))
        }
        #expect(!motion.pose.isAtBar)
        #expect(hypot(motion.position.x - GhostMotion.defaultHome.x, motion.position.y - GhostMotion.defaultHome.y) < 1)
        #expect(abs(motion.scale - 1) < 0.02)
    }

    @Test func draggedRowFollowsPointerImmediatelyWhileGhostHoldsOn() {
        var motion = GhostMotion()
        motion.step(input(rows: [row("chrome", target: 100, index: 0)]))

        let dragged = [row("chrome", target: 55, index: 0)]
        motion.step(input(rows: dragged, draggedId: "chrome"))

        #expect(motion.displayedPercents["chrome"] == 55)
        #expect(motion.pose.isAtBar)
        #expect(motion.pose.isGripping)
        #expect(motion.pose.expression == .straining)
    }

    @Test func callModeVisitsMultipleBarsInTurnAndShowsMicrophone() {
        var motion = GhostMotion()
        let initial = [
            row("chrome", target: 100, index: 0),
            row("discord", target: 60, index: 1, isOnCall: true),
            row("spotify", target: 90, index: 2),
        ]
        motion.step(input(rows: initial))

        let ducked = [
            row("chrome", target: 35, index: 0),
            row("discord", target: 110, index: 1, isOnCall: true),
            row("spotify", target: 35, index: 2),
        ]
        for _ in 0..<240 {
            motion.step(input(rows: ducked, isCallModeOn: true))
        }

        #expect(abs((motion.displayedPercents["chrome"] ?? -1) - 35) < 0.5)
        #expect(abs((motion.displayedPercents["discord"] ?? -1) - 110) < 0.5)
        #expect(abs((motion.displayedPercents["spotify"] ?? -1) - 35) < 0.5)
        #expect(motion.pose.hasCallMic)
    }

    @Test func reduceMotionJumpsBarsImmediatelyAndKeepsGhostStill() {
        var motion = GhostMotion()
        motion.step(input(rows: [row("chrome", target: 100, index: 0)], reduceMotion: true))

        let changed = input(rows: [row("chrome", target: 25, index: 0)], reduceMotion: true)
        motion.step(changed)

        #expect(motion.displayedPercents["chrome"] == 25)
        #expect(motion.position == GhostMotion.defaultHome)
        #expect(motion.scale == 1)
        #expect(!motion.needsAnimation(for: changed))
    }

    @Test func macVolumeAloneDoesNotWakeTheGhost() {
        var motion = GhostMotion()
        var mac = row("mac", target: 60, index: 0)
        mac.isApp = false
        motion.step(input(rows: [mac]))
        #expect(motion.pose.expression == .sleeping)
        #expect(!motion.needsAnimation(for: input(rows: [mac])))
    }

    @Test func sleepsWhenTheMacIsMuted() {
        var motion = GhostMotion()
        var mac = row("mac", target: 0, index: 0)
        mac.isApp = false
        motion.step(input(rows: [mac, row("chrome", target: 100, index: 1)]))
        #expect(motion.pose.expression == .sleeping)
    }

    @Test func fallsAsleepWhenTheLastAppStops() {
        var motion = GhostMotion()
        motion.step(input(rows: [row("chrome", target: 100, index: 0)]))
        let silent = input(selectedId: nil, rows: [])
        #expect(motion.needsAnimation(for: silent))
        motion.step(silent)
        #expect(motion.pose.expression == .sleeping)
    }
}
