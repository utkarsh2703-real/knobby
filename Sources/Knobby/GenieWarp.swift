import CoreGraphics

/// The shape of the genie effect: the player pours out of the menu bar icon and is sucked back into it.
/// All rectangles share one coordinate space with y pointing down and the icon above the player.
struct GenieWarp {
    let panel: CGRect
    /// The narrow end of the funnel, at the icon.
    let mouth: CGRect

    /// Where the part of the player between two heights goes, from 0 (top) to 1 (bottom).
    /// `openness` runs from 0, inside the icon, to 1, fully open. Nil once the part is inside the icon.
    func frame(from top: CGFloat, to bottom: CGFloat, openness: CGFloat) -> CGRect? {
        let closing = 1 - min(max(openness, 0), 1)
        // First the player bends into a funnel that reaches the icon, then it slides up through it.
        let bend = Self.ease(closing / 0.45)
        let slide = Self.ease((closing - 0.2) / 0.8)
        let length = panel.maxY - mouth.midY

        func height(_ part: CGFloat) -> CGFloat {
            let resting = panel.minY + part * panel.height
            let stretched = mouth.midY + part * length
            return resting + (stretched - resting) * bend - slide * length
        }

        let minY = max(height(top), mouth.midY)
        let maxY = height(bottom)
        guard maxY > minY else { return nil }

        let distance = Self.ease(((minY + maxY) / 2 - mouth.midY) / length)
        func edge(_ resting: CGFloat, _ narrow: CGFloat) -> CGFloat {
            let funnel = narrow + (resting - narrow) * distance
            return resting + (funnel - resting) * bend
        }
        let minX = edge(panel.minX, mouth.minX)
        let maxX = edge(panel.maxX, mouth.maxX)
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Slow at both ends, and flat outside 0 to 1.
    private static func ease(_ value: CGFloat) -> CGFloat {
        let t = min(max(value, 0), 1)
        return t * t * (3 - 2 * t)
    }
}
