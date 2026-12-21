import SwiftUI

/// Draws a ghost using `Canvas`, matching the SVG in Design/reference.html.
struct GhostView: View {
    enum Character { case mascot, girlfriend }

    let pose: GhostPose
    var character = Character.mascot

    private var bodyColor: Color { character == .mascot ? Theme.cream : Theme.girlfriend }
    /// The side facing the other ghost: they stand mascot left, girlfriend right.
    private var inward: Double { character == .mascot ? 1 : -1 }

    var body: some View {
        Canvas { context, size in
            let scaleX = size.width / 120
            let scaleY = size.height / 108
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scaleX, y: scaleY)

            let t = pose.animationTime
            let loudness = mouthOpenness(at: t)
            let isLoud = !pose.isOnPhone && !pose.isWatching && pose.loudness > 1.0
            let isSleeping = pose.expression == .sleeping
            let isStraining = pose.expression == .straining
            let beat = isSleeping ? 0 : abs(sin(t * (isLoud ? 8 : 4.5))) * min(1, pose.loudness)

            let move = DanceMove(at: t)
            let dance = pose.dance

            if !pose.isAtBar {
                let shadowRect = CGRect(x: -24 + move.x * dance, y: 45, width: 48, height: 6)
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
            bodyContext.translateBy(x: wobbleX + move.x * dance, y: lerp(bobY, move.y, dance))
            bodyContext.rotate(by: .degrees(lerp(rotationDegrees, move.degrees, dance)))
            // Never quite zero, which could not be drawn.
            let turn = lerp(1, move.turn, dance)
            bodyContext.scaleBy(x: abs(turn) < 0.05 ? 0.05 : turn, y: 1)

            let armLift = isSleeping ? 10 : -loudness * 16 - beat * 8

            if pose.grip < 0.5, !pose.isWatching {
                let innerLift = lerp(armLift, move.rightLift, dance)
                let outerLift = lerp(armLift, move.leftLift, dance)
                drawArm(in: &bodyContext, side: inward, armLift: innerLift)
                if !pose.isOnPhone { drawArm(in: &bodyContext, side: -inward, armLift: outerLift) }
            }

            drawBodySheet(in: &bodyContext, time: t)
            if dance > 0.5, move.isJoyful {
                drawJoyfulEyes(in: &bodyContext)
            } else {
                drawEye(in: &bodyContext, x: -11, time: t, isSleeping: isSleeping, isStraining: isStraining)
                drawEye(in: &bodyContext, x: 11, time: t, isSleeping: isSleeping, isStraining: isStraining)
            }
            drawMouth(in: &bodyContext, loudness: loudness, beat: beat, isSleeping: isSleeping, isStraining: isStraining)
            drawCheeks(in: &bodyContext)
            switch character {
            case .mascot:
                // The headphones come off to make room for the phone.
                if !pose.isOnPhone { drawHeadphones(in: &bodyContext) }
            case .girlfriend:
                drawLashes(in: &bodyContext)
                drawBow(in: &bodyContext)
            }

            if pose.isOnPhone {
                drawPhone(in: &bodyContext)
            }
            if pose.isWatching {
                drawPopcorn(in: &bodyContext, time: t)
            }

            if pose.grip >= 0.5 {
                drawArm(in: &bodyContext, side: -pose.direction, armLift: armLift)
                drawArm(in: &bodyContext, side: pose.direction, armLift: armLift)
            }

            if pose.isOnPhone {
                // One set of hearts between them is enough.
                if character == .girlfriend { drawHearts(in: &context, time: t) }
            } else if !pose.isAtBar, !pose.isWatching {
                drawFloatingSymbols(in: &context, time: t, loudness: loudness, isLoud: isLoud, isSleeping: isSleeping)
            }
        }
        .frame(width: 104, height: 94)
        .accessibilityHidden(true)
    }

