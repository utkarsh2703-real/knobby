import KnobbyCore
import SwiftUI

/// Bass, middle and treble sliders for the user's own mix.
struct ToneFaders: View {
    let tone: Tone
    let onChange: (Tone) -> Void
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                pill("Tapes", symbol: "chevron.left", action: onBack)
                Spacer()
                pill("Reset", symbol: nil) { onChange(.normal) }
            }
            HStack(spacing: 0) {
                fader("Bass", \.bass)
                fader("Middle", \.middle)
                fader("Treble", \.treble)
            }
        }
        .padding(4)
    }

    private func fader(_ name: String, _ level: WritableKeyPath<Tone, Int>) -> some View {
        Fader(name: name, level: tone[keyPath: level]) { value in
            var next = tone
            next[keyPath: level] = value
            onChange(next)
        }
        .frame(maxWidth: .infinity)
    }

    private func pill(_ title: String, symbol: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let symbol { Image(systemName: symbol).font(.system(size: 10, weight: .heavy)) }
                Text(title)
            }
            .font(Theme.rounded(13))
            .foregroundStyle(Theme.rowText)
            .padding(.horizontal, 11)
            .frame(height: 26)
            .background(Theme.rowBackground, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct Fader: View {
    private static let capHeight: CGFloat = 24

    let name: String
    let level: Int
    let onChange: (Int) -> Void

    /// The level when the drag began, so grabbing the cap never makes it jump.
    @State private var startLevel: Int?

    private var range: ClosedRange<Int> { Tone.range }
    private var label: String { level > 0 ? "+\(level)" : "\(level)" }

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(Theme.rounded(14))
                .monospacedDigit()
                .foregroundStyle(level == 0 ? Theme.secondaryText : Theme.highlight)

            GeometryReader { geometry in
                let travel = max(geometry.size.height - Self.capHeight, 1)
                let offset = travel * CGFloat(range.upperBound - level) / CGFloat(range.count - 1)

                ZStack(alignment: .top) {
                    Capsule().fill(Theme.rowHover).frame(width: 10)
                    // Marks where the sound is unchanged.
                    Capsule().fill(Theme.rowHover)
                        .frame(width: 36, height: 3)
                        .offset(y: geometry.size.height / 2 - 1.5)
                    Capsule().fill(Theme.tomato)
                        .frame(width: 10, height: abs(offset - travel / 2))
                        .offset(y: min(offset, travel / 2) + Self.capHeight / 2)
                    cap.offset(y: offset)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let start = startLevel ?? level
                            startLevel = start
                            let change = -value.translation.height / travel * CGFloat(range.count - 1)
                            let next = min(max(start + Int(change.rounded()), range.lowerBound), range.upperBound)
                            if next != level { onChange(next) }
                        }
                        .onEnded { _ in startLevel = nil }
                )
            }

            Text(name)
                .font(Theme.rounded(13))
                .foregroundStyle(Theme.rowText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue("\(label) decibels")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onChange(min(level + 1, range.upperBound))
            case .decrement: onChange(max(level - 1, range.lowerBound))
            @unknown default: break
            }
        }
    }

    private var cap: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.hardwareEdge).offset(y: 3)
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.cream)
            Capsule().fill(Theme.tomato).frame(width: 24, height: 3)
        }
        .frame(width: 46, height: Self.capHeight - 3)
    }
}
