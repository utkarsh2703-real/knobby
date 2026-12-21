import AppKit
import KnobbyAudio
import SwiftUI

/// Owns the menu bar icon and the panel it opens.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = MixerModel(engine: AudioEngine(), store: VolumeStore(defaults: .standard))
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "recordingtape", accessibilityDescription: "Knobby")
        item.button?.target = self
        item.button?.action = #selector(clickedIcon)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item

        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: PanelView(model: model))
        model.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }

    @objc private func clickedIcon() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            togglePanel()
        }
    }

    private func togglePanel() {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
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
