import AppKit
import SwiftUI

/// The floating player under the menu bar icon.
/// A plain window, because a popover would force its own corners and arrow on the design.
@MainActor
final class PlayerWindow: NSPanel {
    private static let gap: CGFloat = 6

    private let makeContent: () -> NSView
    private var closedAt: TimeInterval = 0
    /// The menu bar icon the player came out of, in screen coordinates.
    private var icon: NSRect = .zero
    private var genie: GenieWindow?

    init(content: @escaping () -> some View) {
        makeContent = { NSHostingView(rootView: content()) }
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .popUpMenu
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        animationBehavior = .none
    }

    /// Borderless windows refuse the keyboard by default, and the arrow keys need it.
    override var canBecomeKey: Bool { true }

    func toggle(below button: NSStatusBarButton) {
        guard genie == nil else { return }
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
        let picture = snapshot()
        super.close()
        // A hidden view would keep animating, so remove it.
        contentView = nil
        playGenie(.closing, with: picture) {}
    }

    /// Runs `completion` after the effect, or at once if there is nothing to play.
    private func playGenie(_ direction: GenieWindow.Direction, with picture: CGImage?, completion: @escaping () -> Void) {
        guard let picture, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            completion()
            return
        }
        let genie = GenieWindow(image: picture, player: frame, icon: icon)
        self.genie = genie
        genie.play(direction) { [weak self] in
            completion()
            genie.close()
            self?.genie = nil
        }
    }

    private func snapshot() -> CGImage? {
        guard let view = contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap.cgImage
    }

    private func open(below button: NSStatusBarButton) {
        guard let buttonWindow = button.window, let screen = buttonWindow.screen else { return }
        let content = makeContent()
        contentView = content
        let size = content.fittingSize
        icon = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let area = screen.visibleFrame
        let x = min(max(icon.midX - size.width / 2, area.minX + Self.gap), area.maxX - size.width - Self.gap)
        setFrame(NSRect(x: x, y: icon.minY - Self.gap - size.height, width: size.width, height: size.height), display: true)
        let picture = snapshot()
        // Even in a hidden window the ghost would start moving. Taken out, it waits in the pose of the picture.
        contentView = nil
        playGenie(.opening, with: picture) { [weak self] in
            self?.contentView = content
            self?.makeKeyAndOrderFront(nil)
        }
    }
}
