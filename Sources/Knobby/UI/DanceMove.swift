import Foundation

/// The ghost's dance: four beats of swaying, three of hands in the air, then a twirl.
struct DanceMove: Equatable, Sendable {
    private static let beatsPerSecond = 2.0
    private static let restingLift = -14.0

    var x = 0.0
    var y = 0.0
    var degrees = 0.0
    /// Horizontal squash that turns the ghost around: 1 faces us, -1 faces away.
    var turn = 1.0
    var leftLift = restingLift
    var rightLift = restingLift
    var isJoyful = false

    /// Every part starts and ends in the same stance, so they join without a jump.
    init(at time: Double) {
        let beat = (time * Self.beatsPerSecond).truncatingRemainder(dividingBy: 8)
        let step = sin(beat * .pi)

        if beat < 4 {
            x = step * 7
            y = -abs(step) * 4
            degrees = step * 11
            leftLift = Self.restingLift + step * 18
            rightLift = Self.restingLift - step * 18
        } else if beat < 7 {
            y = -abs(step) * 7
            degrees = step * 5
            leftLift = Self.restingLift - abs(step) * 20
            rightLift = leftLift
            isJoyful = true
        } else {
            turn = cos((beat - 7) * 2 * .pi)
            leftLift = Self.restingLift - abs(step) * 16
            rightLift = leftLift
            isJoyful = true
        }
    }
}
