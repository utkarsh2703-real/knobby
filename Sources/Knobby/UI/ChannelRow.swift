import AppKit
import KnobbyCore
import SwiftUI

/// One app channel row in the screen list.
/// Clicking only selects the row; dragging horizontally past 5 pt adjusts volume relatively.
struct ChannelRow: View {
    let channel: Channel
    let displayedPercent: Double
    let isSelected: Bool
    let reduceMotion: Bool
    let onSelect: () -> Void
    let onVolumeChanged: (Int) -> Void
    let onDragStateChanged: (Bool) -> Void

    @State private var isHovered = false
    @State private var dragStartPercent: Int?
    @State private var isDragging = false

    private static let stickerInset: CGFloat = 8
    private let cornerRadius: CGFloat = 10
    private var stickerSize: CGFloat { isSelected ? 34 : 28 }
    private var maximum: Double { Double(channel.maximum) }

    var body: some View {
        GeometryReader { geometry in
            let rowWidth = max(geometry.size.width, 1)
            let clampedPercent = min(max(displayedPercent, 0), maximum)
            let fillWidth = rowWidth * (clampedPercent / maximum)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(isHovered ? Theme.rowHover : Theme.rowBackground)

                labelLayer(color: isSelected ? .white : Theme.rowText)

                // Fill bar with subtle grip pill near its right edge.
                ZStack(alignment: .trailing) {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 0,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 5,
                        topTrailingRadius: 5,
                        style: .continuous
                    )
                    .fill(isSelected ? Theme.tomato : Theme.rowFill)

                    if fillWidth >= 12 {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(Theme.screen.opacity(0.5))
                            .frame(width: 4, height: 20)
                            .padding(.trailing, 4)
                    }
                }
                .frame(width: fillWidth)

                // Dark text clipped to the filled width so labels stay legible over both halves.
                labelLayer(color: Theme.screen)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: fillWidth)
                    }

                AppSticker(kind: channel.kind, id: channel.id, size: stickerSize)
                    .padding(.leading, Self.stickerInset)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Theme.tomato, lineWidth: 2.5)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if dragStartPercent == nil {
                            dragStartPercent = channel.volume.percent
                            onSelect()
                        }

                        let dx = value.translation.width
                        if !isDragging {
                            guard abs(dx) > 5 else { return }
                            isDragging = true
                            onDragStateChanged(true)
                        }

                        guard let startPercent = dragStartPercent else { return }
                        let step = NSEvent.modifierFlags.contains(.shift) ? 1.0 : 5.0
                        let raw = Double(startPercent) + (dx / rowWidth) * maximum
                        let snapped = Int((raw / step).rounded() * step)
                        let clamped = min(max(snapped, 0), channel.maximum)
                        if clamped != channel.volume.percent {
                            onVolumeChanged(clamped)
                        }
                    }
                    .onEnded { _ in
                        if isDragging {
                            onDragStateChanged(false)
                        }
                        isDragging = false
                        dragStartPercent = nil
                    }
            )
        }
        .frame(height: isSelected ? 50 : 40)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: isSelected)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(channel.name) volume")
        .accessibilityValue(accessibilityValueText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                onVolumeChanged(min(channel.maximum, channel.volume.percent + 5))
            case .decrement:
                onVolumeChanged(max(0, channel.volume.percent - 5))
            @unknown default:
                break
            }
        }
    }

    private func labelLayer(color: Color) -> some View {
        HStack(spacing: 8) {
            Text(channel.name)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 8)
            Text(percentLabel)
                .monospacedDigit()
        }
        .font(Theme.rounded(isSelected ? 19 : 16, weight: .heavy))
        .foregroundStyle(color)
        .padding(.leading, Self.stickerInset + stickerSize + 9)
        .padding(.trailing, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }

    private var percentLabel: String {
        displayedPercent < 1 ? "Muted" : "\(Int(displayedPercent.rounded()))%"
    }

    private var accessibilityValueText: String {
        if channel.isMuted || channel.volume.percent == 0 {
            return "Muted"
        }
        return "\(channel.volume.percent) percent"
    }
}
