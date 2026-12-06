import SwiftData
import Testing
@testable import Kotoba

@MainActor
struct CardModelTests {
    @Test
    func storesCardWithSegmentsInMemory() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Card.self, configurations: configuration)
        let context = container.mainContext

        let card = Card(
            originalInput: "nanyattenno",
            context: "cucina",
            romaji: "nani yatten no",
            kana: "なにやってんの",
            translationIT: "Ma che stai facendo?",
            segments: [
                Segment(
                    romaji: "nani",
                    kana: "なに",
                    baseKana: "なに",
                    baseRomaji: "nani",
                    meaningIT: "cosa"
                )
            ]
        )

        context.insert(card)
        try context.save()

        let cards = try context.fetch(FetchDescriptor<Card>())
        #expect(cards.count == 1)
        #expect(cards.first?.segments.count == 1)
        #expect(cards.first?.segments.first?.baseKana == "なに")
        #expect(cards.first?.isIntroduced == false)
    }
}
