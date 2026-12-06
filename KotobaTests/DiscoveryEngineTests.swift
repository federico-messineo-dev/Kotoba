import Foundation
import Testing
@testable import Kotoba

@Suite("Discovery")
@MainActor
struct DiscoveryEngineTests {
    private func makeDefaults() -> UserDefaults {
        let name = "discovery.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func card(for expression: BancoExpression) -> Card {
        Card(
            originalInput: expression.romaji,
            romaji: expression.romaji,
            kana: expression.kana,
            translationIT: expression.significato
        )
    }

    @Test func proposesTheNextLevelWhenCurrentLevelIsOwned() {
        let defaults = makeDefaults()
        let owned = BancoStore.all
            .filter { $0.livello == 1 && !$0.isSoundEffect }
            .map(card(for:))

        let proposal = DiscoveryEngine.proposal(
            banco: BancoStore.all,
            cards: owned,
            progress: [],
            level: 1,
            defaults: defaults
        )

        #expect(proposal?.livello == 2)
        #expect(proposal?.isSoundEffect == false)
    }

    @Test func skipsExpressionsDismissedToday() {
        let defaults = makeDefaults()
        let levelTwo = BancoStore.all.filter { $0.livello == 2 && !$0.isSoundEffect }
        let target = levelTwo[0]
        for expression in levelTwo.dropFirst() {
            DiscoveryEngine.dismiss(expression, defaults: defaults)
        }

        let proposal = DiscoveryEngine.proposal(
            banco: BancoStore.all,
            cards: [],
            progress: [],
            level: 1,
            defaults: defaults
        )

        #expect(proposal?.romaji == target.romaji)
    }

    @Test func isStableWithinTheSameDay() {
        let defaults = makeDefaults()
        let calendar = Calendar.current
        let noon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 12))!

        let first = DiscoveryEngine.proposal(
            banco: BancoStore.all, cards: [], progress: [], level: 1,
            now: noon, defaults: defaults
        )
        let second = DiscoveryEngine.proposal(
            banco: BancoStore.all, cards: [], progress: [], level: 1,
            now: noon.addingTimeInterval(3_600), defaults: defaults
        )

        #expect(first?.romaji == second?.romaji)
    }
}
