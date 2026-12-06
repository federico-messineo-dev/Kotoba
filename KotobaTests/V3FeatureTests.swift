import Foundation
import Testing
@testable import Kotoba

@Suite("V3")
struct V3FeatureTests {
    @Test("Senza carte Un minuto parte dal Banco")
    func minuteWithNoCardsStartsQuiz() {
        let activity = MinutePlanner.choose(cards: [])
        if case .quiz = activity {
            // atteso
        } else {
            Issue.record("Senza carte dovrebbe proporre il quiz dal Banco")
        }
    }

    @Test("L'aggancio predefinito e quello personalizzato")
    func hooksWork() {
        #expect(HookStore.hook(for: "kowai")?.contains("cavoli") == true)
        let unique = "test-\(UUID().uuidString)"
        HookStore.set("prova buffa", for: unique)
        #expect(HookStore.hook(for: unique) == "prova buffa")
        HookStore.set("", for: unique)
        #expect(HookStore.hook(for: unique) == nil)
    }

    @Test("Le parole comuni hanno un'immagine")
    func wordImages() {
        #expect(WordImage.emoji(romaji: "ramen", translation: "ramen") == "🍜")
        #expect(WordImage.emoji(romaji: "neko", translation: "gatto") == "🐈")
        #expect(WordImage.emoji(romaji: "xyz", translation: "xyz") == nil)
    }

    @Test("Una storia si salva e si rilegge")
    func storyRoundTrip() throws {
        let story = Story(
            titolo: "La mattina",
            righe: [
                StoryLine(romaji: "asa desu", kana: "あさです", italiano: "È mattina."),
                StoryLine(romaji: "mizu o nomimasu", kana: "みずをのみます", italiano: "Beve acqua.")
            ]
        )
        let data = try JSONEncoder().encode(story)
        let decoded = try JSONDecoder().decode(Story.self, from: data)
        #expect(decoded.titolo == "La mattina")
        #expect(decoded.righe.count == 2)
    }

    @Test("L'ho sentita aggiorna il conteggio della settimana")
    func sightingCounts() {
        let unique = "test-\(UUID().uuidString)"
        SightingStore.add(expression: unique, romaji: unique)
        #expect(SightingStore.weekCount() >= 1)
    }
}
