import Foundation
import Testing
@testable import Kotoba

@Suite("Dati v2")
struct V2DataTests {
    @Test("Banco e stadi vengono caricati dal bundle")
    func bancoLoads() {
        #expect(BancoStore.all.count == 68)
        #expect(Set(BancoStore.all.map(\.romaji)).count == 68)
        #expect(BancoStore.all.allSatisfy { !$0.kana.isEmpty })
        #expect(BancoStore.all.allSatisfy { $0.isSoundEffect || $0.situazione != nil })
        #expect(BancoStore.stages.count == 6)
        #expect(BancoStore.stage(1)?.pezzi.isEmpty == true)
        #expect(BancoStore.stage(2)?.pezzi.count == 4)
        #expect(BancoStore.stage(6)?.pezzi.count == 3)
    }

    @Test("La carta v2 ha i nuovi campi e i default")
    func cardFields() {
        let card = Card(
            originalInput: "test",
            romaji: "tesuto",
            kana: "テスト",
            translationIT: "test"
        )
        #expect(card.origine == CardOrigin.captured.rawValue)
        #expect(card.situazione == nil)
        #expect(card.escludiDalQuiz == false)

        let fromBanco = Card(
            originalInput: "yatta",
            romaji: "yatta",
            kana: "やった",
            translationIT: "evviva",
            origine: CardOrigin.banco.rawValue,
            situazione: 3,
            escludiDalQuiz: true
        )
        #expect(fromBanco.origine == "banco")
        #expect(fromBanco.situazione == 3)
        #expect(fromBanco.escludiDalQuiz == true)
    }

    @Test("Il backup v2 conserva origine, situazione ed esclusione")
    func backupV2() throws {
        let card = Card(
            originalInput: "yatta",
            romaji: "yatta",
            kana: "やった",
            translationIT: "evviva",
            origine: CardOrigin.banco.rawValue,
            situazione: 3,
            escludiDalQuiz: true
        )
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
        #expect(decoded.version == KotobaBackup.currentVersion)
        #expect(decoded.cards.count == 1)
        #expect(decoded.cards[0].origine == "banco")
        #expect(decoded.cards[0].situazione == 3)
        #expect(decoded.cards[0].escludiDalQuiz == true)
    }

    @Test("Un segmento vecchio senza tipo resta valido")
    func segmentWithoutType() throws {
        let json = """
        {"id":"00000000-0000-0000-0000-000000000001","romaji":"nani","kana":"なに","base_kana":"なに","base_romaji":"nani","significato_it":"cosa"}
        """
        let segment = try JSONDecoder().decode(Segment.self, from: Data(json.utf8))
        #expect(segment.romaji == "nani")
        #expect(segment.tipo == nil)
    }
}
