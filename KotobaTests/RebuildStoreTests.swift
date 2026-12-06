import Testing
import SwiftData
@testable import Kotoba

@MainActor
struct RebuildStoreTests {
    @Test
    func buildsDrillsFromCardSegments() throws {
        let card = Card(
            originalInput: "mizu nomu",
            context: "test",
            romaji: "mizu nomu",
            kana: "みずのむ",
            translationIT: "bere acqua",
            origine: CardOrigin.mine.rawValue
        )
        card.segments = [
            Segment(
                romaji: "mizu",
                kana: "みず",
                baseKana: "みず",
                baseRomaji: "mizu",
                meaningIT: "acqua"
            ),
            Segment(
                romaji: "nomu",
                kana: "のむ",
                baseKana: "のむ",
                baseRomaji: "nomu",
                meaningIT: "bere"
            )
        ]

        let store = RebuildStore()
        store.reload(cards: [card])

        #expect(store.drills.count == 1)
        #expect(store.drills[0].answer == ["mizu", "nomu"])
        #expect(store.drills[0].italian == "bere acqua")
        #expect(store.check(["mizu", "nomu"], for: store.drills[0]))
        #expect(!store.check(["nomu", "mizu"], for: store.drills[0]))
    }

    @Test
    func ignoresCardsWithoutEnoughSegments() throws {
        let card = Card(
            originalInput: "mizu",
            context: "test",
            romaji: "mizu",
            kana: "みず",
            translationIT: "acqua",
            origine: CardOrigin.mine.rawValue
        )
        card.segments = [
            Segment(
                romaji: "mizu",
                kana: "みず",
                baseKana: "みず",
                baseRomaji: "mizu",
                meaningIT: "acqua"
            )
        ]

        let store = RebuildStore()
        store.reload(cards: [card])
        #expect(store.drills.isEmpty)
    }
}
