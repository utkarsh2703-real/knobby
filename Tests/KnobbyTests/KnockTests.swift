import CoreGraphics
import Testing
@testable import Knobby

private func input(percent: Double, isTooLoud: Bool, reduceMotion: Bool = false, isListHidden: Bool = false) -> GhostMotionInput {
    GhostMotionInput(
        dt: 1.0 / 60,
        selectedId: "spotify",
        rows: [GhostRowInput(
            id: "spotify", targetPercent: percent,
            frame: CGRect(x: 8, y: 100, width: 312, height: 40), pastime: .music
        )],
        listBounds: CGRect(x: 8, y: 100, width: 312, height: 238),
        draggedId: nil,
        isCallModeOn: false,
        reduceMotion: reduceMotion,
        isTooLoud: isTooLoud,
        isListHidden: isListHidden
    )
}

private func run(_ motion: inout GhostMotion, _ input: GhostMotionInput, seconds: Double) -> Int {
    var touches = 0
    for _ in 0..<Int(seconds * 60) {
        let before = motion.knock.fist
        motion.step(input)
        if before < 0.9, motion.knock.fist >= 0.9 { touches += 1 }
    }
    return touches
}

@Suite struct KnockTests {
    @Test func knocksAtTheGlassThenGoesHome() {
        var motion = GhostMotion()
        #expect(run(&motion, input(percent: 140, isTooLoud: true), seconds: 2) >= 3)
        #expect(motion.pose.isKnocking)
        #expect(hypot(motion.position.x - Knock.spot.x, motion.position.y - Knock.spot.y) < 1)
        #expect(motion.pose.dance < 0.01)

        _ = run(&motion, input(percent: 140, isTooLoud: true), seconds: 6)
        #expect(!motion.pose.isKnocking)
        #expect(motion.knock.presence == 0)
        #expect(motion.position.y < 100)
    }

    @Test func knocksOnlyOnceUntilItHasBeenQuieter() {
        var motion = GhostMotion()
        _ = run(&motion, input(percent: 140, isTooLoud: true), seconds: 6)
        #expect(run(&motion, input(percent: 140, isTooLoud: true), seconds: 20) == 0)
        _ = run(&motion, input(percent: 50, isTooLoud: false), seconds: 4)
        #expect(run(&motion, input(percent: 140, isTooLoud: true), seconds: 5) >= 3)
    }

    @Test func turningItDownStopsTheKnockingAndThenTheBarIsPulled() {
        var motion = GhostMotion()
        _ = run(&motion, input(percent: 140, isTooLoud: true), seconds: 1.5)
        _ = run(&motion, input(percent: 60, isTooLoud: false), seconds: 4)
        #expect(!motion.pose.isKnocking)
        #expect(motion.displayedPercents["spotify"] == 60)
    }

    @Test func staysQuietAtNormalVolumesAndWithReduceMotion() {
        var motion = GhostMotion()
        #expect(run(&motion, input(percent: 80, isTooLoud: false), seconds: 5) == 0)
        #expect(run(&motion, input(percent: 140, isTooLoud: true, reduceMotion: true), seconds: 5) == 0)
        #expect(motion.knock.presence == 0)
    }

    @Test func doesNotReachForBarsHiddenBehindTheTapes() {
        var motion = GhostMotion()
        _ = run(&motion, input(percent: 80, isTooLoud: false, isListHidden: true), seconds: 1)
        motion.step(input(percent: 40, isTooLoud: false, isListHidden: true))
        #expect(!motion.pose.isAtBar)
        #expect(motion.displayedPercents["spotify"] == 40)
    }
}