    /// On the phone the mouth follows the conversation, with popcorn it chews, otherwise it sings along.
    private func mouthOpenness(at time: Double) -> Double {
        if pose.isOnPhone { return pose.isTalking ? 0.35 + 0.4 * abs(sin(time * 9)) : 0 }
        if pose.isWatching { return 0.1 + 0.25 * abs(sin(time * 5)) }
        return min(1.3, pose.loudness)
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
        context.stroke(path, with: .color(bodyColor), style: StrokeStyle(lineWidth: 8.5, lineCap: .round, lineJoin: .round))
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
        context.fill(path, with: .color(bodyColor))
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
        let lookOffset = pose.isAtBar ? pose.direction * 2.2 : (pose.isOnPhone || pose.isWatching ? inward * 2.4 : 1.6)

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

    private func drawJoyfulEyes(in context: inout GraphicsContext) {
        var eyes = Path()
        for x in [-11.0, 11.0] {
            eyes.move(to: CGPoint(x: x - 6, y: -11))
            eyes.addQuadCurve(to: CGPoint(x: x + 6, y: -11), control: CGPoint(x: x, y: -21))
        }
        context.stroke(eyes, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 3, lineCap: .round))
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

        if pose.isOnPhone, !pose.isTalking {
            var smile = Path()
            smile.move(to: CGPoint(x: -5, y: 0))
            smile.addQuadCurve(to: CGPoint(x: 5, y: 0), control: CGPoint(x: 0, y: 7))
            context.stroke(smile, with: .color(Theme.screen), style: stroke)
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

    private func drawLashes(in context: inout GraphicsContext) {
        var lashes = Path()
        for side in [-1.0, 1.0] {
            lashes.move(to: CGPoint(x: side * 16, y: -17))
            lashes.addLine(to: CGPoint(x: side * 20.5, y: -20))
            lashes.move(to: CGPoint(x: side * 17, y: -13))
            lashes.addLine(to: CGPoint(x: side * 22, y: -14))
        }
        context.stroke(lashes, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }

    private func drawBow(in context: inout GraphicsContext) {
        var bow = context
        bow.translateBy(x: -13, y: -36)
        bow.rotate(by: .degrees(-18))

        for side in [-1.0, 1.0] {
            var loop = Path()
            loop.move(to: .zero)
            loop.addQuadCurve(to: CGPoint(x: side * 17, y: -10), control: CGPoint(x: side * 8, y: -13))
            loop.addQuadCurve(to: CGPoint(x: side * 17, y: 9), control: CGPoint(x: side * 21, y: 0))
            loop.addQuadCurve(to: .zero, control: CGPoint(x: side * 8, y: 11))
            bow.fill(loop, with: .color(Theme.tomato))
            bow.stroke(loop, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
        let knot = Path(ellipseIn: CGRect(x: -5, y: -5.5, width: 10, height: 11))
        bow.fill(knot, with: .color(Theme.highlight))
        bow.stroke(knot, with: .color(Theme.screen), lineWidth: 2.5)
    }

    /// An old-fashioned handset held to the outer ear, with the arm that holds it.
    private func drawPhone(in context: inout GraphicsContext) {
        let side = -inward
        var handle = Path()
        handle.move(to: CGPoint(x: side * 29, y: -23))
        handle.addQuadCurve(to: CGPoint(x: side * 24, y: 9), control: CGPoint(x: side * 49, y: -5))
        let caps = [CGPoint(x: side * 28, y: -22), CGPoint(x: side * 23, y: 8)].map { center in
            Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12))
        }

        context.stroke(handle, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 11, lineCap: .round))
        for cap in caps { context.stroke(cap, with: .color(Theme.screen), lineWidth: 4) }
        context.stroke(handle, with: .color(Theme.phone), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
        for cap in caps { context.fill(cap, with: .color(Theme.phone)) }

        var arm = Path()
        arm.move(to: CGPoint(x: side * 25, y: 19))
        arm.addQuadCurve(to: CGPoint(x: side * 38, y: -3), control: CGPoint(x: side * 41, y: 16))
        context.stroke(arm, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 12, lineCap: .round))
        context.stroke(arm, with: .color(bodyColor), style: StrokeStyle(lineWidth: 8, lineCap: .round))
    }

    /// A striped tub held in front, with one hand going back and forth to the mouth.
    private func drawPopcorn(in context: inout GraphicsContext, time: Double) {
        let outline = StrokeStyle(lineWidth: 2.5, lineJoin: .round)
        for (x, y) in [(-8.0, 14.0), (8, 14), (-3, 11), (4, 11)] {
            let puff = Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10))
            context.stroke(puff, with: .color(Theme.screen), style: outline)
            context.fill(puff, with: .color(Theme.phone))
        }

        var tub = Path()
        tub.addLines([CGPoint(x: -14, y: 16), CGPoint(x: 14, y: 16), CGPoint(x: 10, y: 37), CGPoint(x: -10, y: 37)])
        tub.closeSubpath()
        context.fill(tub, with: .color(Theme.knobTop))
        for x in [-9.0, 0, 9] {
            var stripe = Path()
            stripe.move(to: CGPoint(x: x, y: 16))
            stripe.addLine(to: CGPoint(x: x * 0.72, y: 37))
            context.stroke(stripe, with: .color(Theme.tomato), lineWidth: 4.5)
        }
        context.stroke(tub, with: .color(Theme.screen), style: outline)

        // 0 with the hand in the tub, 1 at the mouth.
        let reach = 0.5 - 0.5 * cos(time * 2.6)
        let hands = [
            (shoulder: CGPoint(x: -27, y: 14), hand: CGPoint(x: lerp(-13, -7, reach), y: lerp(13, 4, reach))),
            (shoulder: CGPoint(x: 27, y: 16), hand: CGPoint(x: 13, y: 26)),
        ]
        for (shoulder, hand) in hands {
            var arm = Path()
            arm.move(to: shoulder)
            arm.addQuadCurve(to: hand, control: CGPoint(x: shoulder.x, y: 27))
            context.stroke(arm, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 11, lineCap: .round))
            context.stroke(arm, with: .color(bodyColor), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        }
    }

    /// Hearts rising from between the two ghosts.
    private func drawHearts(in context: inout GraphicsContext, time: Double) {
        for i in 0..<2 {
            let phase = (time * 0.4 + Double(i) / 2).truncatingRemainder(dividingBy: 1)
            let heart = Text("♥")
                .font(Theme.rounded(12 + phase * 6, weight: .heavy))
                .foregroundColor(Theme.tomato.opacity(sin(phase * .pi)))
            let x = -50 + sin(time * 2 + Double(i) * 2) * 3
            context.draw(heart, at: CGPoint(x: x, y: -14 - phase * 28), anchor: .center)
        }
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
