import Foundation
import Testing
@testable import Kotoba

// Test dello stato della guida (UserDefaults isolato). Eseguiti da xcodebuild test.
// Istruzione utente: "vai fai tutto..." + accettazione P0 C4/C10.
@Suite struct GuideStateTests {
    private func defaults() -> UserDefaults {
        let suite = "com.fredstudio.kotoba.tests.guide"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func emptyStateHasNotSeenAnything() {
        let state = GuideState(defaults: defaults())
        #expect(state.hasSeenOnboarding == false)
        #expect(state.hasSeenCoachMark == false)
        #expect(state.hasSeenGlossary == false)
        #expect(state.lastTab == 0)
    }

    @Test func markingAndSavingPersists() {
        let defaults = defaults()
        var state = GuideState(defaults: defaults)
        state.completeOnboarding()
        state.completeCoachMark()
        state.completeGlossary()
        state.lastTab = 2
        state.save(to: defaults)

        let reloaded = GuideState(defaults: defaults)
        #expect(reloaded.hasSeenOnboarding)
        #expect(reloaded.hasSeenCoachMark)
        #expect(reloaded.hasSeenGlossary)
        #expect(reloaded.lastTab == 2)
    }

    @Test func onboardingRestarts() {
        let defaults = defaults()
        var state = GuideState(defaults: defaults)
        state.completeOnboarding()
        state.hasSeenOnboarding = false
        state.save(to: defaults)
        #expect(GuideState(defaults: defaults).hasSeenOnboarding == false)
    }
}
