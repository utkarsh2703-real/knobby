import KnobbyCore
import SwiftUI

/// Takes the place of the app list: six cassettes, one of which opens the faders.
struct TapeShelf: View {
    let tape: Tape
    let tone: Tone
    let onPlay: (Tape) -> Void
    let onMix: (Tone) -> Void

    @State private var isMixing = false

    var body: some View {
        if isMixing {
            ToneFaders(tone: tone, onChange: onMix, onBack: { isMixing = false })
        } else {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach([0, 2, 4], id: \.self) { index in
                    GridRow {
                        cassette(Tape.allCases[index])
                        cassette(Tape.allCases[index + 1])
                    }
                }
            }
            // Room for the outline of the playing tape.
            .padding(2)
        }
    }

    private func cassette(_ item: Tape) -> some View {
        Button {
            onPlay(item)
            if item == .mine { isMixing = true }
        } label: {
            Cassette(name: item.name, isPlaying: item == tape, hasFaders: item == .mine)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name) tape")
        .accessibilityAddTraits(item == tape ? .isSelected : [])
    }
}

private struct Cassette: View {
    let name: String
    let isPlaying: Bool
    let hasFaders: Bool

    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                Text(name)
                if hasFaders { Image(systemName: "slider.vertical.3").font(.system(size: 11, weight: .heavy)) }
            }
            .font(Theme.rounded(15))
            .foregroundStyle(isPlaying ? .white : Theme.screen)

            HStack {
                reel
                Spacer(minLength: 0)
                reel
            }
            .padding(.horizontal, 6)
            .frame(width: 84, height: 24)
            .background(Theme.screen, in: Capsule())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isPlaying ? Theme.tomato : (isHovered ? Theme.knobTop : Theme.cream))
        }
        .overlay {
            if isPlaying {
                RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.phone, lineWidth: 2.5)
            }
        }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    private var reel: some View {
        Circle()
            .strokeBorder(Theme.cream, style: StrokeStyle(lineWidth: 4, dash: [3.2, 2]))
            .frame(width: 16, height: 16)
    }
}
