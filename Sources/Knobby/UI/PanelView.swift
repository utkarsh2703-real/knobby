import KnobbyCore
import SwiftUI

/// The tomato player body.
struct PanelView: View {
    /// The darker lip under the player that makes it look solid.
    private static let edgeHeight: CGFloat = 9

    let model: MixerModel
    let updates: UpdateModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isFocused: Bool

    @State private var stage = GhostStage()
    @State private var listBounds: CGRect = .zero
    @State private var rowFrames: [String: CGRect] = [:]
    @State private var draggedId: String?
    @State private var wantsTone = false

    var body: some View {
        panelContent
            .background { GhostClock(stage: stage, input: motionInput) }
            .onAppear {
                isFocused = true
                stage.step(motionInput(dt: 0))
            }
            // The clock is stopped with Reduce Motion, so changes are applied here instead.
            .onChange(of: model.mixer) { if reduceMotion { stage.step(motionInput(dt: 0)) } }
            .onChange(of: reduceMotion) { stage.step(motionInput(dt: 0)) }
    }

    /// The Mac's own row has no tone, so the list comes back when it is selected.
    private var isToneOpen: Bool { wantsTone && model.mixer.selected?.kind == .app }

    private var panelContent: some View {
        VStack(spacing: 24) {
            ScreenView(
                channels: model.mixer.channels,
                selected: model.mixer.selected,
                isAudioBlocked: model.isAudioBlocked,
                isTooLoud: model.mixer.isTooLoud,
                isToneOpen: isToneOpen,
                tape: model.deck.tape(for: model.mixer.selected?.id ?? ""),
                tone: model.deck.tone(for: model.mixer.selected?.id ?? ""),
                stage: stage,
                reduceMotion: reduceMotion,
                onSelect: { model.select($0) },
                onPlayTape: { tape in
                    guard let id = model.mixer.selected?.id else { return }
                    model.play(tape, for: id)
                },
                onMix: { tone in
                    guard let id = model.mixer.selected?.id else { return }
                    model.setMix(tone, for: id)
                },
                onVolumeChanged: { id, percent in model.setVolume(percent, for: id) },
                onDragStateChanged: { id, dragging in
                    if dragging {
                        draggedId = id
                    } else if draggedId == id {
                        draggedId = nil
                    }
                },
                onListBoundsChanged: { listBounds = $0 },
                onRowFrameChanged: { id, frame in rowFrames[id] = frame }
            )
            // Sits in the gap below, so nothing moves when it appears.
            .overlay(alignment: .bottom) {
                UpdateButton(updates: updates).offset(y: UpdateButton.height + 8)
            }

            HStack(alignment: .center, spacing: 12) {
                KnobView(
                    volume: model.mixer.selected?.volume.percent ?? 0,
                    maximum: model.mixer.selected?.maximum ?? 0,
                    stage: stage,
                    isEnabled: model.mixer.selected != nil,
                    onVolumeChanged: { percent in
                        guard let id = model.mixer.selected?.id else { return }
                        model.setVolume(percent, for: id)
                    },
                    onScrolled: { adjustSelectedVolume(by: $0) }
                )
                .padding(.vertical, -4)
                .padding(.leading, -8)

                Spacer(minLength: 0)

                ControlButtons(
                    isMuted: model.mixer.selected.map { $0.isMuted || $0.volume.percent == 0 } ?? false,
                    isCallModeOn: model.mixer.isCallModeOn,
                    hasSelection: model.mixer.selected != nil,
                    isToneOpen: isToneOpen,
                    canOpenTone: model.mixer.selected?.kind == .app,
                    onStep: { delta in
                        guard let selected = model.mixer.selected else { return }
                        model.setVolume(selected.volume.percent + delta, for: selected.id)
                    },
                    onToggleMute: {
                        guard let id = model.mixer.selected?.id else { return }
                        model.toggleMute(id)
                    },
                    onToggleCallMode: {
                        model.toggleCallMode()
                    },
                    onToggleTone: { wantsTone = !isToneOpen }
                )
            }
        }
        .padding(.top, 20)
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .frame(width: Theme.panelWidth)
        .padding(.bottom, Self.edgeHeight)
        .background {
            let body = RoundedRectangle(cornerRadius: 40, style: .continuous)
            body.fill(Theme.shellShadow)
            body.fill(Theme.shellGradient)
                .overlay { body.strokeBorder(.white.opacity(0.25), lineWidth: 1.5) }
                .padding(.bottom, Self.edgeHeight)
        }
        .focusable()
        .focusEffectDisabled()
        .focused($isFocused)
        .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
            let step = press.modifiers.contains(.shift) ? 1 : 5
            switch press.key {
            case .upArrow:
                moveSelection(by: -1)
            case .downArrow:
                moveSelection(by: 1)
            case .leftArrow:
                adjustSelectedVolume(by: -step)
            case .rightArrow:
                adjustSelectedVolume(by: step)
            default:
                return .ignored
            }
            return .handled
        }
    }

    private func motionInput(dt: Double) -> GhostMotionInput {
        let rows = model.mixer.channels.map { channel in
            GhostRowInput(
                id: channel.id,
                targetPercent: Double(channel.volume.percent),
                frame: rowFrames[channel.id] ?? CGRect(x: 8, y: 120, width: 312, height: 40),
                maximum: Double(channel.maximum),
                isApp: channel.kind == .app,
                pastime: Pastime(appID: channel.id, isOnCall: channel.isOnCall)
            )
        }
        return GhostMotionInput(
            dt: dt,
            selectedId: model.mixer.selected?.id,
            rows: rows,
            listBounds: listBounds,
            draggedId: draggedId,
            isCallModeOn: model.mixer.isCallModeOn,
            reduceMotion: reduceMotion,
            isTooLoud: model.mixer.isTooLoud,
            isListHidden: isToneOpen
        )
    }

    private func moveSelection(by offset: Int) {
        let channels = model.mixer.channels
        guard !channels.isEmpty else { return }
        guard let currentId = model.mixer.selected?.id,
              let currentIndex = channels.firstIndex(where: { $0.id == currentId }) else {
            model.select(channels[0].id)
            return
        }
        let nextIndex = min(max(currentIndex + offset, 0), channels.count - 1)
        model.select(channels[nextIndex].id)
    }

    private func adjustSelectedVolume(by delta: Int) {
        guard let selected = model.mixer.selected else { return }
        model.setVolume(selected.volume.percent + delta, for: selected.id)
    }
}
