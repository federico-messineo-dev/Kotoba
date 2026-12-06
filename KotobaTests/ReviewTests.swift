import Foundation
import Testing
@testable import Kotoba

@Suite("RomajiNormalizer")
struct RomajiNormalizerTests {
    @Test("Coppie del brief")
    func briefPairs() {
        #expect(RomajiNormalizer.normalize("ohayō") == "ohayo")
        #expect(RomajiNormalizer.normalize("ohayou") == "ohayo")
        #expect(RomajiNormalizer.normalize("shi") == "shi")
        #expect(RomajiNormalizer.normalize("si") == "shi")
        #expect(RomajiNormalizer.normalize("ja") == RomajiNormalizer.normalize("zya"))
        #expect(RomajiNormalizer.normalize("ja") == RomajiNormalizer.normalize("jya"))
        #expect(RomajiNormalizer.normalize("shin'ya") == RomajiNormalizer.normalize("shinya"))
    }

    @Test("Kunrei e lunghe")
    func kunreiAndLongVowels() {
        #expect(RomajiNormalizer.normalize("sya") == "sha")
        #expect(RomajiNormalizer.normalize("syu") == "shu")
        #expect(RomajiNormalizer.normalize("syo") == "sho")
        #expect(RomajiNormalizer.normalize("tya") == "cha")
        #expect(RomajiNormalizer.normalize("tu") == "tsu")
        #expect(RomajiNormalizer.normalize("hu") == "fu")
        #expect(RomajiNormalizer.normalize("shu") == "shu")
        #expect(RomajiNormalizer.normalize("chu") == "chu")
        #expect(RomajiNormalizer.normalize("chotto") == "chotto")
        #expect(RomajiNormalizer.normalize("tōkyō") == "tokyo")
        #expect(RomajiNormalizer.normalize("toukyou") == "tokyo")
    }
}

@Suite("SRSEngine")
struct SRSTests {
    private func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    @Test("Intervalli per scatola")
    func intervals() {
        let calendar = utcCalendar()
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        #expect(SRSEngine.intervals == [1, 3, 7, 14, 30])
        let first = SRSEngine.nextReview(correct: true, currentBox: 1, from: start, calendar: calendar)
        #expect(first.box == 2)
        #expect(calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: first.date).day == 3)
        let wrong = SRSEngine.nextReview(correct: false, currentBox: 5, from: start, calendar: calendar)
        #expect(wrong.box == 1)
        #expect(calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: wrong.date).day == 1)
    }

    @Test("È dovuta entro oggi")
    func due() {
        let calendar = utcCalendar()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        #expect(SRSEngine.isDue(calendar.startOfDay(for: now), now: now, calendar: calendar))
        #expect(SRSEngine.isDue(now.addingTimeInterval(-60), now: now, calendar: calendar))
        #expect(!SRSEngine.isDue(now.addingTimeInterval(86_400 * 2), now: now, calendar: calendar))
        #expect(!SRSEngine.isDue(nil, now: now, calendar: calendar))
    }

    @Test("Introduzione e ripasso aggiornano l'asse giusto")
    func applyReview() {
        let card = Card(
            originalInput: "nani yatten no",
            romaji: "nani yatten no",
            kana: "なにやってんの",
            kanji: "何やってんの",
            translationIT: "Ma che stai facendo?",
            literalTranslation: "cosa stai facendo",
            register: "confidenziale",
            segments: [Segment(romaji: "nani", kana: "なに", baseKana: "なに", baseRomaji: "nani", meaningIT: "cosa")],
            examples: []
        )
        card.introduce()
        #expect(card.isIntroduced)
        #expect(card.recognitionBox == 1)
        #expect(card.recognitionNextReview != nil)
        card.applyReview(axis: .recognition, correct: true)
        #expect(card.recognitionBox == 2)
        #expect(card.productionBox == 1)
        card.applyReview(axis: .production, correct: false)
        #expect(card.productionBox == 1)
    }

    @Test("Completa la frase esclude le particelle")
    func fillInPrompt() {
        let card = Card(
            originalInput: "nani yatten no",
            romaji: "nani yatten no",
            kana: "なにやってんの",
            kanji: "何やってんの",
            translationIT: "Ma che stai facendo?",
            literalTranslation: "cosa stai facendo",
            register: "confidenziale",
            segments: [
                Segment(romaji: "nani", kana: "なに", baseKana: "なに", baseRomaji: "nani", meaningIT: "cosa"),
                Segment(romaji: "yatten", kana: "やってん", baseKana: "やる", baseRomaji: "yaru", meaningIT: "fare"),
                Segment(romaji: "no", kana: "の", baseKana: "の", baseRomaji: "no", meaningIT: "particella")
            ],
            examples: []
        )
        let prompt = card.makeFillInPrompt()
        #expect(prompt != nil)
        #expect(prompt?.hidden.baseKana == "なに")
        #expect(prompt?.maskedRomaji == "____ yatten no")
        #expect(prompt?.accepts("nani") == true)
        #expect(prompt?.accepts("なに") == true)
        #expect(prompt?.accepts("yatten") == false)
    }

    @Test("La sessione rispetta le modalità e il limite")
    func session() {
        let cards: [Card] = (0..<5).map { index in
            let card = Card(
                originalInput: "input \(index)",
                romaji: "kotoba \(index)",
                kana: "ことば",
                kanji: "言葉",
                translationIT: "parola \(index)",
                literalTranslation: "parola",
                register: "neutro",
                segments: [Segment(romaji: "kotoba", kana: "ことば", baseKana: "ことば", baseRomaji: "kotoba", meaningIT: "parola")],
                examples: []
            )
            card.introduce()
            return card
        }
        let items = ReviewSession.make(cards: cards)
        #expect(items.count <= ReviewSession.maxItems)
        #expect(items.contains { $0.mode == .recognition })
        #expect(items.contains { $0.mode == .productionSpeak })
        #expect(ReviewSession.recognitionOptions(for: cards[0], among: cards).count == 4)
    }
}
