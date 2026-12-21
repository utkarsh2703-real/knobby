/// Something that joins the ghost on stage and leaves again, such as the laptop or the disco ball.
struct StageProp: Equatable, Sendable {
    /// 0 when away, 1 when fully in place.
    private(set) var presence = 0.0

    /// `smoothing` is how much of the remaining distance to cover, from 0 to 1.
    mutating func step(isWanted: Bool, smoothing: Double) {
        let goal = isWanted ? 1.0 : 0
        presence += (goal - presence) * smoothing
        if abs(goal - presence) < 0.005 { presence = goal }
    }
}
