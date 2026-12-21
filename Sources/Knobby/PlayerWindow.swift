import AppKit
import SwiftUI

/// The floating player under the menu bar icon.
/// A plain window, because a popover would force its own corners and arrow on the design.
@MainActor
final class PlayerWindow: NSPanel {
    private static let gap: CGFloat = 6

    private let makeContent: () -> NSView
    private var closedAt: TimeInterval = 0

    init(content: @escaping () -> some View) {
        makeContent = { NSHostingView(rootView: content()) }
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .popUpMenu
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        animationBehavior = .utilityWindow
    }

    /// Borderless windows refuse the keyboard by default, and the arrow keys need it.
    override var canBecomeKey: Bool { true }

    func toggle(below button: NSStatusBarButton) {
        // Clicking the icon first takes focus away, which closes the player. Don't open it again.
        let justClosed = ProcessInfo.processInfo.systemUptime - closedAt < 0.3
        if isVisible {
            close()
        } else if !justClosed {
            open(below: button)
        }
    }

    override func resignKey() {
        super.resignKey()
        close()
    }

    /// Escape key.
    override func cancelOperation(_ sender: Any?) { close() }

    override func close() {
        guard isVisible else { return }
        closedAt = ProcessInfo.processInfo.systemUptime
        super.close()
        // A hidden view would keep animating, so remove it.
        contentView = nil
    }

    private func open(below button: NSStatusBarButton) {
        guard let buttonWindow = button.window, let screen = buttonWindow.screen else { return }
        let content = makeContent()
        contentView = content
        let size = content.fittingSize
        let icon = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let area = screen.visibleFrame
        let x = min(max(icon.midX - size.width / 2, area.minX + Self.gap), area.maxX - size.width - Self.gap)
        setFrame(NSRect(x: x, y: icon.minY - Self.gap - size.height, width: size.width, height: size.height), display: true)
        makeKeyAndOrderFront(nil)
    }
}
