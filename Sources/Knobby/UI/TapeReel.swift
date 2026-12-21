import SwiftUI

/// The spinning hub in the middle of the knob, kept apart so the knob itself does not redraw with it.
struct TapeReel: View {
    /// Matches the scale of the knob it sits on.
    let scale: CGFloat
    let stage: GhostStage

    var body: some View {
        ReelFace(scale: scale)
            .rotationEffect(.degrees(stage.reelAngle))
            .allowsHitTesting(false)
    }
}

private struct ReelFace: View {
    let scale: CGFloat

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)
            context.fill(
                Path(ellipseIn: CGRect(x: -37, y: -37, width: 74, height: 74)),
                with: .color(Theme.screen)
            )

            for radius in [33.0, 29.0, 25.0] {
                let rect = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
                context.stroke(Path(ellipseIn: rect), with: .color(Theme.tapeGroove), lineWidth: 1)
            }

            context.fill(
                Path(ellipseIn: CGRect(x: -20, y: -20, width: 40, height: 40)),
                with: .color(Theme.cream)
            )
            context.fill(
                Path(ellipseIn: CGRect(x: -12, y: -12, width: 24, height: 24)),
                with: .color(Theme.screen)
            )

            for i in 0..<6 {
                var toothContext = context
                toothContext.rotate(by: .degrees(Double(i) * 60))
                let tooth = Path(roundedRect: CGRect(x: -2, y: -13, width: 4, height: 6), cornerRadius: 1)
                toothContext.fill(tooth, with: .color(Theme.cream))
            }

            var sheen = Path()
            sheen.addArc(
                center: .zero,
                radius: 33,
                startAngle: .degrees(180),
                endAngle: .degrees(225),
                clockwise: false
            )
            context.stroke(
                sheen,
                with: .color(Theme.tapeSheen),
                style: StrokeStyle(lineWidth: 3, lineCap: .round)
            )
        }
        .frame(width: 74 * scale, height: 74 * scale)
    }
}
