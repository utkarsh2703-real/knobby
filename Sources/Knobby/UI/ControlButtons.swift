import SwiftUI

/// Hardware-style tactile buttons: minus/plus rocker (hold to repeat), Mute, Call, and Tone.
struct ControlButtons: View {
    let isMuted: Bool
    let isCallModeOn: Bool
    let hasSelection: Bool
    let isToneOpen: Bool
    /// False for the Mac's own row, which has no tone.
    let canOpenTone: Bool
    let onStep: (Int) -> Void
    let onToggleMute: () -> Void
    let onToggleCallMode: () -> Void
    let onToggleTone: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 3) {
                RepeatingHardwareButton(
                    radii: RectangleCornerRadii(topLeading: 24, bottomLeading: 24, bottomTrailing: 6, topTrailing: 6),
                    accessibilityLabel: "Down 1 percent",
                    isEnabled: hasSelection,
                    action: { onStep(-1) }
                ) {
                    MinusIcon()
                        .stroke(style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
                        .frame(width: 22, height: 22)
                }

                RepeatingHardwareButton(
                    radii: RectangleCornerRadii(topLeading: 6, bottomLeading: 6, bottomTrailing: 24, topTrailing: 24),
                    accessibilityLabel: "Up 1 percent",
                    isEnabled: hasSelection,
                    action: { onStep(1) }
                ) {
                    PlusIcon()
                        .stroke(style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
                        .frame(width: 22, height: 22)
                }
            }

            HStack(spacing: 8) {
                VStack(spacing: 10) {
                    ToggleHardwareButton(
                        isToggled: isMuted,
                        accessibilityLabel: "Mute selected app",
                        action: onToggleMute
                    ) {
                        MuteIcon()
                            .frame(width: 24, height: 24)
                    }
                    Text("Mute")
                        .font(Theme.rounded(13, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                }

                VStack(spacing: 10) {
                    ToggleHardwareButton(
                        isToggled: isCallModeOn,
                        accessibilityLabel: "Call mode",
                        action: onToggleCallMode
                    ) {
                        CallIcon()
                            .frame(width: 24, height: 24)
                    }
                    Text("Call")
                        .font(Theme.rounded(13, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                }
            }

            ToggleHardwareButton(isToggled: isToneOpen, accessibilityLabel: "Tone", action: onToggleTone) {
                HStack(spacing: 7) {
                    TapeIcon().frame(width: 26, height: 18)
                    Text("Tone").font(Theme.rounded(15))
                }
                .opacity(canOpenTone ? 1 : 0.35)
            }
            .disabled(!canOpenTone)
        }
        .frame(maxWidth: 124)
    }
}

// MARK: Hardware Button Primitives

private struct RepeatingHardwareButton<Icon: View>: View {
    let radii: RectangleCornerRadii
    let accessibilityLabel: String
    let isEnabled: Bool
    let action: () -> Void
    @ViewBuilder let icon: () -> Icon

    @State private var isPressed = false
    @State private var repeatTask: Task<Void, Never>?

    var body: some View {
        HardwareCap(
            shape: UnevenRoundedRectangle(cornerRadii: radii, style: .continuous),
            isPressed: isPressed,
            isToggled: false
        ) {
            icon()
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isPressed else { return }
                    isPressed = true
                    guard isEnabled else { return }
                    action()
                    repeatTask = Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        while !Task.isCancelled {
                            action()
                            try? await Task.sleep(for: .milliseconds(60))
                        }
                    }
                }
                .onEnded { _ in
                    stopRepeating()
                }
        )
        .onDisappear {
            stopRepeating()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            if isEnabled { action() }
        }
    }

    private func stopRepeating() {
        isPressed = false
        repeatTask?.cancel()
        repeatTask = nil
    }
}

private struct ToggleHardwareButton<Icon: View>: View {
    let isToggled: Bool
    let accessibilityLabel: String
    let action: () -> Void
    @ViewBuilder let icon: () -> Icon

    @State private var isPressed = false

    var body: some View {
        Button(action: action) {
            HardwareCap(
                shape: RoundedRectangle(cornerRadius: 24, style: .continuous),
                isPressed: isPressed,
                isToggled: isToggled
            ) {
                icon()
            }
        }
        .buttonStyle(PressTrackingButtonStyle(isPressed: $isPressed))
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(isToggled ? "On" : "Off")
    }
}

private struct PressTrackingButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                isPressed = pressed
            }
    }
}

private struct HardwareCap<S: InsettableShape, Content: View>: View {
    let shape: S
    let isPressed: Bool
    let isToggled: Bool
    @ViewBuilder let content: () -> Content

    private var isDown: Bool { isPressed || isToggled }

