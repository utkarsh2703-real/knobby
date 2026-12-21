import Testing
@testable import Knobby

@MainActor @Suite struct GlobalShortcutsTests {
    @Test func aQuickPressActsOnce() async throws {
        var presses: [GlobalShortcuts.Shortcut] = []
        let shortcuts = GlobalShortcuts { presses.append($0) }
        shortcuts.press(.volumeUp)
        shortcuts.release(.volumeUp)
        try await Task.sleep(for: .milliseconds(600))
        #expect(presses == [.volumeUp])
    }

    @Test func holdingAVolumeKeyRepeatsUntilReleased() async throws {
        var count = 0
        let shortcuts = GlobalShortcuts { _ in count += 1 }
        shortcuts.press(.volumeDown)
        try await Task.sleep(for: .milliseconds(1000))
        shortcuts.release(.volumeDown)
        let countAtRelease = count
        #expect(countAtRelease > 1)
        try await Task.sleep(for: .milliseconds(300))
        #expect(count == countAtRelease)
    }

    @Test func holdingMuteActsOnce() async throws {
        var count = 0
        let shortcuts = GlobalShortcuts { _ in count += 1 }
        shortcuts.press(.mute)
        try await Task.sleep(for: .milliseconds(700))
        shortcuts.release(.mute)
        #expect(count == 1)
    }
}
