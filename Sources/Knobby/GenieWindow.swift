import AppKit

/// Plays the genie effect with a picture of the player, in its own window over the real one.
@MainActor
final class GenieWindow: NSPanel {
    enum Direction { case opening, closing }

    private static let openingTime = 0.45
    private static let closingTime = 0.36

    private let picture: GenieView
    private var link: CADisplayLink?
    private var startedAt: CFTimeInterval?
    private var direction = Direction.opening
    private var completion: () -> Void = {}

    /// `player` and `icon` are in screen coordinates.
    init(image: CGImage, player: NSRect, icon: NSRect) {
        let area = player.union(icon)
        // The view's y points down, the screen's points up.
        func flipped(_ rect: NSRect) -> CGRect {
            CGRect(x: rect.minX - area.minX, y: area.maxY - rect.maxY, width: rect.width, height: rect.height)
        }
        let mouth = flipped(icon).insetBy(dx: icon.width * 0.3, dy: 0)
        picture = GenieView(image: image, warp: GenieWarp(panel: flipped(player), mouth: mouth))

        super.init(contentRect: area, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .popUpMenu
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        contentView = picture
    }

    func play(_ direction: Direction, completion: @escaping () -> Void) {
        self.direction = direction
        self.completion = completion
        picture.openness = direction == .opening ? 0 : 1
        orderFrontRegardless()
        let link = picture.displayLink(target: self, selector: #selector(tick))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        let start = startedAt ?? link.timestamp
        startedAt = start
        let duration = direction == .opening ? Self.openingTime : Self.closingTime
        let progress = min((link.timestamp - start) / duration, 1)
        picture.openness = direction == .opening ? progress : 1 - progress

        if progress == 1 {
            link.invalidate()
            self.link = nil
            completion()
        }
    }
}

/// The picture cut into thin rows, each moved and squeezed on its own.
final class GenieView: NSView {
    private static let rowHeight: CGFloat = 3

    private let warp: GenieWarp
    private let rows: [CALayer]

    var openness: CGFloat = 0 {
        didSet { arrangeRows() }
    }

    override var isFlipped: Bool { true }

    init(image: CGImage, warp: GenieWarp) {
        self.warp = warp
        let count = max(1, Int(warp.panel.height / Self.rowHeight))
        rows = (0..<count).map { index in
            let row = CALayer()
            row.contents = image
            row.contentsRect = CGRect(x: 0, y: CGFloat(index) / CGFloat(count), width: 1, height: 1 / CGFloat(count))
            // Soft edges would show as lines between the rows.
            row.edgeAntialiasingMask = []
            return row
        }
        super.init(frame: .zero)
        wantsLayer = true
        rows.forEach { layer?.addSublayer($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a nib") }

    private func arrangeRows() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let count = CGFloat(rows.count)
        for (index, row) in rows.enumerated() {
            let frame = warp.frame(from: CGFloat(index) / count, to: CGFloat(index + 1) / count, openness: openness)
            row.isHidden = frame == nil
            if let frame { row.frame = frame }
        }
        CATransaction.commit()
    }
}
