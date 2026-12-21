import SwiftUI

/// Draws the ghost mascot using `Canvas`, matching the SVG in Design/reference.html.
struct GhostView: View {
    let pose: GhostPose

    var body: some View {
        Canvas { context, size in
            let scaleX = size.width / 120
            let scaleY = size.height / 108
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scaleX, y: scaleY)

            let t = pose.animationTime
            let loudness = min(1.3, pose.loudness)
            let isLoud = pose.loudness > 1.0
            let isSleeping = pose.expression == .sleeping
            let isStraining = pose.expression == .straining
            let beat = isSleeping ? 0 : abs(sin(t * (isLoud ? 8 : 4.5))) * min(1, pose.loudness)

            if !pose.isAtBar {
                let shadowRect = CGRect(x: -24, y: 45, width: 48, height: 6)
                context.fill(Path(ellipseIn: shadowRect), with: .color(.black))
            }

            let wobbleX = isStraining ? sin(t * 22) * 2 : 0
            let bobY = isSleeping
                ? 6 + sin(t * 1.6)
                : (pose.isAtBar ? 0 : sin(t * 2.2) * 4 - 3)
            let rotationDegrees = isSleeping
                ? -5
                : pose.leanDegrees + (isStraining ? 0 : sin(t * (isLoud ? 8 : 3)) * (2 + loudness * 4))

            var bodyContext = context
            bodyContext.translateBy(x: wobbleX, y: bobY)
            bodyContext.rotate(by: .degrees(rotationDegrees))

            let armLift = isSleeping ? 10 : -loudness * 16 - beat * 8

            if pose.grip < 0.5 {
                drawArm(in: &bodyContext, side: -1, armLift: armLift)
                drawArm(in: &bodyContext, side: 1, armLift: armLift)
            }

            drawBodySheet(in: &bodyContext, time: t)
            drawEye(in: &bodyContext, x: -11, time: t, isSleeping: isSleeping, isStraining: isStraining)
            drawEye(in: &bodyContext, x: 11, time: t, isSleeping: isSleeping, isStraining: isStraining)
            drawMouth(in: &bodyContext, loudness: loudness, beat: beat, isSleeping: isSleeping, isStraining: isStraining)
            drawCheeks(in: &bodyContext)
            drawHeadphones(in: &bodyContext)

            if pose.hasCallMic {
                drawMicrophone(in: &bodyContext)
            }

            if pose.grip >= 0.5 {
                drawArm(in: &bodyContext, side: -pose.direction, armLift: armLift)
                drawArm(in: &bodyContext, side: pose.direction, armLift: armLift)
            }

            if !pose.isAtBar && (isSleeping || !pose.hasCallMic) {
                drawFloatingSymbols(in: &context, time: t, loudness: loudness, isLoud: isLoud, isSleeping: isSleeping)
            }
        }
        .frame(width: 104, height: 94)
        .accessibilityHidden(true)
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }

    private func drawArm(in context: inout GraphicsContext, side: Double, armLift: Double) {
        let dir = pose.direction
        let hx = lerp(side * 42, -dir * 34, pose.grip)
        let hy = lerp(8 + armLift, 12 + side * 3, pose.grip)
        let sx = lerp(side * 27, -dir * (side == dir ? 4 : 24), pose.grip)

        var path = Path()
        path.move(to: CGPoint(x: sx, y: 7))
        path.addQuadCurve(
            to: CGPoint(x: hx, y: hy),
            control: CGPoint(x: (sx + hx) / 2, y: (7 + hy) / 2 + 4)
        )

        context.stroke(path, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 13, lineCap: .round, lineJoin: .round))
        context.stroke(path, with: .color(Theme.cream), style: StrokeStyle(lineWidth: 8.5, lineCap: .round, lineJoin: .round))
    }

    private func drawBodySheet(in context: inout GraphicsContext, time: Double) {
        var path = Path()
        path.move(to: CGPoint(x: -29, y: 32))
        path.addLine(to: CGPoint(x: -29, y: -8))
        path.addQuadCurve(to: CGPoint(x: 0, y: -38), control: CGPoint(x: -29, y: -38))
        path.addQuadCurve(to: CGPoint(x: 29, y: -8), control: CGPoint(x: 29, y: -38))
        path.addLine(to: CGPoint(x: 29, y: 32))

        for i in 0..<4 {
            let x = 29 - Double(i) * 14.5
            let c1 = CGPoint(x: x - 3.6, y: 42 + sin(time * 4 + Double(i)) * 3)
            let mid = CGPoint(x: x - 7.25, y: 33 + sin(time * 4 + Double(i * 2)) * 3)
            // Reflect c1 across mid to match SVG's smooth quadratic (`T`) command.
            let c2 = CGPoint(x: 2 * mid.x - c1.x, y: 2 * mid.y - c1.y)
            let end = CGPoint(x: x - 14.5, y: 32)
            path.addQuadCurve(to: mid, control: c1)
            path.addQuadCurve(to: end, control: c2)
        }
        path.closeSubpath()

        context.stroke(path, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
        context.fill(path, with: .color(Theme.cream))
    }

    private func drawEye(
        in context: inout GraphicsContext,
        x: Double,
        time: Double,
        isSleeping: Bool,
        isStraining: Bool
    ) {
        let stroke = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)

        if isSleeping {
            var path = Path()
            path.move(to: CGPoint(x: x - 6, y: -12))
            path.addQuadCurve(to: CGPoint(x: x + 6, y: -12), control: CGPoint(x: x, y: -7))
            context.stroke(path, with: .color(Theme.screen), style: stroke)
            return
        }

        if isStraining {
            var path = Path()
            if x < 0 {
                path.move(to: CGPoint(x: x - 5, y: -17))
                path.addLine(to: CGPoint(x: x + 5, y: -13))
                path.move(to: CGPoint(x: x - 5, y: -9))
                path.addLine(to: CGPoint(x: x + 5, y: -13))
            } else {
                path.move(to: CGPoint(x: x - 5, y: -13))
                path.addLine(to: CGPoint(x: x + 5, y: -17))
                path.move(to: CGPoint(x: x - 5, y: -13))
                path.addLine(to: CGPoint(x: x + 5, y: -9))
            }
            context.stroke(path, with: .color(Theme.screen), style: stroke)
            return
        }

        let isBlinking = (time + 1).truncatingRemainder(dividingBy: 3.4) < 0.12
        let blinkScale = isBlinking ? 0.1 : 1.0
        let lookOffset = pose.isAtBar ? pose.direction * 2.2 : 1.6

        let outerRect = CGRect(
            x: x - 6,
            y: -13 - 6.8 * blinkScale,
            width: 12,
            height: 13.6 * blinkScale
        )
        context.fill(Path(ellipseIn: outerRect), with: .color(Theme.screen))

        let pupilRect = CGRect(
            x: x + lookOffset - 2.2,
            y: -13 - 2.4 * blinkScale - 2.2 * blinkScale,
            width: 4.4,
            height: 4.4 * blinkScale
        )
        context.fill(Path(ellipseIn: pupilRect), with: .color(Theme.cream))
    }

    private func drawMouth(
        in context: inout GraphicsContext,
        loudness: Double,
        beat: Double,
        isSleeping: Bool,
        isStraining: Bool
    ) {
        let stroke = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)

        if isSleeping {
            var path = Path()
            path.move(to: CGPoint(x: -4, y: 1))
            path.addQuadCurve(to: CGPoint(x: 4, y: 1), control: CGPoint(x: 0, y: 3))
            context.stroke(path, with: .color(Theme.screen), style: stroke)
            return
        }

        if isStraining {
            var path = Path()
            path.move(to: CGPoint(x: -5, y: 2))
            path.addQuadCurve(to: CGPoint(x: 5, y: 2), control: CGPoint(x: 0, y: -3))
            context.stroke(path, with: .color(Theme.screen), style: stroke)
            return
        }

        let rx = 3.5 + loudness * 3
        let ry = 2 + loudness * 5 + beat * 4
        let mouthRect = CGRect(x: -rx, y: 2 - ry, width: rx * 2, height: ry * 2)
        context.fill(Path(ellipseIn: mouthRect), with: .color(Theme.screen))

        if loudness > 0.5 {
            let trx = 3 + loudness
            let try_ = 2.0
            let tongueRect = CGRect(x: -trx, y: 5 + loudness * 3 - try_, width: trx * 2, height: try_ * 2)
            context.fill(Path(ellipseIn: tongueRect), with: .color(Theme.tomato))
        }
    }

    private func drawCheeks(in context: inout GraphicsContext) {
        for cx in [-20.0, 20.0] {
            let rect = CGRect(x: cx - 4.5, y: -5, width: 9, height: 6)
            context.fill(Path(ellipseIn: rect), with: .color(Theme.cheek))
        }
    }

    private func drawHeadphones(in context: inout GraphicsContext) {
        var band = Path()
        band.move(to: CGPoint(x: -30, y: -9))
        band.addQuadCurve(to: CGPoint(x: 0, y: -41), control: CGPoint(x: -30, y: -41))
        band.addQuadCurve(to: CGPoint(x: 30, y: -9), control: CGPoint(x: 30, y: -41))

        context.stroke(band, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 8, lineCap: .round))
        context.stroke(band, with: .color(Theme.tomato), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))

        for x in [-37.0, 24.0] {
            let cup = Path(roundedRect: CGRect(x: x, y: -18, width: 13, height: 21), cornerRadius: 6)
            context.fill(cup, with: .color(Theme.tomato))
            context.stroke(cup, with: .color(Theme.screen), lineWidth: 2)
        }
    }

    private func drawMicrophone(in context: inout GraphicsContext) {
        var boom = Path()
        boom.move(to: CGPoint(x: -30, y: 3))
        boom.addQuadCurve(to: CGPoint(x: -12, y: 11), control: CGPoint(x: -27, y: 13))
        context.stroke(boom, with: .color(Theme.tomato), style: StrokeStyle(lineWidth: 3, lineCap: .round))

        let tip = CGRect(x: -14.5, y: 8, width: 7, height: 6)
        context.fill(Path(ellipseIn: tip), with: .color(Theme.tomato))
    }

    private func drawFloatingSymbols(
        in context: inout GraphicsContext,
        time: Double,
        loudness: Double,
        isLoud: Bool,
        isSleeping: Bool
    ) {
        let symbol = isSleeping ? "z" : "♪"
        let color = isSleeping ? Theme.mutedText : Theme.tomato
        let fontSize: CGFloat = isLoud ? 17 : 13

        for i in 0..<3 {
            let phase = (time * 0.45 + Double(i) / 3.0).truncatingRemainder(dividingBy: 1.0)
            let x = (i % 2 == 1 ? -1.0 : 1.0) * (42 + phase * 7)
            let y = -10 - phase * 32
            let opacity = sin(phase * .pi) * (isSleeping ? 1 : loudness)
            guard opacity > 0.01 else { continue }

            let text = Text(symbol)
                .font(Theme.rounded(fontSize, weight: .heavy))
                .foregroundColor(color.opacity(opacity))
            context.draw(text, at: CGPoint(x: x, y: y), anchor: .center)
        }
    }
}
