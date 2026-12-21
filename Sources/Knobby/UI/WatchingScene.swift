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
                .position(x: 101, y: 39)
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

/// Draws the laptop with a video site open: a cartoon playing, its title, and more videos beside it.
struct LaptopView: View {
    /// Seconds until the cartoon starts over.
    private static let videoLength = 12.0
    private static let scale = 0.84
    private static let screen = CGRect(x: -31, y: -47, width: 62, height: 44)
    private static let player = CGRect(x: -28, y: -37, width: 38, height: 21)

    let openness: Double
    let time: Double

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: 56)
            context.scaleBy(x: Self.scale, y: Self.scale)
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

        context.clip(to: Path(roundedRect: Self.screen, cornerRadius: 3))
        context.fill(Path(Self.screen), with: .color(.white))
        drawTopBar(in: &context)
        drawPlayer(in: &context)
        drawDetails(in: &context)
        drawSuggestions(in: &context)
    }

    /// The site's red play badge, a search field and the account picture.
    private func drawTopBar(in context: inout GraphicsContext) {
        fill(CGRect(x: -28, y: -45, width: 9, height: 6), Theme.videoRed, radius: 1.8, in: &context)
        drawPlaySymbol(in: &context, center: CGPoint(x: -23.3, y: -42), size: 1.7)
        fill(CGRect(x: -12, y: -44.3, width: 26, height: 4.6), Theme.pageGray, radius: 2.3, in: &context)
        fill(CGRect(x: 23, y: -44.5, width: 5, height: 5), Theme.discoBlue, radius: 2.5, in: &context)
    }

    private func drawPlayer(in context: inout GraphicsContext) {
        let player = Self.player
        let progress = (time / Self.videoLength).truncatingRemainder(dividingBy: 1)

        var video = context
        video.clip(to: Path(roundedRect: player, cornerRadius: 2))
        video.fill(Path(player), with: .color(Theme.girlfriend))
        let sun = CGPoint(
            x: player.minX - 4 + progress * (player.width + 8),
            y: player.midY + 1 - sin(progress * .pi) * 7
        )
        fill(CGRect(x: sun.x - 3.5, y: sun.y - 3.5, width: 7, height: 7), Theme.phone, radius: 3.5, in: &video)
        drawHills(in: &video, height: -23, speed: 0.8, color: Theme.highlight)
        drawHills(in: &video, height: -20, speed: 1.6, color: Theme.shellShadow)

        let bar = CGRect(x: player.minX, y: player.maxY - 2, width: player.width, height: 2)
        video.fill(Path(bar), with: .color(.white.opacity(0.6)))
        video.fill(Path(CGRect(x: bar.minX, y: bar.minY, width: bar.width * progress, height: bar.height)), with: .color(Theme.videoRed))
    }

    /// The title, the channel and its red button.
    private func drawDetails(in context: inout GraphicsContext) {
        fill(CGRect(x: -28, y: -13.8, width: 31, height: 2.2), Theme.screen, radius: 1.1, in: &context)
        fill(CGRect(x: -28, y: -9.8, width: 4.6, height: 4.6), Theme.phone, radius: 2.3, in: &context)
        fill(CGRect(x: -21.5, y: -8.3, width: 13, height: 1.7), Theme.hardwareEdge, radius: 0.8, in: &context)
        fill(CGRect(x: 0, y: -9.8, width: 10, height: 4.4), Theme.videoRed, radius: 2.2, in: &context)
    }

    private func drawSuggestions(in context: inout GraphicsContext) {
        for (index, color) in [Theme.discoBlue, Theme.highlight, Theme.phone].enumerated() {
            let y = -37 + Double(index) * 11.5
            fill(CGRect(x: 13, y: y, width: 15, height: 7), color, radius: 1.5, in: &context)
            drawPlaySymbol(in: &context, center: CGPoint(x: 20.7, y: y + 3.5), size: 1.5)
            fill(CGRect(x: 13, y: y + 8.2, width: 11, height: 1.3), Theme.hardwareEdge, radius: 0.6, in: &context)
        }
    }

    private func fill(_ rect: CGRect, _ color: Color, radius: Double, in context: inout GraphicsContext) {
        context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
    }

    private func drawPlaySymbol(in context: inout GraphicsContext, center: CGPoint, size: Double) {
        var triangle = Path()
        triangle.addLines([
            CGPoint(x: center.x - size * 0.8, y: center.y - size),
            CGPoint(x: center.x + size, y: center.y),
            CGPoint(x: center.x - size * 0.8, y: center.y + size),
        ])
        triangle.closeSubpath()
        context.fill(triangle, with: .color(.white))
    }

    private func drawHills(in context: inout GraphicsContext, height: Double, speed: Double, color: Color) {
        let player = Self.player
        var hills = Path()
        hills.move(to: CGPoint(x: player.minX, y: player.maxY))
        for x in stride(from: player.minX, through: player.maxX, by: 2) {
            hills.addLine(to: CGPoint(x: x, y: height + sin(x * 0.2 + time * speed) * 2))
        }
        hills.addLine(to: CGPoint(x: player.maxX, y: player.maxY))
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
