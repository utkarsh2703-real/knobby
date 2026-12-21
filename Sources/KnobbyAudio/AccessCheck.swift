import CoreAudio

/// Finds out whether macOS lets Knobby hear other apps.
///
/// macOS has no way to ask. Without permission a tap works but delivers silence, so this listens
/// to an app that is playing and waits for sound, leaving the app itself untouched.
@MainActor
final class AccessCheck {
    /// Silence for this long, from an app that is playing, is reported as blocked.
    private static let blockedAfter = Duration.seconds(5)
    private static let interval = Duration.milliseconds(50)

    private(set) var isGranted = false
    var onGranted: () -> Void = {}
    var onBlocked: () -> Void = {}

    private var processes: [AudioObjectID] = []
    private var listening: Task<Void, Never>?

    /// Does nothing if it is already listening to the same app.
    func start(processes: [AudioObjectID], outputUID: String) {
        guard listening == nil || processes != self.processes else { return }
        stop()
        self.processes = processes

        listening = Task { [weak self] in
            // The first tap waits until the user answers the permission prompt, so it must not block the app.
            let creation = Task.detached { try? AppTap(processes: processes, outputUID: outputUID, mode: .listen) }
            let tap = await creation.value
            if Task.isCancelled { return }
            guard let tap else {
                self?.listening = nil
                return
            }

            let clock = ContinuousClock()
            let start = clock.now
            var hasReported = false
            while !tap.renderer.hasHeardSound {
                try? await Task.sleep(for: Self.interval)
                if Task.isCancelled { return }
                // Keep listening after reporting: the app may simply have been playing silence.
                if !hasReported, clock.now - start > Self.blockedAfter {
                    hasReported = true
                    self?.onBlocked()
                }
            }
            self?.isGranted = true
            self?.listening = nil
            self?.onGranted()
        }
    }

    func stop() {
        listening?.cancel()
        listening = nil
    }
}
