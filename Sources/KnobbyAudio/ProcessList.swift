import AppKit
import CoreAudio
import KnobbyCore

/// An app and every audio process that belongs to it.
struct AudioApp {
    let app: PlayingApp
    /// Includes quiet processes, so a tap does not need rebuilding each time one starts.
    let processes: [AudioObjectID]
    let isPlaying: Bool
}

/// Watches which apps are playing sound.
@MainActor
final class ProcessList {
    var onChange: () -> Void = {}

    private var listObservation: PropertyObservation?
    private var processObservations: [AudioObjectID: [PropertyObservation]] = [:]

    func start() {
        listObservation = AudioObjectID.system.observe(kAudioHardwarePropertyProcessObjectList) { [weak self] in
            self?.observeProcesses()
            self?.onChange()
        }
        observeProcesses()
    }

    func stop() {
        listObservation = nil
        processObservations = [:]
    }

    /// Every app with an audio connection, in the order macOS lists them.
    func apps() -> [AudioApp] {
        var order: [String] = []
        var found: [String: (name: String, processes: [AudioObjectID], isPlaying: Bool, usesMicrophone: Bool)] = [:]

        for process in currentProcesses() {
            // A process can quit while it is being read, so any failure just skips it.
            guard let pid = try? process.number(kAudioProcessPropertyPID),
                  let owner = owner(of: pid_t(bitPattern: pid))
            else { continue }
            if found[owner.id] == nil {
                order.append(owner.id)
                found[owner.id] = (owner.name, [], false, false)
            }
            found[owner.id]?.processes.append(process)
            if (try? process.number(kAudioProcessPropertyIsRunningOutput)) == 1 { found[owner.id]?.isPlaying = true }
            if (try? process.number(kAudioProcessPropertyIsRunningInput)) == 1 { found[owner.id]?.usesMicrophone = true }
        }

        return order.compactMap { id in
            found[id].map { entry in
                let isOnCall = AppIdentity.isOnCall(id: id, usesMicrophone: entry.usesMicrophone)
                return AudioApp(
                    app: PlayingApp(id: id, name: entry.name, isOnCall: isOnCall),
                    processes: entry.processes.sorted(),
                    isPlaying: entry.isPlaying
                )
            }
        }
    }

    // MARK: Private

    private func currentProcesses() -> [AudioObjectID] {
        (try? AudioObjectID.system.objects(kAudioHardwarePropertyProcessObjectList)) ?? []
    }

    /// macOS never announces changes to IsRunningOutput or IsRunningInput, so this watches what does change
    /// with them: whether the process is running at all, and which speakers and microphones it uses.
    private func observeProcesses() {
        let current = Set(currentProcesses())
        processObservations = processObservations.filter { current.contains($0.key) }
        for process in current where processObservations[process] == nil {
            let changed: @MainActor () -> Void = { [weak self] in self?.onChange() }
            processObservations[process] = [
                process.observe(kAudioProcessPropertyIsRunning, handler: changed),
                process.observe(kAudioProcessPropertyDevices, scope: kAudioObjectPropertyScopeOutput, handler: changed),
                process.observe(kAudioProcessPropertyDevices, scope: kAudioObjectPropertyScopeInput, handler: changed),
            ]
        }
    }

    /// The app a process plays sound for, or nil for system sounds and for Knobby itself.
    private func owner(of pid: pid_t) -> (id: String, name: String)? {
        guard pid != getpid(), let path = Self.executablePath(of: pid) else { return nil }

        let url: URL?
        if let id = AppIdentity.owner(ofSystemExecutable: path) {
            url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
        } else {
            url = AppIdentity.enclosingApp(ofExecutable: path).map { URL(fileURLWithPath: $0) }
        }
        guard let url, let id = Bundle(url: url)?.bundleIdentifier else { return nil }
        let name = FileManager.default.displayName(atPath: url.path)
        return (id, name.hasSuffix(".app") ? String(name.dropLast(4)) : name)
    }

    private static func executablePath(of pid: pid_t) -> String? {
        // PROC_PIDPATHINFO_MAXSIZE, which Swift cannot import.
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return String(decoding: buffer.prefix(Int(length)), as: UTF8.self)
    }
}