    var body: some View {
        ZStack {
            // 3D base lip + drop shadow underneath the cap.
            shape
                .fill(Theme.hardwareEdge)
                .offset(y: 6)
                .shadow(color: .black.opacity(isDown ? 0 : 0.25), radius: 3.5, y: 3)

            shape
                .fill(isToggled ? Theme.screen : Theme.cream)
                .overlay {
                    if !isDown {
                        shape
                            .stroke(.white.opacity(0.9), lineWidth: 2)
                            .offset(y: 1)
                            .mask(shape)
                    } else {
                        shape
                            .stroke(.black.opacity(0.2), lineWidth: 2)
                            .blur(radius: 1.5)
                            .offset(y: 1)
                            .mask(shape)
                    }
                }
                .overlay {
                    content()
                        .foregroundStyle(isToggled ? Theme.cream : Theme.screen)
                }
                .offset(y: isDown ? 5 : 0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .padding(.bottom, 6)
        .animation(.easeOut(duration: 0.08), value: isDown)
    }
}

// MARK: Button Icons

private struct MinusIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 22
        let sy = rect.height / 22
        var path = Path()
        path.move(to: CGPoint(x: 5 * sx, y: 11 * sy))
        path.addLine(to: CGPoint(x: 17 * sx, y: 11 * sy))
        return path
    }
}

private struct PlusIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 22
        let sy = rect.height / 22
        var path = Path()
        path.move(to: CGPoint(x: 5 * sx, y: 11 * sy))
        path.addLine(to: CGPoint(x: 17 * sx, y: 11 * sy))
        path.move(to: CGPoint(x: 11 * sx, y: 5 * sy))
        path.addLine(to: CGPoint(x: 11 * sx, y: 17 * sy))
        return path
    }
}

private struct MuteIcon: View {
    var body: some View {
        ZStack {
            SpeakerBody()
                .fill(style: FillStyle())
            MuteCross()
                .stroke(style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        }
    }

    private struct SpeakerBody: Shape {
        func path(in rect: CGRect) -> Path {
            let sx = rect.width / 24
            let sy = rect.height / 24
            var path = Path()
            path.move(to: CGPoint(x: 3 * sx, y: 9 * sy))
            path.addLine(to: CGPoint(x: 7 * sx, y: 9 * sy))
            path.addLine(to: CGPoint(x: 13 * sx, y: 4 * sy))
            path.addLine(to: CGPoint(x: 13 * sx, y: 20 * sy))
            path.addLine(to: CGPoint(x: 7 * sx, y: 15 * sy))
            path.addLine(to: CGPoint(x: 3 * sx, y: 15 * sy))
            path.closeSubpath()
            return path
        }
    }

    private struct MuteCross: Shape {
        func path(in rect: CGRect) -> Path {
            let sx = rect.width / 24
            let sy = rect.height / 24
            var path = Path()
            path.move(to: CGPoint(x: 17 * sx, y: 9 * sy))
            path.addLine(to: CGPoint(x: 22 * sx, y: 15 * sy))
            path.move(to: CGPoint(x: 22 * sx, y: 9 * sy))
            path.addLine(to: CGPoint(x: 17 * sx, y: 15 * sy))
            return path
        }
    }
}

private struct CallIcon: View {
    var body: some View {
        ZStack {
            Headband()
                .stroke(style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            EarCups()
                .stroke(style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }

    private struct Headband: Shape {
        func path(in rect: CGRect) -> Path {
            let sx = rect.width / 24
            let sy = rect.height / 24
            var path = Path()
            path.move(to: CGPoint(x: 4 * sx, y: 15 * sy))
            path.addLine(to: CGPoint(x: 4 * sx, y: 12 * sy))
            path.addArc(
                center: CGPoint(x: 12 * sx, y: 12 * sy),
                radius: 8 * sx,
                startAngle: .degrees(180),
                endAngle: .degrees(0),
                clockwise: false
            )
            path.addLine(to: CGPoint(x: 20 * sx, y: 15 * sy))
            return path
        }
    }

    private struct EarCups: Shape {
        func path(in rect: CGRect) -> Path {
            let sx = rect.width / 24
            let sy = rect.height / 24
            var path = Path()
            path.move(to: CGPoint(x: 5 * sx, y: 15 * sy))
            path.addLine(to: CGPoint(x: 5 * sx, y: 18 * sy))
            path.move(to: CGPoint(x: 19 * sx, y: 15 * sy))
            path.addLine(to: CGPoint(x: 19 * sx, y: 18 * sy))
            return path
        }
    }
}

private struct TapeIcon: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(lineWidth: 2.4)
            HStack(spacing: 5) {
                Circle().frame(width: 5.5, height: 5.5)
                Circle().frame(width: 5.5, height: 5.5)
            }
        }
    }
}
