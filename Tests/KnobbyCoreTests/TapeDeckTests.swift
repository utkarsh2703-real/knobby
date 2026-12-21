import Testing
@testable import KnobbyCore

@Suite struct TapeDeckTests {
    @Test func appsStartOnTheNormalTapeWithNothingChanged() {
        let deck = TapeDeck()
        #expect(deck.tape(for: "spotify") == .normal)
        #expect(deck.tones.isEmpty)
    }

    @Test func eachAppKeepsItsOwnTape() {
        var deck = TapeDeck()
        deck.play(.bass, for: "spotify")
        deck.play(.voice, for: "zoom")
        #expect(deck.tape(for: "spotify") == .bass)
        #expect(deck.tone(for: "zoom") == Tape.voice.preset)
        #expect(deck.tones.count == 2)
    }

    @Test func theNormalTapeLeavesTheAppAlone() {
        var deck = TapeDeck()
        deck.play(.bass, for: "spotify")
        deck.play(.normal, for: "spotify")
        #expect(deck == TapeDeck())
    }

    @Test func aFirstMixStartsFromThePlayingTape() {
        var deck = TapeDeck()
        deck.play(.bright, for: "spotify")
        deck.play(.mine, for: "spotify")
        #expect(deck.tone(for: "spotify") == Tape.bright.preset)
    }

    @Test func aMixSurvivesTryingOtherTapes() {
        var deck = TapeDeck()
        let mix = Tone(bass: 3, middle: -2, treble: 1)
        deck.setMix(mix, for: "spotify")
        deck.play(.night, for: "spotify")
        deck.play(.mine, for: "spotify")
        #expect(deck.tone(for: "spotify") == mix)
    }

    @Test func aFlatMixLeavesTheAppAlone() {
        var deck = TapeDeck()
        deck.setMix(.normal, for: "spotify")
        #expect(deck.tones.isEmpty)
    }

    @Test func levelsStayInRange() {
        var tone = Tone(bass: 99, middle: -99, treble: 0)
        tone.treble = 40
        #expect(tone == Tone(bass: 12, middle: -12, treble: 12))
    }
}
