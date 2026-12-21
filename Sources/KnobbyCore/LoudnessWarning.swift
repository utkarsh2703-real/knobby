/// Decides when the ghost should ask for less volume.
extension Mixer {
    /// The Mac's volume and the app's together. An app at 100% with the Mac at 90% is too loud.
    static let tooLoud = 90
    /// Used when the output has no volume of its own. Then only a clear boost counts as loud.
    private static let assumedMacPercent = 75

    public var isTooLoud: Bool {
        let macPercent = mac.map { $0.isMuted ? 0 : $0.percent } ?? Self.assumedMacPercent
        return appVolumes.values.contains { $0.percent * macPercent / 100 >= Self.tooLoud }
    }
}
