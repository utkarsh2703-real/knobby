/// Volume rules while Call Mode is on: lift the call, lower everything else.
enum CallMode {
    static let callVolume = 110
    static let backgroundVolume = 35

    /// Never makes a call quieter or background sound louder than the user already had it.
    static func volume(usual: Volume, isOnCall: Bool) -> Volume {
        isOnCall
            ? Volume(max(usual.percent, callVolume))
            : Volume(min(usual.percent, backgroundVolume))
    }
}
