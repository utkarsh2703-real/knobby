import SwiftUI

/// Appears between the screen and the knob when a new version is out.
struct UpdateButton: View {
    static let height: CGFloat = 26

    let updates: UpdateModel

    var body: some View {
        if let label {
            Button(action: updates.install) {
                Label(label, systemImage: "arrow.down.circle.fill")
                    .font(Theme.rounded(12.5))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12)
                    .frame(height: Self.height)
                    .background {
                        Capsule().fill(Theme.hardwareEdge).offset(y: 2.5)
                        Capsule().fill(Theme.cream)
                    }
            }
            .buttonStyle(.plain)
            .disabled(updates.status == .installing)
        }
    }

    private var label: String? {
        switch updates.status {
        case .upToDate: nil
        case .available(let release): "Update to \(release.version)"
        case .installing: "Updating…"
        case .failed(_, let reason): reason
        }
    }
}
