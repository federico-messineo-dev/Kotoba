import Foundation

// Lo stato della guida: onboarding, coach mark, glossario e ultima tab.
// Volutamente senza SwiftData: sono preferenze, non dati di studio.
struct GuideState: Equatable {
    var hasSeenOnboarding: Bool
    var hasSeenCoachMark: Bool
    var hasSeenGlossary: Bool
    var lastTab: Int

    static let onboardingKey = "guide.onboardingSeen"
    static let coachMarkKey = "guide.coachSeen"
    static let glossaryKey = "guide.glossarySeen"
    static let lastTabKey = "guide.lastTab"

    init(
        hasSeenOnboarding: Bool = false,
        hasSeenCoachMark: Bool = false,
        hasSeenGlossary: Bool = false,
        lastTab: Int = 0
    ) {
        self.hasSeenOnboarding = hasSeenOnboarding
        self.hasSeenCoachMark = hasSeenCoachMark
        self.hasSeenGlossary = hasSeenGlossary
        self.lastTab = lastTab
    }

    init(defaults: UserDefaults) {
        self.init(
            hasSeenOnboarding: defaults.bool(forKey: Self.onboardingKey),
            hasSeenCoachMark: defaults.bool(forKey: Self.coachMarkKey),
            hasSeenGlossary: defaults.bool(forKey: Self.glossaryKey),
            lastTab: defaults.object(forKey: Self.lastTabKey) as? Int ?? 0
        )
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(hasSeenOnboarding, forKey: Self.onboardingKey)
        defaults.set(hasSeenCoachMark, forKey: Self.coachMarkKey)
        defaults.set(hasSeenGlossary, forKey: Self.glossaryKey)
        defaults.set(lastTab, forKey: Self.lastTabKey)
    }

    mutating func completeOnboarding() { hasSeenOnboarding = true }
    mutating func completeCoachMark() { hasSeenCoachMark = true }
    mutating func completeGlossary() { hasSeenGlossary = true }
}
