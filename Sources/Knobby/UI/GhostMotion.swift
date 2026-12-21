import CoreGraphics
import Foundation
import KnobbyCore

/// One app row's target state and geometry in the screen's coordinate space.
struct GhostRowInput: Equatable, Sendable {
    let id: String
    let targetPercent: Double
    let frame: CGRect
    /// The percent at which the bar is full.
    var maximum: Double = 150
    /// False for the Mac's own row, which makes no sound by itself.
    var isApp = true
    var pastime = Pastime.other
}

/// Snapshot passed into `GhostMotion.step(_:)` on each frame.
struct GhostMotionInput: Equatable, Sendable {
    let dt: Double
    let selectedId: String?
    let rows: [GhostRowInput]
    let listBounds: CGRect
    let draggedId: String?
    let isCallModeOn: Bool
    let reduceMotion: Bool
    var isTooLoud = false
    /// True while the tapes cover the list, when there are no bars to pull.
    var isListHidden = false
}

enum GhostExpression: Equatable, Sendable {
    case idle
    case sleeping
    case straining
}

/// Visual state read by `GhostView`.
struct GhostPose: Equatable, Sendable {
    var expression: GhostExpression = .sleeping
    var isAtBar = false
    var isGripping = false
    var isOnPhone = false
    var isKnocking = false
    /// How close the knocking fist is to the glass, from 0 to 1.
    var fist: Double = 0
    /// While on the phone, whose turn it is to speak.
    var isTalking = false
    /// 0 facing us, 1 with its back to us to watch the laptop.
    var facingAway: Double = 0
    /// How much of the dance shows, from 0 to 1.
    var dance: Double = 0
    var grip: Double = 0
    var leanDegrees: Double = 0
    var direction: Double = 1
    var loudness: Double = 0
    var animationTime: Double = 0
}

/// Pure simulation that drives where the ghost flies and what each volume bar displays.
/// Sound changes immediately in `MixerModel`; only the drawn bar waits for the ghost to pull it.
struct GhostMotion: Equatable, Sendable {
    static let defaultHome = CGPoint(x: 64, y: 54)
    /// Where the ghost rests, and its size, next to the girlfriend and at the desk.
    private static let callHome = CGPoint(x: 46, y: 56)
    private static let callScale = 0.76
    private static let deskHome = CGPoint(x: 54, y: 57)
    private static let deskScale = 0.72
    private static let arrivalDistance: Double = 13
    private static let settleThreshold: Double = 0.3
    private static let lingerDuration: Double = 0.65

    let home: CGPoint
    private(set) var position: CGPoint
    private(set) var scale: Double = 1
    private(set) var pose = GhostPose()
    private(set) var displayedPercents: [String: Double] = [:]
    private(set) var reelAngle: Double = 0
    private(set) var companion = CallCompanion()
    private(set) var laptop = StageProp()
    private(set) var disco = StageProp()
    private(set) var knock = Knock()

    private var activeId: String?
    private var direction: Double = 1
    private var restElapsed: Double = 0
    private var grip: Double = 0
    private var lean: Double = 0
    private var dance: Double = 0
    private var facingAway: Double = 0
    private var clock: Double = 0

    init(home: CGPoint = GhostMotion.defaultHome) {
        self.home = home
        self.position = home
    }

    /// True while anything still needs frame-by-frame animation (playing audio or ghost in flight).
    func needsAnimation(for input: GhostMotionInput) -> Bool {
        guard !input.reduceMotion else { return false }

        if !Self.audibleRows(input).isEmpty { return true }
        if input.isCallModeOn { return true }
        if companion.presence > 0 || laptop.presence > 0 || disco.presence > 0 { return true }
        // One more step is needed to fall asleep after the last app stops.
        if pose.expression != .sleeping { return true }

        if input.draggedId != nil || activeId != nil { return true }

        let hasPending = input.rows.contains { row in
            let shown = displayedPercents[row.id] ?? row.targetPercent
            return abs(row.targetPercent - shown) > Self.settleThreshold
        }
        if hasPending { return true }

        let distanceHome = hypot(position.x - home.x, position.y - home.y)
        return distanceHome > 0.5 || abs(scale - 1) > 0.01 || grip > 0.01 || abs(lean) > 0.1
    }

