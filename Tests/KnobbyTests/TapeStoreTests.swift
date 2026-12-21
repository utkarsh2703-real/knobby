import Foundation
import KnobbyCore
import Testing
@testable import Knobby

@Suite struct TapeStoreTests {
    @Test func remembersTapesAndMixes() throws {
        let name = "knobby-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var deck = TapeDeck()
        deck.play(.night, for: "spotify")
        deck.setMix(Tone(bass: 4, middle: 0, treble: -3), for: "chrome")
        TapeStore(defaults: defaults).save(deck)
        #expect(TapeStore(defaults: defaults).load() == deck)
    }
}
