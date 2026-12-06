import Foundation
import Testing
@testable import Kotoba

@Suite("Pattern e backup")
struct PatternBackupTests {

    @Test("Una sequenza presente in due carte diventa un pattern")
    func patternNeedsTwoCards() {
        let first = makeCard(romaji: "tabemono", segments: [
            Segment(romaji: "tabemono", kana: "たべもの", baseKana: "たべもの", baseRomaji: "tabemono", meaningIT: "cibo"),
            Segment(romaji: "da", kana: "だ", baseKana: "だ", baseRomaji: "da", meaningIT: "è")
        ])
        let second = makeCard(romaji: "tabemono", segments: [
            Segment(romaji: "tabemono", kana: "たべもの", baseKana: "たべもの", baseRomaji: "tabemono", meaningIT: "cibo"),
            Segment(romaji: "da", kana: "だ", baseKana: "だ", baseRomaji: "da", meaningIT: "è")
        ])

        let patterns = PatternEngine.patterns(from: [first])
        #expect(patterns.isEmpty)

        let shared = PatternEngine.patterns(from: [first, second])
        #expect(shared.contains { $0.cardCount == 2 && $0.romaji == "tabemono da" })
    }

    @Test("Le particelle semplici non generano pattern")
    func particlesAreIgnored() {
        let first = makeCard(romaji: "gakkou ni ikimasu", segments: [
            Segment(romaji: "gakkou", kana: "がっこう", baseKana: "がっこう", baseRomaji: "gakkou", meaningIT: "scuola"),
            Segment(romaji: "ni", kana: "に", baseKana: "に", baseRomaji: "ni", meaningIT: "particella"),
            Segment(romaji: "ikimasu", kana: "いきます", baseKana: "いく", baseRomaji: "iku", meaningIT: "andare")
        ])
        let second = makeCard(romaji: "gakkou ni ikimasu", segments: [
            Segment(romaji: "gakkou", kana: "がっこう", baseKana: "がっこう", baseRomaji: "gakkou", meaningIT: "scuola"),
            Segment(romaji: "ni", kana: "に", baseKana: "に", baseRomaji: "ni", meaningIT: "particella"),
            Segment(romaji: "ikimasu", kana: "いきます", baseKana: "いく", baseRomaji: "iku", meaningIT: "andare")
        ])

        let patterns = PatternEngine.patterns(from: [first, second])
        #expect(patterns.contains { $0.romaji.contains("gakkou") })
        #expect(!patterns.contains { $0.romaji == "gakkou ni" || $0.romaji == "ni iku" })
    }

    @Test("Il backup JSON conserva carta e assi")
    func backupRoundTrip() throws {
        let card = makeCard(romaji: "nani yatten no", segments: [
            Segment(romaji: "nani", kana: "なに", baseKana: "なに", baseRomaji: "nani", meaningIT: "cosa")
        ])
        card.isIntroduced = true
        card.recognitionBox = 3
        card.productionBox = 2

        let backup = KotobaBackup(
            version: KotobaBackup.currentVersion,
            exportedAt: .now,
            cards: [CardSnapshot(card: card)]
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(KotobaBackup.self, from: data)
        #expect(decoded.cards.count == 1)
        #expect(decoded.cards[0].romaji == "nani yatten no")
        let restored = decoded.cards[0].makeCard()
        #expect(restored.isIntroduced)
        #expect(restored.recognitionBox == 3)
        #expect(restored.productionBox == 2)
        #expect(restored.segments.first?.baseKana == "なに")
    }

    private func makeCard(romaji: String, segments: [Segment]) -> Card {
        Card(
            originalInput: romaji,
            context: "test",
            romaji: romaji,
            kana: "かな",
            kanji: "漢字",
            translationIT: "traduzione",
            literalTranslation: "letterale",
            register: "neutro",
            confidence: "alta",
            notes: "",
            segments: segments,
            examples: [],
            alternatives: []
        )
    }
}