    mutating func step(_ input: GhostMotionInput) {
        let clampedDt = min(max(input.dt, 0), 0.05)
        syncDisplayedPercents(with: input.rows)

        if input.reduceMotion {
            applyReducedMotion(input)
            return
        }

        clock += clampedDt

        if input.isListHidden {
            for row in input.rows { displayedPercents[row.id] = row.targetPercent }
        }

        // Dragged rows follow the pointer directly without waiting for the ghost.
        if let draggedId = input.draggedId,
           let draggedRow = input.rows.first(where: { $0.id == draggedId }) {
            let previous = displayedPercents[draggedId] ?? draggedRow.targetPercent
            let diff = draggedRow.targetPercent - previous
            if abs(diff) > 0.01 {
                direction = diff > 0 ? 1 : -1
            }
            displayedPercents[draggedId] = draggedRow.targetPercent
        }

        // Advance the tape reel based on the selected app's target volume.
        if let selectedId = input.selectedId,
           let selectedRow = input.rows.first(where: { $0.id == selectedId }) {
            reelAngle = (reelAngle + clampedDt * selectedRow.targetPercent * 1.6)
                .truncatingRemainder(dividingBy: 360)
        }

        let pending = input.rows.filter { row in
            row.id != input.draggedId
                && abs(row.targetPercent - (displayedPercents[row.id] ?? row.targetPercent)) > Self.settleThreshold
        }
        let draggedRow = input.draggedId.flatMap { id in input.rows.first { $0.id == id } }

        // Frame-rate independent smoothing normalized to 60 fps.
        let frames = clampedDt * 60
        let k = 1 - pow(0.78, frames)

        let pastime = Self.pastime(input)
        companion.step(isOnCall: pastime == .call, time: clock, smoothing: k * 0.5)
        laptop.step(isWanted: pastime == .video, smoothing: k * 0.5)
        disco.step(isWanted: pastime == .music, smoothing: k * 0.4)

        knock.step(
            isTooLoud: input.isTooLoud && !Self.audibleRows(input).isEmpty,
            isBusy: draggedRow != nil || !pending.isEmpty,
            dt: clampedDt,
            smoothing: k * 0.6
        )

        var targeting = false
        var holding = false

        if let draggedRow {
            activeId = draggedRow.id
            targeting = true
        } else if !pending.isEmpty {
            if activeId == nil || !pending.contains(where: { $0.id == activeId }) {
                if let selectedId = input.selectedId,
                   pending.contains(where: { $0.id == selectedId }) {
                    activeId = selectedId
                } else {
                    activeId = pending[0].id
                }
            }
            targeting = true
            if let current = activeId,
               let row = input.rows.first(where: { $0.id == current }) {
                let shown = displayedPercents[current] ?? row.targetPercent
                direction = row.targetPercent >= shown ? 1 : -1
            }
        } else if let current = activeId {
            restElapsed += clampedDt
            if restElapsed < Self.lingerDuration && input.rows.contains(where: { $0.id == current }) {
                targeting = true
            } else {
                activeId = nil
            }
        }

        if targeting,
           let current = activeId,
           let row = input.rows.first(where: { $0.id == current }) {
            var shown = displayedPercents[current] ?? row.targetPercent
            var gripPoint = handPoint(for: row, displayedPercent: shown, listBounds: input.listBounds)
            let isDraggingActive = row.id == input.draggedId
            let near = hypot(gripPoint.x + direction * 25 - position.x, gripPoint.y - 9 - position.y) < Self.arrivalDistance
            holding = near || isDraggingActive

            if pending.contains(where: { $0.id == current }) {
                restElapsed = 0
                if near {
                    let delta = row.targetPercent - shown
                    // Move slightly faster when several bars change at once (e.g. Call Mode).
                    let maxSpeed: Double = pending.count > 2 ? 7 : 4
                    let stepSize = min(abs(delta), max(0.7, min(maxSpeed, abs(delta) * 0.15)) * frames)
                    shown += delta >= 0 ? stepSize : -stepSize
                    if abs(row.targetPercent - shown) <= Self.settleThreshold {
                        shown = row.targetPercent
                    }
                    displayedPercents[current] = shown
                    gripPoint = handPoint(for: row, displayedPercent: shown, listBounds: input.listBounds)
                    position = CGPoint(x: gripPoint.x + direction * 25, y: gripPoint.y - 9)
                }
            } else if isDraggingActive {
                restElapsed = 0
            }

            let follow = isDraggingActive ? (1 - pow(0.55, frames)) : k
            position.x += (gripPoint.x + direction * 25 - position.x) * follow
            position.y += (gripPoint.y - 9 - position.y) * follow
            scale += (0.7 - scale) * k
        } else if knock.isKnocking {
            position.x += (Knock.spot.x - position.x) * k * 0.6
            position.y += (Knock.spot.y - position.y) * k * 0.6
            scale += (Knock.scale - scale) * k * 0.6
        } else {
            position.x += (restingPosition.x - position.x) * k * 0.6
            position.y += (restingPosition.y - position.y) * k * 0.6
            scale += (restingScale - scale) * k * 0.6
        }

        let audibleRows = Self.audibleRows(input)
        let maxLoud = audibleRows
            .map { displayedPercents[$0.id] ?? $0.targetPercent }
            .max() ?? 0
        let isFree = !targeting && !knock.isKnocking
        // Nobody sleeps during a phone call.
        let isSleeping = audibleRows.isEmpty && !targeting && pastime != .call
        let isStraining = holding && (!pending.isEmpty || input.draggedId != nil)

        grip += ((holding ? 1 : 0) - grip) * k
        dance = isSleeping ? 0 : dance + ((pastime == .music && isFree ? 1 : 0) - dance) * k * 0.6
        facingAway += ((pastime == .video && isFree ? 1 : 0) - facingAway) * k * 0.6
        lean += ((isStraining ? direction * 15 : 0) - lean) * k

        pose = GhostPose(
            expression: isSleeping ? .sleeping : (isStraining ? .straining : .idle),
            isAtBar: targeting,
            isGripping: holding,
            isOnPhone: pastime == .call && isFree,
            isKnocking: knock.isKnocking && !targeting,
            fist: knock.fist,
            isTalking: CallCompanion.isMascotTalking(at: clock),
            facingAway: facingAway,
            dance: dance,
            grip: grip,
            leanDegrees: lean,
            direction: direction,
            loudness: maxLoud / 100,
            animationTime: clock
        )
    }

