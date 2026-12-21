import CoreGraphics
import KnobbyCore
import Testing
@testable import Knobby

private func input(_ playing: [Pastime], percent: Double = 100, reduceMotion: Bool = false) -> GhostMotionInput {
    let rows = playing.enumerated().map { index, pastime in
        GhostRowInput(
            id: "\(pastime)",
            targetPercent: percent,
            frame: CGRect(x: 8, y: 100 + CGFloat(index) * 45, width: 312, height: 40),
            pastime: pastime
        )
    }
    return GhostMotionInput(
        dt: 1.0 / 60.0,
        selectedId: nil,
        rows: rows,
        listBounds: CGRect(x: 8, y: 100, width: 312, height: 238),
        draggedId: nil,
        isCallModeOn: false,
        reduceMotion: reduceMotion
    )
}

private func run(_ motion: inout GhostMotion, _ input: GhostMotionInput) {
    for _ in 0..<600 { motion.step(input) }
}

@Suite struct PastimeAnimationTests {
    @Test func dancesToMusicOnly() {
        var motion = GhostMotion()
        run(&motion, input([.music]))
        #expect(motion.pose.dance > 0.99)
        #expect(motion.disco.presence == 1)
        run(&motion, input([.other]))
        #expect(motion.pose.dance < 0.01)
        #expect(motion.disco.presence == 0)
    }

    @Test func opensTheLaptopForVideoAndPutsItAway() {
        var motion = GhostMotion()
        run(&motion, input([.music, .video]))
        #expect(motion.laptop.presence == 1)
        #expect(motion.pose.facingAway > 0.99)
        #expect(motion.pose.dance < 0.01)

        run(&motion, input([]))
        #expect(motion.laptop.presence == 0)
        #expect(motion.pose.expression == .sleeping)
        #expect(!motion.needsAnimation(for: input([])))
    }

    @Test func aCallBringsHerWithoutTheCallButton() {
        var motion = GhostMotion()
        run(&motion, input([.video, .call]))
        #expect(motion.companion.presence == 1)
        #expect(motion.pose.isOnPhone)
        #expect(motion.laptop.presence == 0)
    }

    @Test func mutedAppsAreIgnored() {
        var motion = GhostMotion()
        run(&motion, input([.video, .music], percent: 0))
        #expect(motion.laptop.presence == 0)
        #expect(motion.pose.expression == .sleeping)
    }

    @Test func reduceMotionShowsTheLaptopWithoutAnimating() {
        var motion = GhostMotion()
        let still = input([.video], reduceMotion: true)
        motion.step(still)
        #expect(motion.laptop.presence == 1)
        #expect(!motion.needsAnimation(for: still))
    }

    @Test func danceNeverJumps() {
        let frame = 1.0 / 240
        for index in 0..<2000 {
            let a = DanceMove(at: Double(index) * frame)
            let b = DanceMove(at: Double(index + 1) * frame)
            #expect(abs(a.x - b.x) < 1 && abs(a.y - b.y) < 1 && abs(a.turn - b.turn) < 0.1)
            #expect(abs(a.leftLift - b.leftLift) < 2 && abs(a.rightLift - b.rightLift) < 2)
        }
    }
}
