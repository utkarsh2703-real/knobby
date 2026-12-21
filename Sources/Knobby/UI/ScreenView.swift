import AppKit
import KnobbyCore
import SwiftUI

/// Dark recessed screen holding the big volume readout, ghost mascot, and scrolling app list.
struct ScreenView: View {
    let channels: [Channel]
    let selected: Channel?
    let isAudioBlocked: Bool
    let isTooLoud: Bool
    let isToneOpen: Bool
    /// The selected app's tape, and how it sounds.
    let tape: Tape
    let tone: Tone
    let stage: GhostStage
    let reduceMotion: Bool
    let onSelect: (String) -> Void
    let onPlayTape: (Tape) -> Void
    let onMix: (Tone) -> Void
    let onVolumeChanged: (String, Int) -> Void
    let onDragStateChanged: (String, Bool) -> Void
    let onListBoundsChanged: (CGRect) -> Void
    let onRowFrameChanged: (String, CGRect) -> Void

    private static let screenCaptureSettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
    )

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                header
                listArea
            }
            .padding(8)

            GhostLayer(stage: stage)
        }
        .frame(height: Theme.screenHeight)
        .frame(maxWidth: .infinity)
        .background(Theme.screen)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            // Subtle inner shadow at the top of the recessed glass.
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.black.opacity(0.65), lineWidth: 4)
                .blur(radius: 4)
                .offset(y: 2)
                .mask(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .allowsHitTesting(false)
        }
        .background {
            // Bottom edge sheen + 5 pt dark bezel around the screen.
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(.white.opacity(0.25))
                .padding(-4)
                .offset(y: 3)
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(Theme.bezel)
                .padding(-5)
        }
        .coordinateSpace(name: "screen")
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 0) {
            Color.clear
                .frame(width: stage.isSharingSpace ? 156 : 112, height: 88)

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                volumeReadout
                Text(subtitleText)
                    .font(Theme.rounded(15, weight: .heavy))
                    .foregroundStyle(isAskingInWords ? Theme.highlight : Theme.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .frame(height: 92)
        .padding(.leading, 4)
        .padding(.trailing, 12)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private var volumeReadout: some View {
        if let selected {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text("\(selected.volume.percent)")
                    .font(Theme.rounded(44, weight: .heavy))
                    .tracking(-1)
                    .monospacedDigit()
                Text("%")
                    .font(Theme.rounded(22, weight: .heavy))
            }
            .foregroundStyle(selected.volume.isBoost ? Theme.highlight : Theme.cream)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(selected.name), \(selected.volume.percent) percent")
        } else {
            Text("--")
                .font(Theme.rounded(44, weight: .heavy))
                .foregroundStyle(Theme.cream)
                .accessibilityLabel("No app selected")
        }
    }

    /// With Reduce Motion the ghost can't come over and knock.
    private var isAskingInWords: Bool { reduceMotion && isTooLoud }

    private var subtitleText: String {
        guard let selected else { return "" }
        if isAskingInWords { return "Too loud!" }
        if isToneOpen { return "\(selected.name) · \(tape.name)" }
        if selected.isMuted || selected.volume.percent == 0 {
            return "\(selected.name) · muted"
        }
        if selected.volume.isBoost {
            return "\(selected.name) · boost"
        }
        if tape != .normal { return "\(selected.name) · \(tape.name)" }
        return selected.name
    }

    private var listArea: some View {
        Group {
            if isAudioBlocked {
                blockedNotice
            } else if isToneOpen {
                TapeShelf(tape: tape, tone: tone, onPlay: onPlayTape, onMix: onMix)
            } else {
                channelList
                    .overlay { if !channels.contains(where: { $0.kind == .app }) { emptyState } }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named("screen"))
        } action: { frame in
            onListBoundsChanged(frame)
        }
    }

    private var channelList: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 5) {
                    ForEach(channels) { channel in
                        ChannelRow(
                            channel: channel,
                            displayedPercent: stage.displayedPercents[channel.id]
                                ?? Double(channel.volume.percent),
                            isSelected: channel.id == selected?.id,
                            reduceMotion: reduceMotion,
                            onSelect: { onSelect(channel.id) },
                            onVolumeChanged: { onVolumeChanged(channel.id, $0) },
                            onDragStateChanged: { onDragStateChanged(channel.id, $0) }
                        )
                        .id(channel.id)
                        .onGeometryChange(for: CGRect.self) { geo in
                            geo.frame(in: .named("screen"))
                        } action: { frame in
                            onRowFrameChanged(channel.id, frame)
                        }
                    }
                }
            }
            .onChange(of: selected?.id) { _, newId in
                guard let newId else { return }
                if reduceMotion {
                    proxy.scrollTo(newId)
                } else {
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(newId)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Apps playing sound")
    }

    private var emptyState: some View {
        Text("Nothing playing")
            .font(Theme.rounded(15, weight: .bold))
            .foregroundStyle(Theme.mutedText)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var blockedNotice: some View {
        VStack(spacing: 12) {
            Text("Audio access is blocked")
                .font(Theme.rounded(16, weight: .heavy))
                .foregroundStyle(Theme.cream)

            Text("Allow Knobby in Screen & System Audio Recording so it can control app volumes.")
                .font(Theme.rounded(13, weight: .semibold))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Button("Open System Settings") {
                if let url = Self.screenCaptureSettingsURL {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(.plain)
            .font(Theme.rounded(13, weight: .heavy))
            .foregroundStyle(Theme.screen)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Theme.cream, in: Capsule())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 12)
    }
}
