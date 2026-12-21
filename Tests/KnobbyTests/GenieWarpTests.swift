import CoreGraphics
import Testing
@testable import Knobby

@Suite struct GenieWarpTests {
    private let warp = GenieWarp(
        panel: CGRect(x: 0, y: 30, width: 368, height: 600),
        mouth: CGRect(x: 300, y: 0, width: 12, height: 24)
    )

    @Test func fullyOpenIsExactlyThePlayer() throws {
        #expect(warp.frame(from: 0, to: 1, openness: 1) == warp.panel)
        let row = try #require(warp.frame(from: 0.5, to: 0.6, openness: 1))
        #expect(row.minX == 0 && row.width == 368 && abs(row.minY - 330) < 0.001 && abs(row.height - 60) < 0.001)
    }

    @Test func closedIsInsideTheIcon() {
        #expect(warp.frame(from: 0, to: 0.01, openness: 0) == nil)
        #expect(warp.frame(from: 0.98, to: 0.99, openness: 0) == nil)
    }

    @Test func isNarrowNearTheIconAndWideBelow() throws {
        let top = try #require(warp.frame(from: 0.2, to: 0.21, openness: 0.7))
        let bottom = try #require(warp.frame(from: 0.98, to: 0.99, openness: 0.7))
        #expect(top.width < bottom.width)
        #expect(abs(top.midX - warp.mouth.midX) < abs(bottom.midX - warp.mouth.midX))
    }

    @Test func rowsStayJoinedAndMoveOneWay() {
        for step in 0...20 {
            let openness = CGFloat(step) / 20
            guard let upper = warp.frame(from: 0.6, to: 0.7, openness: openness),
                  let lower = warp.frame(from: 0.7, to: 0.8, openness: openness) else { continue }
            #expect(abs(upper.maxY - lower.minY) < 0.001)
            #expect(lower.maxY <= warp.panel.maxY)
        }
    }
}
