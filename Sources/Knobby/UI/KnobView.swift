import AppKit
import KnobbyCore
import SwiftUI

/// Tactile rotary volume knob with a spinning tape reel, tick marks, and 0/50/100/150 labels.
struct KnobView: View {
    let volume: Int
    let stage: GhostStage
    let isEnabled: Bool
    let onVolumeChanged: (Int) -> Void
    /// Takes a change, not a volume: the scroll monitor outlives each redraw, so its copy of `volume` is stale.
    let onScrolled: (Int) -> Void

    @State private var lastAngle: Double?
    @State private var lastY: CGFloat = 0
    @State private var rawVolume: Double = 0
    @State private var totalMovement: Double = 0
    @State private var isCenterDrag = false
    @State private var isHovered = false
    @State private var scrollAccumulator: CGFloat = 0
    @State private var scrollMonitor: Any?

    private let dialSize: CGFloat = 200
    private let viewBoxSize: CGFloat = 196

    var body: some View {
        Canvas { context, size in
            let scale = size.width / viewBoxSize
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)

            drawTicksAndLabels(in: &context)
            drawKnobBody(in: &context)
        }
        .frame(width: dialSize, height: dialSize)
        .overlay { TapeReel(scale: dialSize / viewBoxSize, stage: stage) }
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard isEnabled else { return }
                    let polar = polarCoordinates(for: value.location)

                    if lastAngle == nil {
                        lastAngle = polar.angle
                        lastY = value.location.y
                        rawVolume = Double(volume)
                        totalMovement = 0
                        isCenterDrag = polar.radius < 30
                        return
                    }

                    guard let prevAngle = lastAngle else { return }
                    let deltaAngle: Double
                    if isCenterDrag {
                        deltaAngle = Double(lastY - value.location.y) * 1.2
                    } else {
                        var diff = polar.angle - prevAngle
                        diff -= 360 * (diff / 360).rounded()
                        deltaAngle = diff
                    }

                    lastAngle = polar.angle
                    lastY = value.location.y
                    totalMovement += abs(deltaAngle)

                    guard totalMovement >= 3 else { return }
                    rawVolume = min(max(rawVolume + deltaAngle / 1.8, 0), 150)
                    commitSnapped(rawVolume)
                }
                .onEnded { value in
                    if isEnabled, lastAngle != nil, totalMovement < 3, !isCenterDrag {
                        let polar = polarCoordinates(for: value.location)
                        if abs(polar.angle) <= 150 {
                            let clampedAngle = min(max(polar.angle, -135), 135)
                            commitSnapped((clampedAngle + 135) / 1.8)
                        }
                    }
                    lastAngle = nil
                }
        )
        .onHover { hovering in
            isHovered = hovering
            if hovering {
                installScrollMonitor()
            } else {
                removeScrollMonitor()
            }
        }
        .onDisappear {
            removeScrollMonitor()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume knob")
        .accessibilityValue(isEnabled ? "\(volume) percent" : "No app selected")
        .accessibilityAdjustableAction { direction in
            guard isEnabled else { return }
            switch direction {
            case .increment:
                onVolumeChanged(min(Volume.range.upperBound, volume + 5))
            case .decrement:
                onVolumeChanged(max(Volume.range.lowerBound, volume - 5))
            @unknown default:
                break
            }
        }
    }

    // MARK: Drawing

    private func drawTicksAndLabels(in context: inout GraphicsContext) {
        for i in 0...15 {
            let radians = (-135 + Double(i) * 18) * .pi / 180
            let isUnity = i == 10
            let outerRadius: Double = isUnity ? 80 : 77

            var tick = Path()
            tick.move(to: CGPoint(x: 70 * sin(radians), y: -70 * cos(radians)))
            tick.addLine(to: CGPoint(x: outerRadius * sin(radians), y: -outerRadius * cos(radians)))

            context.stroke(
                tick,
                with: .color(Theme.ink),
                style: StrokeStyle(lineWidth: isUnity ? 5 : 3, lineCap: .round)
            )

            if i % 5 == 0 {
                let labelRadius: Double = isUnity ? 92 : 89
                let label = Text("\(i * 10)")
                    .font(Theme.rounded(9.5, weight: .heavy))
                    .foregroundColor(Theme.ink)
                context.draw(
                    label,
                    at: CGPoint(x: labelRadius * sin(radians), y: -labelRadius * cos(radians)),
                    anchor: .center
                )
            }
        }
    }

    private func drawKnobBody(in context: inout GraphicsContext) {
        // Grounded drop shadow and 3D rim below the knob cap.
        context.fill(
            Path(ellipseIn: CGRect(x: -62, y: -56, width: 124, height: 124)),
            with: .color(.black.opacity(0.2))
        )
        context.fill(
            Path(ellipseIn: CGRect(x: -61, y: -57, width: 122, height: 122)),
            with: .color(Theme.hardwareEdge)
        )

        var knobContext = context
        knobContext.rotate(by: .degrees(-135 + Double(volume) * 1.8))

        let capRect = CGRect(x: -61, y: -61, width: 122, height: 122)
        knobContext.fill(
            Path(ellipseIn: capRect),
            with: .linearGradient(
                Gradient(colors: [Theme.knobTop, Theme.knobBottom]),
                startPoint: CGPoint(x: -61, y: -61),
                endPoint: CGPoint(x: 12, y: 61)
            )
        )

        let knurlRect = CGRect(x: -57, y: -57, width: 114, height: 114)
        knobContext.stroke(
            Path(ellipseIn: knurlRect),
            with: .color(Theme.knobKnurl),
            style: StrokeStyle(lineWidth: 7, dash: [2.5, 4.96])
        )

        let indicator = Path(roundedRect: CGRect(x: -4, y: -59, width: 8, height: 19), cornerRadius: 4)
        knobContext.fill(indicator, with: .color(Theme.tomato))
    }

    // MARK: Interaction

    private func polarCoordinates(for point: CGPoint) -> (angle: Double, radius: Double) {
        let dx = Double(point.x - dialSize / 2)
        let dy = Double(point.y - dialSize / 2)
        let angle = atan2(dx, -dy) * 180 / .pi
        let radius = hypot(dx, dy) / Double(dialSize) * Double(viewBoxSize)
        return (angle, radius)
    }

    private func commitSnapped(_ value: Double) {
        let step = NSEvent.modifierFlags.contains(.shift) ? 1.0 : 5.0
        let snapped = Int((value / step).rounded() * step)
        let clamped = min(max(snapped, Volume.range.lowerBound), Volume.range.upperBound)
        if clamped != volume {
            onVolumeChanged(clamped)
        }
    }

    private func installScrollMonitor() {
        guard scrollMonitor == nil else { return }
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            guard isHovered else { return event }
            if event.hasPreciseScrollingDeltas {
                scrollAccumulator += event.scrollingDeltaY
                let steps = Int((scrollAccumulator / 6).rounded(.towardZero))
                if steps != 0 {
                    scrollAccumulator -= CGFloat(steps) * 6
                    onScrolled(steps)
                }
            } else if event.deltaY != 0 {
                onScrolled(event.deltaY > 0 ? 1 : -1)
            }
            return nil
        }
    }

    private func removeScrollMonitor() {
        if let monitor = scrollMonitor {
            NSEvent.removeMonitor(monitor)
            scrollMonitor = nil
        }
        scrollAccumulator = 0
    }
}
