import AppKit
import KnobbyAudio

/// Owns the menu bar icon and the player it opens.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = MixerModel(engine: AudioEngine(), store: VolumeStore(defaults: .standard))
    private let updates = UpdateModel(updater: .standard())
    private lazy var player = PlayerWindow { [model, updates] in PanelView(model: model, updates: updates) }
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "recordingtape", accessibilityDescription: "Knobby")
        item.button?.target = self
        item.button?.action = #selector(clickedIcon)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item

        model.start()
        updates.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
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
        menu.addItem(withTitle: "Quit Knobby", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }
}
