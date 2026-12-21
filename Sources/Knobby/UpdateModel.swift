import AppKit
import KnobbyCore
import Observation

/// Looks for a new version once a day and installs it when asked.
@MainActor @Observable
final class UpdateModel {
    enum Status: Equatable {
        case upToDate
        case available(Release)
        case installing
        case failed(Release, reason: String)
    }

    private(set) var status = Status.upToDate

    @ObservationIgnored private let updater: Updater?

    init(updater: Updater?) {
        self.updater = updater
    }

    func start() {
        guard let updater else { return }
        Task { [weak self] in
            while true {
                var wait = Duration.seconds(24 * 60 * 60)
                do {
                    let release = try await updater.check()
                    self?.found(release)
                } catch {
                    // Often just offline, so try again sooner.
                    wait = .seconds(60 * 60)
                }
                guard self != nil, (try? await Task.sleep(for: wait, tolerance: .seconds(600))) != nil else { return }
            }
        }
    }

    func install() {
        let release: Release
        switch status {
        case .available(let new), .failed(let new, _): release = new
        case .upToDate, .installing: return
        }
        guard let updater else { return }

        let app = Bundle.main.bundleURL
        // macOS runs an app opened straight from Downloads out of a hidden read-only copy.
        guard !app.path.contains("/AppTranslocation/") else {
            status = .failed(release, reason: "Move Knobby to Applications first")
            return
        }

        status = .installing
        Task {
            do {
                try await updater.install(release, over: app)
                try Updater.reopenAfterQuit(app)
                NSApp.terminate(nil)
            } catch {
                status = .failed(release, reason: "Update failed. Try again")
            }
        }
    }

    private func found(_ release: Release?) {
        guard let release, status != .installing else { return }
        status = .available(release)
    }
}
