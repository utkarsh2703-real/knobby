import CoreGraphics
import Testing
@testable import Knobby

private func input(isCallModeOn: Bool, reduceMotion: Bool = false) -> GhostMotionInput {
    GhostMotionInput(
        dt: 1.0 / 60.0,
        selectedId: nil,
        rows: [],
        listBounds: CGRect(x: 8, y: 100, width: 312, height: 238),
        draggedId: nil,
        isCallModeOn: isCallModeOn,
        reduceMotion: reduceMotion
    )
}

@Suite struct CallCompanionTests {
    @Test func arrivesForTheCallAndLeavesAfterIt() {
        var motion = GhostMotion()
        motion.step(input(isCallModeOn: false))
        #expect(motion.companion.presence == 0)

        for _ in 0..<300 { motion.step(input(isCallModeOn: true)) }
        #expect(motion.companion.presence == 1)
        #expect(motion.pose.isOnPhone)
        #expect(motion.pose.expression == .idle)
        #expect(motion.position.x < motion.companion.position.x)

        for _ in 0..<600 { motion.step(input(isCallModeOn: false)) }
        #expect(motion.companion.presence == 0)
        #expect(!motion.pose.isOnPhone)
        #expect(motion.pose.expression == .sleeping)
        #expect(!motion.needsAnimation(for: input(isCallModeOn: false)))
    }

    @Test func theyTakeTurnsTalking() {
        var motion = GhostMotion()
        var mascotTalked = false
        var companionTalked = false
        for _ in 0..<300 {
            motion.step(input(isCallModeOn: true))
            #expect(motion.pose.isTalking != motion.companion.pose.isTalking)
            mascotTalked = mascotTalked || motion.pose.isTalking
            companionTalked = companionTalked || motion.companion.pose.isTalking
        }
        #expect(mascotTalked && companionTalked)
    }

    @Test func reduceMotionPlacesHerWithoutAnimating() {
        var motion = GhostMotion()
        let call = input(isCallModeOn: true, reduceMotion: true)
        motion.step(call)
        #expect(motion.companion.presence == 1)
        #expect(!motion.needsAnimation(for: call))
    }
}
