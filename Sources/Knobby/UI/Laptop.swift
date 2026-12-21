import SwiftUI

/// The laptop the ghost watches videos on.
struct Laptop: Equatable, Sendable {
    static let position = CGPoint(x: 121, y: 58)

    /// 0 when put away, 1 when fully open.
    private(set) var openness = 0.0

    /// `smoothing` is how much of the remaining distance to cover, from 0 to 1.
    mutating func step(isWatching: Bool, smoothing: Double) {
        let goal = isWatching ? 1.0 : 0
        openness += (goal - openness) * smoothing
        if abs(goal - openness) < 0.005 { openness = goal }
    }
}

/// Draws the laptop with a small cartoon playing: a sun crossing the sky behind rolling hills.
struct LaptopView: View {
    /// Seconds until the cartoon starts over.
    private static let videoLength = 12.0

    let openness: Double
    let time: Double

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: 56)
            context.opacity = min(1, openness * 3)

            var lid = context
            lid.scaleBy(x: 1, y: max(0.02, openness))
            drawLid(in: &lid)
            drawBase(in: &context)
        }
        .frame(width: 88, height: 74)
        .accessibilityHidden(true)
    }

    private func drawLid(in context: inout GraphicsContext) {
        let shell = Path(roundedRect: CGRect(x: -34, y: -50, width: 68, height: 51), cornerRadius: 6)
        context.fill(shell, with: .color(Theme.hardwareEdge))

        let screen = CGRect(x: -30, y: -46, width: 60, height: 42)
        context.clip(to: Path(roundedRect: screen, cornerRadius: 3))
        context.fill(Path(screen), with: .color(Theme.girlfriend))

        let progress = (time / Self.videoLength).truncatingRemainder(dividingBy: 1)
        let sun = CGPoint(x: -36 + progress * 72, y: -22 - sin(progress * .pi) * 14)
        context.fill(Path(ellipseIn: CGRect(x: sun.x - 6, y: sun.y - 6, width: 12, height: 12)), with: .color(Theme.phone))

        drawHills(in: &context, height: -20, speed: 0.8, color: Theme.highlight)
        drawHills(in: &context, height: -14, speed: 1.6, color: Theme.shellShadow)

        // The player's progress bar.
        context.fill(Path(CGRect(x: -30, y: -7, width: 60, height: 3)), with: .color(Theme.screen))
        context.fill(Path(CGRect(x: -30, y: -7, width: 60 * progress, height: 3)), with: .color(Theme.tomato))
    }

    private func drawHills(in context: inout GraphicsContext, height: Double, speed: Double, color: Color) {
        var hills = Path()
        hills.move(to: CGPoint(x: -30, y: 0))
        for x in stride(from: -30.0, through: 30, by: 4) {
            hills.addLine(to: CGPoint(x: x, y: height + sin(x * 0.13 + time * speed) * 4))
        }
        hills.addLine(to: CGPoint(x: 30, y: 0))
        context.fill(hills, with: .color(color))
    }

    private func drawBase(in context: inout GraphicsContext) {
        var base = Path()
        base.move(to: CGPoint(x: -34, y: 1))
        base.addLine(to: CGPoint(x: 34, y: 1))
        base.addLine(to: CGPoint(x: 41, y: 11))
        base.addLine(to: CGPoint(x: -41, y: 11))
        base.closeSubpath()
        context.fill(base, with: .color(Theme.cream))
        context.stroke(base, with: .color(Theme.cream), style: StrokeStyle(lineWidth: 3, lineJoin: .round))

        for row in 0..<2 {
            var keys = Path()
            let y = 3.5 + Double(row) * 3
            let reach = 28 + Double(row) * 2
            keys.move(to: CGPoint(x: -reach, y: y))
            keys.addLine(to: CGPoint(x: reach, y: y))
            context.stroke(keys, with: .color(Theme.hardwareEdge), style: StrokeStyle(lineWidth: 1.8, dash: [3.5, 1.5]))
        }
    }
}
