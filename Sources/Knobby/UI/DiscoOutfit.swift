import SwiftUI

/// What the ghost wears to dance: star sunglasses and an open sequin shirt with a gold medallion.
/// Drawn in the ghost's own coordinates, on top of its body.
enum DiscoOutfit {
    static func drawShirt(in context: inout GraphicsContext, body: Path, time: Double) {
        var shirt = context
        shirt.clip(to: body)

        var fabric = Path()
        fabric.addLines([
            CGPoint(x: -32, y: 5), CGPoint(x: -15, y: 9), CGPoint(x: 0, y: 30),
            CGPoint(x: 15, y: 9), CGPoint(x: 32, y: 5), CGPoint(x: 32, y: 48), CGPoint(x: -32, y: 48),
        ])
        fabric.closeSubpath()
        shirt.fill(fabric, with: .color(Theme.tomato))

        for index in 0..<14 {
            let column = Double(index % 7)
            let row = Double(index / 7)
            let sequin = CGPoint(x: -26 + column * 8.6, y: 21 + row * 9 + abs(column - 3) * -2)
            guard fabric.contains(sequin) else { continue }
            let glint = 0.5 + 0.5 * sin(time * 6 + Double(index) * 2.3)
            shirt.fill(
                Path(ellipseIn: CGRect(x: sequin.x - 1.5, y: sequin.y - 1.5, width: 3, height: 3)),
                with: .color(Theme.knobTop.opacity(glint))
            )
        }

        for side in [-1.0, 1.0] {
            var collar = Path()
            collar.addLines([
                CGPoint(x: side * 13, y: 7), CGPoint(x: side * 28, y: 6),
                CGPoint(x: side * 21, y: 21), CGPoint(x: side * 6, y: 20),
            ])
            collar.closeSubpath()
            shirt.fill(collar, with: .color(Theme.phone))
            shirt.stroke(collar, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
        }

        let medallion = Path(ellipseIn: CGRect(x: -4, y: 16, width: 8, height: 8))
        shirt.fill(medallion, with: .color(Theme.phone))
        shirt.stroke(medallion, with: .color(Theme.screen), lineWidth: 1.8)
    }

    static func drawSunglasses(in context: inout GraphicsContext) {
        var bridge = Path()
        bridge.move(to: CGPoint(x: -5, y: -14))
        bridge.addLine(to: CGPoint(x: 5, y: -14))
        context.stroke(bridge, with: .color(Theme.phone), lineWidth: 3)

        for x in [-12.0, 12.0] {
            let frame = star(center: CGPoint(x: x, y: -13), radius: 12.5)
            context.stroke(frame, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 3.5, lineJoin: .round))
            context.fill(frame, with: .color(Theme.phone))
            context.fill(star(center: CGPoint(x: x, y: -13), radius: 8), with: .color(Theme.screen))

            var shine = Path()
            shine.move(to: CGPoint(x: x - 2.5, y: -13))
            shine.addLine(to: CGPoint(x: x + 0.5, y: -16))
            context.stroke(shine, with: .color(Theme.knobTop), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
    }

    private static func star(center: CGPoint, radius: Double) -> Path {
        var path = Path()
        path.addLines((0..<10).map { point in
            let angle = Double(point) * .pi / 5 - .pi / 2
            let reach = point.isMultiple(of: 2) ? radius : radius * 0.56
            return CGPoint(x: center.x + cos(angle) * reach, y: center.y + sin(angle) * reach)
        })
        path.closeSubpath()
        return path
    }
}
