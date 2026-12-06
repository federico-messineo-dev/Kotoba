import SwiftData
import Testing
@testable import Kotoba

@MainActor
struct CardSearchTests {
    @Test func searchesRomajiAndItalian() async throws {
        let container = try ModelContainer(for: Card.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let card = Card(originalInput: "ohayō gozaimasu", romaji: "ohayō gozaimasu", kana: "おはようございます", translationIT: "Buongiorno", origine: "mine")
        card.isIntroduced = true
        context.insert(card)
        try context.save()

        #expect(CardSearch.filter([card], query: "ohayo", filter: .all, sort: .recent).count == 1)
        #expect(CardSearch.filter([card], query: "buongiorno", filter: .all, sort: .recent).count == 1)
        #expect(CardSearch.filter([card], query: "こんばんは", filter: .all, sort: .recent).isEmpty)
    }

    @Test func filtersNewDueAndIncomplete() async throws {
        let container = try ModelContainer(for: Card.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let newCard = Card(originalInput: "naruhodo", romaji: "naruhodo", kana: "なるほど", translationIT: "Capisco", origine: "mine")
        let introduced = Card(originalInput: "yoshi", romaji: "yoshi", kana: "よし", translationIT: "Bene", origine: "mine")
        introduced.isIntroduced = true
        introduced.recognitionNextReview = .now.addingTimeInterval(-3600)
        let incomplete = Card(
            originalInput: "nani itten da yo",
            romaji: "nani itten da yo",
            kana: "なにいってんだよ",
            translationIT: "Che stai dicendo?",
            segments: [Segment(romaji: "nani", kana: "なに", baseKana: "なに", baseRomaji: "nani", meaningIT: "cosa", tipo: nil)],
            origine: "mine"
        )
        incomplete.isIntroduced = true
        [newCard, introduced, incomplete].forEach(context.insert)
        try context.save()

        let all: [Card] = [newCard, introduced, incomplete]
        #expect(CardSearch.filter(all, query: "", filter: .new, sort: .recent) == [newCard])
        #expect(CardSearch.filter(all, query: "", filter: .due, sort: .recent).contains(introduced))
        #expect(CardSearch.filter(all, query: "", filter: .incomplete, sort: .recent) == [incomplete])
    }

    @Test func sortsByDifficulty() async throws {
        let container = try ModelContainer(for: Card.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let easy = Card(originalInput: "hai", romaji: "hai", kana: "はい", translationIT: "Sì", origine: "mine")
        let hard = Card(originalInput: "shin'ya wa nani o shite imasu ka", romaji: "shin'ya wa nani o shite imasu ka", kana: "しんやはなにをしていますか", translationIT: "Cosa fai a mezzanotte?", origine: "mine")
        [easy, hard].forEach { $0.isIntroduced = true; context.insert($0) }
        try context.save()

        let sorted = CardSearch.filter([easy, hard], query: "", filter: .all, sort: .difficulty)
        #expect(sorted.first?.id == hard.id)
    }
}
