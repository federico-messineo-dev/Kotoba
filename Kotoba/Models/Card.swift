import Foundation
import SwiftData

// Una carta salvata. Gli assi riconosco/produco hanno scatola e scadenza separate.
@Model
final class Card {
    @Attribute(.unique) var id: UUID
    var originalInput: String
    var context: String
    var romaji: String
    var kana: String
    var kanji: String
    var translationIT: String
    var literalTranslation: String
    var register: String
    var confidence: String
    var notes: String
    var segments: [Segment]
    var examples: [ExamplePhrase]
    var alternatives: [AlternativeHypothesis]
    var origineRaw: String?
    var situazione: Int?
    var escludiDalQuizRaw: Bool?
    var createdAt: Date
    var isIntroduced: Bool
    var introducedAt: Date?
    var isSuspended: Bool
    var recognitionBox: Int
    var recognitionLastReview: Date?
    var recognitionNextReview: Date?
    var productionBox: Int
    var productionLastReview: Date?
    var productionNextReview: Date?

    init(
        originalInput: String,
        context: String = "",
        romaji: String,
        kana: String,
        kanji: String = "",
        translationIT: String,
        literalTranslation: String = "",
        register: String = "neutro",
        confidence: String = "media",
        notes: String = "",
        segments: [Segment] = [],
        examples: [ExamplePhrase] = [],
        alternatives: [AlternativeHypothesis] = [],
        origine: String = CardOrigin.captured.rawValue,
        situazione: Int? = nil,
        escludiDalQuiz: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = UUID()
        self.originalInput = originalInput
        self.context = context
        self.romaji = romaji
        self.kana = kana
        self.kanji = kanji
        self.translationIT = translationIT
        self.literalTranslation = literalTranslation
        self.register = register
        self.confidence = confidence
        self.notes = notes
        self.segments = segments
        self.examples = examples
        self.alternatives = alternatives
        self.origineRaw = origine
        self.situazione = situazione
        self.escludiDalQuizRaw = escludiDalQuiz
        self.createdAt = createdAt
        self.isIntroduced = false
        self.introducedAt = nil
        self.isSuspended = false
        self.recognitionBox = 1
        self.recognitionLastReview = nil
        self.recognitionNextReview = nil
        self.productionBox = 1
        self.productionLastReview = nil
        self.productionNextReview = nil
    }

    // Campi v2 opzionali nello store per la migrazione leggera; le viste usano i default.
    var origine: String {
        get { origineRaw ?? CardOrigin.captured.rawValue }
        set { origineRaw = newValue }
    }

    var escludiDalQuiz: Bool {
        get { escludiDalQuizRaw ?? false }
        set { escludiDalQuizRaw = newValue }
    }

    // Una carta è dovuta se almeno un asse scade entro la fine di oggi.
    var isDueToday: Bool {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return false }
        let recognitionDue = recognitionNextReview.map { $0 < end } ?? false
        let productionDue = productionNextReview.map { $0 < end } ?? false
        return recognitionDue || productionDue
    }
}
