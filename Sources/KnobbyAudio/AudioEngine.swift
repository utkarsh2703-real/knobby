import Foundation
import KnobbyCore

/// Reports which apps are playing and applies a volume and tone to each one.
@MainActor
public final class AudioEngine {
    /// Called with the apps to list whenever that list changes.
    public var onAppsChanged: ([PlayingApp]) -> Void = { _ in }
    /// Called with the Mac's own volume when it changes, or nil when the output has none.
    public var onMacVolumeChanged: (MacVolume?) -> Void = { _ in }
    /// Called with true when a playing app can't be heard, which is how macOS refuses audio access.
    public var onBlockedChanged: (Bool) -> Void = { _ in }

    private let processList = ProcessList()
    private let output = OutputDevice()
    private var lingering = LingeringApps()
    /// The last process list read, so turning the knob does not re-read it on every step.
    private var apps: [AudioApp] = []
    private var volumes: [String: Volume] = [:]
    /// Only the apps whose sound is changed.
    private var tones: [String: Tone] = [:]
    private var taps: [String: AppTap] = [:]
    private var lingerTimer: Task<Void, Never>?
    private let access = AccessCheck()
    private let macVolume = MacVolumeControl()

    public init() {}

    public func start() {
        processList.onChange = { [weak self] in self?.refresh() }
        output.onChange = { [weak self] in
            // Taps are bound to one device, so they are rebuilt for the new one.
            self?.taps = [:]
            self?.access.stop()
            self?.followMacVolume()
            self?.refresh()
        }
        access.onGranted = { [weak self] in
            self?.onBlockedChanged(false)
            self?.updateTaps()
        }
        access.onBlocked = { [weak self] in self?.onBlockedChanged(true) }
        macVolume.onChange = { [weak self] in self?.onMacVolumeChanged($0) }
        processList.start()
        output.start()
        followMacVolume()
        refresh()
    }

    /// Hands every app's sound back to macOS.
    public func stop() {
        processList.stop()
        output.stop()
        macVolume.stop()
        lingerTimer?.cancel()
        access.stop()
        taps = [:]
    }

    public func setVolumes(_ volumes: [String: Volume]) {
        self.volumes = volumes
        updateTaps()
    }

    public func setTones(_ tones: [String: Tone]) {
        self.tones = tones
        updateTaps()
    }

    public func setMacVolume(_ volume: MacVolume) { macVolume.set(volume) }

    // MARK: Private

    private func followMacVolume() {
        guard let device = try? output.currentDevice() else { return }
        macVolume.follow(device)
    }

    private func refresh() {
        apps = processList.apps()
        let playing = apps.filter(\.isPlaying).map(\.app)
        onAppsChanged(lingering.update(playing: playing, now: ProcessInfo.processInfo.systemUptime))
        updateTaps()

        lingerTimer?.cancel()
        guard lingering.hasQuietApps(playing: playing) else { return }
        lingerTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(LingeringApps.lingerSeconds))
            if !Task.isCancelled { self?.refresh() }
        }
    }

    /// True when the user wants this app to sound different from how it plays by itself.
    private func isChanged(_ app: AudioApp) -> Bool {
        (volumes[app.app.id] ?? .unchanged) != .unchanged || tones[app.app.id] != nil
    }

    /// Makes the taps match the wanted sound. Apps at 100% with a normal tone are left completely alone.
    private func updateTaps() {
        // Taking over before sound is known to arrive would leave the app silent.
        guard access.isGranted else { return checkAccess() }

        var kept: [String: AppTap] = [:]
        for app in apps where isChanged(app) {
            let volume = volumes[app.app.id] ?? .unchanged
            let tone = tones[app.app.id] ?? .normal
            if let tap = taps[app.app.id], tap.processes == app.processes {
                tap.renderer.setGain(volume.gain)
                tap.renderer.setTone(tone)
                kept[app.app.id] = tap
            } else if let uid = try? output.uid() {
                // Release the old tap first, so the app is never tapped twice.
                taps[app.app.id] = nil
                let mode = AppTap.Mode.control(gain: volume.gain, tone: tone)
                kept[app.app.id] = try? AppTap(processes: app.processes, outputUID: uid, mode: mode)
            }
        }
        taps = kept
    }

    /// Asks for access only once the user has a change to apply, not at first launch.
    private func checkAccess() {
        let app = apps.first { $0.isPlaying && isChanged($0) }
        guard let app, let uid = try? output.uid() else { return access.stop() }
        access.start(processes: app.processes, outputUID: uid)
    }
}
