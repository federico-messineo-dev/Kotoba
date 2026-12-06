import Foundation
import SwiftUI
import UniformTypeIdentifiers

// Snapshot stabile di una carta: backup, Cestino e import.
// Gli UUID sono opzionali per leggere i backup v1/v2 senza id.
struct CardSnapshot: Codable {
    var id: UUID?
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
    var origine: String?
    var situazione: Int?
    var escludiDalQuiz: Bool?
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

    init(card: Card) {
        id = card.id
        originalInput = card.originalInput
        context = card.context
        romaji = card.romaji
        kana = card.kana
        kanji = card.kanji
        translationIT = card.translationIT
        literalTranslation = card.literalTranslation
        register = card.register
        confidence = card.confidence
        notes = card.notes
        segments = card.segments
        examples = card.examples
        alternatives = card.alternatives
        origine = card.origine
        situazione = card.situazione
        escludiDalQuiz = card.escludiDalQuiz
        createdAt = card.createdAt
        isIntroduced = card.isIntroduced
        introducedAt = card.introducedAt
        isSuspended = card.isSuspended
        recognitionBox = card.recognitionBox
        recognitionLastReview = card.recognitionLastReview
        recognitionNextReview = card.recognitionNextReview
        productionBox = card.productionBox
        productionLastReview = card.productionLastReview
        productionNextReview = card.productionNextReview
    }

    var identity: String {
        "\(kana)|\(romaji)|\(originalInput)|\(translationIT)"
    }

    func makeCard() -> Card {
        let card = Card(
            originalInput: originalInput,
            context: context,
            romaji: romaji,
            kana: kana,
            kanji: kanji,
            translationIT: translationIT,
            literalTranslation: literalTranslation,
            register: register,
            confidence: confidence,
            notes: notes,
            segments: segments,
            examples: examples,
            alternatives: alternatives,
            origine: origine ?? CardOrigin.captured.rawValue,
            situazione: situazione,
            escludiDalQuiz: escludiDalQuiz ?? false,
            createdAt: createdAt
        )
        if let id { card.id = id }
        card.isIntroduced = isIntroduced
        card.introducedAt = introducedAt
        card.isSuspended = isSuspended
        card.recognitionBox = recognitionBox
        card.recognitionLastReview = recognitionLastReview
        card.recognitionNextReview = recognitionNextReview
        card.productionBox = productionBox
        card.productionLastReview = productionLastReview
        card.productionNextReview = productionNextReview
        return card
    }
}

struct SentenceTrySnapshot: Codable {
    var id: UUID
    var cardID: UUID?
    var input: String
    var esito: String
    var data: Date
    var stadio: Int?
    var ingredientiRaw: String?
    var fraseUtente: String?
    var versioneNaturaleRaw: String?
    var pezzoNuovoID: String?
    var salvataCardID: UUID?

    init(_ sentenceTry: SentenceTry) {
        id = sentenceTry.id
        cardID = sentenceTry.cardID
        input = sentenceTry.input
        esito = sentenceTry.esito
        data = sentenceTry.data
        stadio = sentenceTry.stadio
        ingredientiRaw = sentenceTry.ingredientiRaw
        fraseUtente = sentenceTry.fraseUtente
        versioneNaturaleRaw = sentenceTry.versioneNaturaleRaw
        pezzoNuovoID = sentenceTry.pezzoNuovoID
        salvataCardID = sentenceTry.salvataCardID
    }

    func make() -> SentenceTry {
        SentenceTry(
            id: id,
            cardID: cardID,
            input: input,
            esito: esito,
            data: data,
            stadio: stadio,
            ingredientiRaw: ingredientiRaw,
            fraseUtente: fraseUtente,
            versioneNaturaleRaw: versioneNaturaleRaw,
            pezzoNuovoID: pezzoNuovoID,
            salvataCardID: salvataCardID
        )
    }
}

struct PieceSnapshot: Codable {
    var id: String
    var introdottoIl: Date
    var volteVisto: Int

    init(_ piece: Piece) {
        id = piece.id
        introdottoIl = piece.introdottoIl
        volteVisto = piece.volteVisto
    }

    func make() -> Piece {
        Piece(id: id, introdottoIl: introdottoIl, volteVisto: volteVisto)
    }
}

struct BancoProgressSnapshot: Codable {
    var chiave: String
    var stato: String
    var escluso: Bool
    var ultimaVolta: Date?
    var cardID: UUID?

    init(_ progress: BancoProgress) {
        chiave = progress.chiave
        stato = progress.stato
        escluso = progress.escluso
        ultimaVolta = progress.ultimaVolta
        cardID = progress.cardID
    }

    func make() -> BancoProgress {
        let progress = BancoProgress(chiave: chiave, cardID: cardID)
        progress.stato = stato
        progress.escluso = escluso
        progress.ultimaVolta = ultimaVolta
        return progress
    }
}

struct QuizAnswerSnapshot: Codable {
    var id: UUID
    var chiave: String
    var formato: String
    var livello: Int
    var corretta: Bool
    var orecchioPuro: Bool
    var data: Date

    init(_ answer: QuizAnswer) {
        id = answer.id
        chiave = answer.chiave
        formato = answer.formato
        livello = answer.livello
        corretta = answer.corretta
        orecchioPuro = answer.orecchioPuro
        data = answer.data
    }

    func make() -> QuizAnswer {
        QuizAnswer(
            id: id,
            chiave: chiave,
            formato: QuizFormat(rawValue: formato) ?? .meaning,
            livello: livello,
            corretta: corretta,
            orecchioPuro: orecchioPuro,
            data: data
        )
    }
}

struct KotobaBackup: Codable {
    var version: Int
    var exportedAt: Date
    var cards: [CardSnapshot]
    var sentenceTries: [SentenceTrySnapshot]?
    var pieces: [PieceSnapshot]?
    var bancoProgress: [BancoProgressSnapshot]?
    var quizAnswers: [QuizAnswerSnapshot]?
    var deletedCards: [DeletedCardsStore.Record]?
    // Plist binario del dominio UserDefaults dell'app: impostazioni e store JSON.
    // Non contiene chiavi API (sono nel Keychain).
    var appDefaults: Data?

    static let currentVersion = 3

    init(
        version: Int = KotobaBackup.currentVersion,
        exportedAt: Date = .now,
        cards: [CardSnapshot],
        sentenceTries: [SentenceTrySnapshot]? = nil,
        pieces: [PieceSnapshot]? = nil,
        bancoProgress: [BancoProgressSnapshot]? = nil,
        quizAnswers: [QuizAnswerSnapshot]? = nil,
        deletedCards: [DeletedCardsStore.Record]? = nil,
        appDefaults: Data? = nil
    ) {
        self.version = version
        self.exportedAt = exportedAt
        self.cards = cards
        self.sentenceTries = sentenceTries
        self.pieces = pieces
        self.bancoProgress = bancoProgress
        self.quizAnswers = quizAnswers
        self.deletedCards = deletedCards
        self.appDefaults = appDefaults
    }
}

struct KotobaBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var backup: KotobaBackup

    init(backup: KotobaBackup) {
        self.backup = backup
    }

    init(cards: [Card]) {
        backup = KotobaBackup(cards: cards.map(CardSnapshot.init))
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        backup = try decoder.decode(KotobaBackup.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(backup)
        return FileWrapper(regularFileWithContents: data)
    }
}
