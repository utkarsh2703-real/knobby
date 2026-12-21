import SwiftUI

/// The disco around the dancing ghost: a mirror ball on a string, its lights, and a glowing floor.
struct DiscoSceneView: View {
    static let size = CGSize(width: 156, height: 98)

    private static let ballRadius = 17.0
    private static let ballCenter = CGPoint(x: 130, y: 36)
    private static let lights = [Theme.tomato, Theme.phone, Theme.girlfriend, Theme.discoBlue]

    let presence: Double
    let time: Double

    var body: some View {
        Canvas { context, _ in
            // The ball comes down from above the screen.
            let ball = CGPoint(x: Self.ballCenter.x, y: Self.ballCenter.y - (1 - presence) * 70)
            context.opacity = presence
            drawBeams(in: &context, from: ball)
            drawFloor(in: &context)
            drawSpots(in: &context)
            context.opacity = 1
            drawBall(in: &context, at: ball)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }

    private func drawBeams(in context: inout GraphicsContext, from ball: CGPoint) {
        for (index, color) in Self.lights.enumerated() {
            let floorX = 10 + Double(index) * 34 + sin(time * 0.9 + Double(index) * 1.7) * 16
            var beam = Path()
            beam.addLines([ball, CGPoint(x: floorX - 11, y: 95), CGPoint(x: floorX + 11, y: 95)])
            beam.closeSubpath()
            context.fill(beam, with: .color(color.opacity(0.16)))
        }
    }

    /// Two rows of tiles that swap colours on every beat.
    private func drawFloor(in context: inout GraphicsContext) {
        let beat = Int(time * DanceMove.beatsPerSecond)
        let columns = 6
        for row in 0..<2 {
            let top = floorEdge(row: row)
            let bottom = floorEdge(row: row + 1)
            for column in 0..<columns {
                let left = Double(column) / Double(columns)
                let right = Double(column + 1) / Double(columns)
                var tile = Path()
                tile.addLines([
                    CGPoint(x: top.minX + left * top.width + 0.8, y: top.y + 0.8),
                    CGPoint(x: top.minX + right * top.width - 0.8, y: top.y + 0.8),
                    CGPoint(x: bottom.minX + right * bottom.width - 0.8, y: bottom.y - 0.8),
                    CGPoint(x: bottom.minX + left * bottom.width + 0.8, y: bottom.y - 0.8),
                ])
                tile.closeSubpath()
                let light = (column + row * 2 + beat) % Self.lights.count
                let isBright = (column + row + beat).isMultiple(of: 2)
                context.fill(tile, with: .color(Self.lights[light].opacity(isBright ? 0.9 : 0.35)))
            }
        }
    }

    /// The floor is wider at the front, so it looks like it lies flat.
    private func floorEdge(row: Int) -> (minX: Double, width: Double, y: Double) {
        let depth = Double(row)
        return (minX: 20 - depth * 6, width: 88 + depth * 12, y: 82 + depth * 7)
    }

    /// Dots of light the ball throws around the room.
    private func drawSpots(in context: inout GraphicsContext) {
        for index in 0..<9 {
            let seed = Double(index)
            let x = (seed * 37 + time * 14).truncatingRemainder(dividingBy: Self.size.width)
            let y = 10 + (seed * 23).truncatingRemainder(dividingBy: 62)
            let edgeFade = sin(x / Self.size.width * .pi)
            let twinkle = 0.45 + 0.35 * sin(time * 3 + seed * 2)
            let spot = Path(ellipseIn: CGRect(x: x - 2.5, y: y - 1.8, width: 5, height: 3.6))
            context.fill(spot, with: .color(Self.lights[index % Self.lights.count].opacity(edgeFade * twinkle)))
        }
    }

    private func drawBall(in context: inout GraphicsContext, at center: CGPoint) {
        var string = Path()
        string.move(to: CGPoint(x: center.x, y: 0))
        string.addLine(to: center)
        context.stroke(string, with: .color(Theme.mutedText), lineWidth: 1.5)

        let radius = Self.ballRadius
        let outline = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        context.fill(outline, with: .color(Theme.mutedText))

        // Mirrors sit on circles of latitude and drift sideways as the ball spins.
        let rows = 7
        let mirrorsAcross = 7
        for row in 0..<rows {
            let latitude = (Double(row) + 0.5) / Double(rows) * .pi - .pi / 2
            let y = center.y + sin(latitude) * radius
            let rowRadius = cos(latitude) * radius
            let spin = (time * 0.9).truncatingRemainder(dividingBy: 1)
            for column in 0..<mirrorsAcross {
                let across = (Double(column) + spin) / Double(mirrorsAcross)
                let longitude = across * .pi - .pi / 2
                let width = cos(longitude) * rowRadius * .pi / Double(mirrorsAcross) - 0.8
                guard width > 0.4 else { continue }
                let x = center.x + sin(longitude) * rowRadius
                let mirror = Path(CGRect(x: x - width / 2, y: y - 1.9, width: width, height: 3.8))
                let glint = 0.55 + 0.45 * sin(time * 4 + Double(row * 5 + column * 3))
                context.fill(mirror, with: .color(Theme.knobTop.opacity(0.3 + 0.7 * glint)))
            }
        }

        var sparkle = Path()
        let shine = CGPoint(x: center.x - 8, y: center.y - 9)
        let reach = 5 + sin(time * 5) * 2.5
        sparkle.move(to: CGPoint(x: shine.x - reach, y: shine.y))
        sparkle.addLine(to: CGPoint(x: shine.x + reach, y: shine.y))
        sparkle.move(to: CGPoint(x: shine.x, y: shine.y - reach))
        sparkle.addLine(to: CGPoint(x: shine.x, y: shine.y + reach))
        context.stroke(sparkle, with: .color(.white), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
    }
}
