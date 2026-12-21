import ServiceManagement
import Testing
@testable import Knobby

@Suite struct LoginItemTests {
    @Test func onlyEnabledShowsCheckmark() {
        #expect(LoginItem.showsCheckmark(for: .enabled))
        #expect(!LoginItem.showsCheckmark(for: .notRegistered))
        #expect(!LoginItem.showsCheckmark(for: .requiresApproval))
        #expect(!LoginItem.showsCheckmark(for: .notFound))
    }

    @Test func statusMapsToExpectedAction() {
        #expect(LoginItem.action(for: .notRegistered) == .register)
        #expect(LoginItem.action(for: .notFound) == .register)
        #expect(LoginItem.action(for: .enabled) == .unregister)
        #expect(LoginItem.action(for: .requiresApproval) == .openSettings)
    }

    @Test func performRunsOnlyTheMatchingBranch() throws {
        var calls: [String] = []
        try LoginItem.perform(
            .register,
            register: { calls.append("register") },
            unregister: { calls.append("unregister") },
            openSettings: { calls.append("openSettings") }
        )
        try LoginItem.perform(
            .unregister,
            register: { calls.append("register") },
            unregister: { calls.append("unregister") },
            openSettings: { calls.append("openSettings") }
        )
        try LoginItem.perform(
            .openSettings,
            register: { calls.append("register") },
            unregister: { calls.append("unregister") },
            openSettings: { calls.append("openSettings") }
        )
        #expect(calls == ["register", "unregister", "openSettings"])
    }

    @Test func performPropagatesErrors() {
        struct SampleError: Error {}
        #expect(throws: SampleError.self) {
            try LoginItem.perform(
                .register,
                register: { throw SampleError() },
                unregister: {},
                openSettings: {}
            )
        }
    }
}
