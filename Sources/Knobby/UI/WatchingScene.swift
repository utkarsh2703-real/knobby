import SwiftUI

/// The table the ghost sits at, seen over its shoulder, with the laptop and popcorn on it.
struct DeskView: View {
    static let size = CGSize(width: 156, height: 98)

    let presence: Double
    let time: Double

    var body: some View {
        ZStack {
            Canvas { context, _ in
                drawTable(in: &context)
                drawPopcorn(in: &context)
            }
            LaptopView(openness: presence, time: time)
                .position(x: 90, y: 39)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .opacity(min(1, presence * 2))
        .offset(y: (1 - presence) * 24)
        .accessibilityHidden(true)
    }

    private func drawTable(in context: inout GraphicsContext) {
        for x in [18.0, 141.0] {
            context.fill(Path(CGRect(x: x, y: 76, width: 5, height: 19)), with: .color(Theme.woodShade))
        }
        var top = Path()
        top.addLines([CGPoint(x: 20, y: 57), CGPoint(x: 144, y: 57), CGPoint(x: 152, y: 74), CGPoint(x: 12, y: 74)])
        top.closeSubpath()
        context.fill(top, with: .color(Theme.wood))
        context.fill(Path(CGRect(x: 12, y: 74, width: 140, height: 5)), with: .color(Theme.woodShade))
    }

    private func drawPopcorn(in context: inout GraphicsContext) {
        for (x, y) in [(20.5, 52.0), (28, 52), (24, 49)] {
            let puff = Path(ellipseIn: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
            context.fill(puff, with: .color(Theme.phone))
            context.stroke(puff, with: .color(Theme.screen), lineWidth: 1)
        }
        var tub = Path()
        tub.addLines([CGPoint(x: 15, y: 53), CGPoint(x: 33, y: 53), CGPoint(x: 30.5, y: 68), CGPoint(x: 17.5, y: 68)])
        tub.closeSubpath()
        context.fill(tub, with: .color(Theme.knobTop))
        for x in [-6.0, 0, 6] {
            var stripe = Path()
            stripe.move(to: CGPoint(x: 24 + x, y: 53))
            stripe.addLine(to: CGPoint(x: 24 + x * 0.72, y: 68))
            context.stroke(stripe, with: .color(Theme.tomato), lineWidth: 3)
        }
    }
}

/// The back of the chair. Drawn over the ghost, because we look from behind.
struct ChairView: View {
    static let position = CGPoint(x: 54, y: 78)

    let presence: Double

    var body: some View {
        Canvas { context, _ in
            var frame = Path()
            for x in [6.0, 38.0] {
                frame.move(to: CGPoint(x: x, y: 4))
                frame.addLine(to: CGPoint(x: x, y: 33))
            }
            for y in [8.0, 15.0] {
                frame.move(to: CGPoint(x: 6, y: y))
                frame.addLine(to: CGPoint(x: 38, y: y))
            }
            var seat = Path()
            seat.move(to: CGPoint(x: 5, y: 23))
            seat.addLine(to: CGPoint(x: 39, y: 23))

            context.stroke(frame, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
            context.stroke(frame, with: .color(Theme.tomato), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            context.stroke(seat, with: .color(Theme.shellShadow), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
        .frame(width: 44, height: 36)
        .opacity(min(1, presence * 2))
        .offset(y: (1 - presence) * 24)
        .accessibilityHidden(true)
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
