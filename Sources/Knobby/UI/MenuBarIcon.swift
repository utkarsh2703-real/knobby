import AppKit
import SwiftUI

/// The app icon redrawn for the menu bar, with fewer and bolder shapes so it stays readable that small.
struct MenuBarIcon: View {
    private static let size: CGFloat = 19

    @MainActor static var image: NSImage {
        let renderer = ImageRenderer(content: MenuBarIcon())
        renderer.scale = 2
        let image = renderer.nsImage ?? NSImage()
        image.size = NSSize(width: size, height: size)
        image.accessibilityDescription = "Knobby"
        return image
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Theme.tomato)
            Circle().fill(Theme.cream).padding(1.5)
            Circle().fill(Theme.screen).padding(2.75)
            Canvas { context, _ in drawGhost(in: &context) }
        }
        .frame(width: Self.size, height: Self.size)
    }

    private func drawGhost(in context: inout GraphicsContext) {
        var body = Path()
        body.move(to: CGPoint(x: 5.75, y: 14))
        body.addLine(to: CGPoint(x: 5.75, y: 8.75))
        body.addArc(center: CGPoint(x: 9.5, y: 8.75), radius: 3.75, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        body.addLine(to: CGPoint(x: 13.25, y: 14))
        body.addLines([
            CGPoint(x: 13.25, y: 14), CGPoint(x: 12, y: 12.75), CGPoint(x: 10.75, y: 14),
            CGPoint(x: 9.5, y: 12.75), CGPoint(x: 8.25, y: 14), CGPoint(x: 7, y: 12.75), CGPoint(x: 5.75, y: 14),
        ])
        context.fill(body, with: .color(Theme.cream))

        for x in [8.0, 11.0] {
            context.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: 7.7, width: 1.6, height: 2.2)), with: .color(Theme.screen))
        }

        var band = Path()
        band.addArc(center: CGPoint(x: 9.5, y: 8.75), radius: 4.2, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        context.stroke(band, with: .color(Theme.tomato), lineWidth: 1.2)
        for x in [5.2, 13.8] {
            let cup = Path(roundedRect: CGRect(x: x - 1, y: 7.8, width: 2, height: 3.4), cornerRadius: 0.9)
            context.fill(cup, with: .color(Theme.tomato))
        }
    }
}
