import AppKit
import KnobbyCore
import SwiftUI

/// An app's own icon on a cream sticker, so every logo matches the player's buttons.
struct AppSticker: View {
    let kind: Channel.Kind
    /// Bundle identifier, used to find the icon.
    let id: String
    let size: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
        icon
            .frame(width: size, height: size)
            .background(Theme.cream, in: shape)
            .background { shape.fill(Theme.hardwareEdge).offset(y: 2) }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var icon: some View {
        switch kind {
        case .mac:
            symbol("laptopcomputer")
        case .app:
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable()
                    .interpolation(.high)
                    .padding(size * 0.05)
            } else {
                symbol("app.fill")
            }
        }
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: size * 0.52, weight: .bold))
            .foregroundStyle(Theme.screen)
    }
}
