import AppKit
import ServiceManagement

/// Manages Knobby's macOS login item without caching its state,
/// because the user can also change it in System Settings.
enum LoginItem {
    enum Action: Equatable {
        case register
        case unregister
        case openSettings
    }

    static var isEnabled: Bool {
        showsCheckmark(for: SMAppService.mainApp.status)
    }

    static func showsCheckmark(for status: SMAppService.Status) -> Bool {
        status == .enabled
    }

    static func action(for status: SMAppService.Status) -> Action {
        switch status {
        case .enabled: .unregister
        case .requiresApproval: .openSettings
        case .notRegistered, .notFound: .register
        @unknown default: .register
        }
    }

    static func perform(
        _ action: Action,
        register: () throws -> Void,
        unregister: () throws -> Void,
        openSettings: () -> Void
    ) throws {
        switch action {
        case .register: try register()
        case .unregister: try unregister()
        case .openSettings: openSettings()
        }
    }

    @MainActor
    static func toggle() {
        let service = SMAppService.mainApp
        let action = action(for: service.status)
        do {
            try perform(
                action,
                register: { try service.register() },
                unregister: { try service.unregister() },
                openSettings: { SMAppService.openSystemSettingsLoginItems() }
            )
        } catch {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = action == .register ? "Couldn't turn on Open at Login" : "Couldn't turn off Open at Login"
            alert.informativeText = error.localizedDescription
            // Without activating, a menu bar app's alert can appear behind other windows.
            NSApp.activate()
            alert.runModal()
        }
    }
}