    // MARK: Private

    /// Apps that can be heard. None can while the Mac itself is silent.
    private static func audibleRows(_ input: GhostMotionInput) -> [GhostRowInput] {
        if input.rows.contains(where: { !$0.isApp && $0.targetPercent == 0 }) { return [] }
        return input.rows.filter { $0.isApp && $0.targetPercent > 0 }
    }

    /// What the ghost joins in with. The Call button counts as a call even before anyone speaks.
    private static func pastime(_ input: GhostMotionInput) -> Pastime {
        input.isCallModeOn ? .call : audibleRows(input).map(\.pastime).max() ?? .other
    }

    private var restingPosition: CGPoint {
        CGPoint(
            x: blend(home.x, call: Self.callHome.x, desk: Self.deskHome.x),
            y: blend(home.y, call: Self.callHome.y, desk: Self.deskHome.y)
        )
    }

    private var restingScale: Double { blend(1, call: Self.callScale, desk: Self.deskScale) }

    /// Mixes the usual value with those for a call and for the desk, by how much of each is on stage.
    private func blend(_ usual: Double, call: Double, desk: Double) -> Double {
        let total = max(1, companion.presence + laptop.presence)
        return usual + ((call - usual) * companion.presence + (desk - usual) * laptop.presence) / total
    }

    private mutating func syncDisplayedPercents(with rows: [GhostRowInput]) {
        let validIds = Set(rows.map(\.id))
        displayedPercents = displayedPercents.filter { validIds.contains($0.key) }
        for row in rows where displayedPercents[row.id] == nil {
            displayedPercents[row.id] = row.targetPercent
        }
    }

    private mutating func applyReducedMotion(_ input: GhostMotionInput) {
        for row in input.rows {
            displayedPercents[row.id] = row.targetPercent
        }
        activeId = nil
        restElapsed = 0
        let pastime = Self.pastime(input)
        companion.step(isOnCall: pastime == .call, time: 0, smoothing: 1)
        laptop.step(isWanted: pastime == .video, smoothing: 1)
        disco.step(isWanted: pastime == .music, smoothing: 1)
        knock = Knock()
        position = restingPosition
        scale = restingScale
        dance = pastime == .music ? 1 : 0
        facingAway = pastime == .video ? 1 : 0
        grip = 0
        lean = 0

        let audibleRows = Self.audibleRows(input)
        let maxLoud = audibleRows.map(\.targetPercent).max() ?? 0

        pose = GhostPose(
            expression: audibleRows.isEmpty && pastime != .call ? .sleeping : .idle,
            isAtBar: false,
            isGripping: false,
            isOnPhone: pastime == .call,
            isTalking: true,
            facingAway: facingAway,
            dance: dance,
            grip: 0,
            leanDegrees: 0,
            direction: 1,
            loudness: maxLoud / 100,
            animationTime: 1.2
        )
    }

    private func handPoint(for row: GhostRowInput, displayedPercent: Double, listBounds: CGRect) -> CGPoint {
        let clampedPercent = min(max(displayedPercent, 0), row.maximum)
        let hx = row.frame.minX + row.frame.width * (clampedPercent / row.maximum)
        let hy: Double
        if listBounds.height > 32 {
            hy = min(max(row.frame.midY, listBounds.minY + 16), listBounds.maxY - 16)
        } else {
            hy = row.frame.midY
        }
        return CGPoint(x: hx, y: hy)
    }
}
