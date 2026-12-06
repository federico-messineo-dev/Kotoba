import Foundation
import Testing
@testable import Kotoba

// Test del planner del prossimo passo. Eseguiti da xcodebuild test; leggono Card in memoria.
// Istruzione utente: "vai fai tutto..." + accettazione P0 C3/C10.
@Suite struct NextActionTests {
    private func card(
        introduced: Bool = true,
        recognitionBox: Int = 1,
        due: Bool = false
    ) -> Card {
        let card = Card(
            originalInput: "test",
            romaji: "tesuto",
            kana: "てすと",
            translationIT: "test"
        )
        card.isIntroduced = introduced
        card.recognitionBox = recognitionBox
        if due {
            card.recognitionNextReview = .now
        }
        return card
    }

    @Test func emptyDeckIsCapture() {
        #expect(NextActionPlanner.choose(cards: []) == .capture)
    }

    @Test func newCardIsIntroduce() {
        let cards = [card(introduced: false)]
        #expect(NextActionPlanner.choose(cards: cards) == .introduce)
    }

    @Test func dueCardIsReview() {
        let cards = [card(introduced: true, due: true)]
        #expect(NextActionPlanner.choose(cards: cards) == .review)
    }

    @Test func sixCardsWithoutQuizIsQuiz() {
        let cards = (0..<6).map { _ in card(introduced: true, recognitionBox: 1) }
        #expect(NextActionPlanner.choose(cards: cards) == .quiz)
    }

    @Test func twoKnownCardsIsSentence() {
        let cards = [
            card(introduced: true, recognitionBox: 2),
            card(introduced: true, recognitionBox: 2)
        ]
        #expect(NextActionPlanner.choose(cards: cards) == .sentence)
    }

    @Test func fourCardsIsOrder() {
        let cards = (0..<4).map { _ in card(introduced: true, recognitionBox: 1) }
        #expect(NextActionPlanner.choose(cards: cards) == .order)
    }

    @Test func threeCardsIsRest() {
        let cards = (0..<3).map { _ in card(introduced: true, recognitionBox: 1) }
        #expect(NextActionPlanner.choose(cards: cards) == .rest)
    }
}
