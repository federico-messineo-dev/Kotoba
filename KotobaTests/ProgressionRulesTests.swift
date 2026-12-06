import Foundation
import Testing
@testable import Kotoba

@Suite("Percorso")
struct ProgressionRulesTests {
    @Test func visibleLevelNeverDrops() {
        #expect(ProgressionRules.visibleLevel(profileLevel: 2, highest: 4) == 4)
        #expect(ProgressionRules.visibleLevel(profileLevel: 5, highest: 4) == 5)
    }

    @Test func highestLevelIsClampedAndPersisted() {
        let suite = "kotoba.progression.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(ProgressionStore.highestLevel(defaults: defaults) == 1)
        ProgressionStore.record(3, defaults: defaults)
        #expect(ProgressionStore.highestLevel(defaults: defaults) == 3)
        ProgressionStore.record(2, defaults: defaults)
        #expect(ProgressionStore.highestLevel(defaults: defaults) == 3)
        ProgressionStore.record(9, defaults: defaults)
        #expect(ProgressionStore.highestLevel(defaults: defaults) == 6)
    }

    @Test func challengeStopsAtSix() {
        #expect(ProgressionRules.challengeLevel(level: 1) == 2)
        #expect(ProgressionRules.challengeLevel(level: 5) == 6)
        #expect(ProgressionRules.challengeLevel(level: 6) == nil)
    }

    @Test func plansGrowWithLevelAndNeverRegress() {
        let dillo = ProgressionRules.plan(for: .dillo, level: 1)
        let dilloHigh = ProgressionRules.plan(for: .dillo, level: 6)
        #expect(dillo.itemLimit == 6)
        #expect(dilloHigh.itemLimit == 14)

        let review = ProgressionRules.plan(for: .review, level: 1)
        let reviewHigh = ProgressionRules.plan(for: .review, level: 6)
        #expect(review.itemLimit == 7)
        #expect(reviewHigh.itemLimit == 15)

        #expect(ProgressionRules.plan(for: .quiz, level: 6).contentLevel == 5)
        #expect(ProgressionRules.plan(for: .sentence, level: 1, savedStage: 4).contentLevel == 4)
        #expect(ProgressionRules.plan(for: .sentence, level: 6, savedStage: 2).contentLevel == 6)
    }

    @Test func shadowingRespectsAvailableCards() {
        #expect(ProgressionRules.plan(for: .shadowing, level: 2, cardCount: 1).itemLimit == 1)
        #expect(ProgressionRules.plan(for: .shadowing, level: 2, cardCount: 100).itemLimit == 5)
    }

    @Test func summaryDetectsLevelUp() {
        let summary = ProgressionRules.summary(
            activity: .dillo,
            levelBefore: 2,
            levelAfter: 3,
            correct: 5,
            total: 6,
            canLevelUp: false
        )
        #expect(summary.outcome == .levelUp)
        #expect(summary.title == "Livello 3")
        #expect(summary.nextLevel == 4)
    }

    @Test func summaryOffersChallengeWhenReady() {
        let summary = ProgressionRules.summary(
            activity: .quiz,
            levelBefore: 2,
            levelAfter: 2,
            correct: 3,
            total: 3,
            canLevelUp: true
        )
        #expect(summary.outcome == .ready)
        #expect(summary.canLevelUp)
        #expect(summary.nextLevel == 3)
    }

    @Test func summaryAtMaxHasNoNextLevel() {
        let summary = ProgressionRules.summary(
            activity: .conversation,
            levelBefore: 6,
            levelAfter: 6,
            correct: 5,
            total: 5
        )
        #expect(summary.outcome == .maxLevel)
        #expect(summary.nextLevel == nil)
        #expect(summary.isMaxLevel)
    }

    @Test func summaryKeepsStatsAndWeakest() {
        let summary = ProgressionRules.summary(
            activity: .review,
            levelBefore: 1,
            levelAfter: 1,
            correct: 4,
            total: 6,
            newItems: 2,
            duration: 125,
            weakest: "Ascolto"
        )
        #expect(summary.stats.contains { $0.id == "correct" && $0.value == "4/6" })
        #expect(summary.stats.contains { $0.id == "new" && $0.value == "2" })
        #expect(summary.stats.contains { $0.id == "duration" && $0.value == "2 min" })
        #expect(summary.weakest == "Ascolto")
    }
}
