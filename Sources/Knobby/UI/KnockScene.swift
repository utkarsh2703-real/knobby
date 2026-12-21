import SwiftUI

/// What surrounds the knocking ghost: the dimmed list, its speech bubble and the rings on the glass.
struct KnockScene: View {
    static let message = "Too loud! Turn it down?"
    private static let listTop: CGFloat = 100
    private static let bubbleCenter = CGPoint(x: 164, y: 128)

    let knock: Knock

    var body: some View {
        ZStack {
            Theme.screen.opacity(0.93 * knock.presence)
                .padding(.top, Self.listTop)

            Text(Self.message)
                .font(Theme.rounded(17))
                .foregroundStyle(Theme.screen)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background {
                    SpeechBubble().fill(Theme.cream)
                }
                .scaleEffect(0.6 + 0.4 * knock.presence)
                .opacity(knock.presence)
                .position(Self.bubbleCenter)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.message)
    }
}

private struct SpeechBubble: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 16, style: .continuous)
        // Drawn the same way round as the bubble, or the overlap would show as a gap.
        path.move(to: CGPoint(x: rect.midX + 11, y: rect.maxY - 1))
        path.addLine(to: CGPoint(x: rect.midX + 2, y: rect.maxY + 11))
        path.addLine(to: CGPoint(x: rect.midX - 9, y: rect.maxY - 1))
        path.closeSubpath()
        return path
    }
}

/// The arm that knocks. The fist grows as it comes towards the glass.
enum KnockingArm {
    static func draw(in context: inout GraphicsContext, color: Color, fist: Double) {
        let hand = CGPoint(x: 41 - fist * 3, y: -4 + fist * 6)
        var arm = Path()
        arm.move(to: CGPoint(x: 26, y: 12))
        arm.addQuadCurve(to: hand, control: CGPoint(x: 44, y: 15))
        context.stroke(arm, with: .color(Theme.screen), style: StrokeStyle(lineWidth: 13, lineCap: .round))
        context.stroke(arm, with: .color(color), style: StrokeStyle(lineWidth: 8.5, lineCap: .round))

        let radius = 7.5 + fist * 4
        let ball = Path(ellipseIn: CGRect(x: hand.x - radius, y: hand.y - radius, width: radius * 2, height: radius * 2))
        context.fill(ball, with: .color(color))
        context.stroke(ball, with: .color(Theme.screen), lineWidth: 2.2)

        // Short lines around the fist, only while it touches the glass.
        guard fist > 0.6 else { return }
        var lines = Path()
        for degrees in stride(from: -80.0, through: 70, by: 37.5) {
            let angle = degrees * .pi / 180
            let near = radius + 4, far = radius + 9
            lines.move(to: CGPoint(x: hand.x + cos(angle) * near, y: hand.y + sin(angle) * near))
            lines.addLine(to: CGPoint(x: hand.x + cos(angle) * far, y: hand.y + sin(angle) * far))
        }
        context.stroke(lines, with: .color(Theme.phone), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
    }
}
