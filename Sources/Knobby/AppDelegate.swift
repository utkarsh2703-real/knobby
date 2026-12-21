import AppKit
import KnobbyAudio

/// Owns the menu bar icon and the player it opens.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = MixerModel(engine: AudioEngine(), store: VolumeStore(defaults: .standard), tapeStore: TapeStore(defaults: .standard))
    private let updates = UpdateModel(updater: .standard())
    private lazy var player = PlayerWindow { [model, updates] in PanelView(model: model, updates: updates) }
    private lazy var shortcuts = GlobalShortcuts { [model] shortcut in
        switch shortcut {
        // The same step as the arrow keys in the player.
        case .volumeUp: model.adjustSelectedVolume(by: 5)
        case .volumeDown: model.adjustSelectedVolume(by: -5)
        case .mute: model.toggleSelectedMute()
        }
    }
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = MenuBarIcon.image
        item.button?.target = self
        item.button?.action = #selector(clickedIcon)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item

        model.start()
        updates.start()
        shortcuts.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        shortcuts.stop()
        model.stop()
    }

    @objc private func clickedIcon() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else if let button = statusItem?.button {
            player.toggle(below: button)
        }
    }

    /// The menu is attached only while open, or it would also open on a left click.
    private func showMenu() {
        let menu = NSMenu()
        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleLoginItem), keyEquivalent: "")
        login.target = self
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Knobby", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func toggleLoginItem() {
        LoginItem.toggle()
    }
}
