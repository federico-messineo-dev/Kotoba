import Foundation
import SwiftData

// Origine di una carta: catturata a mano, presa dal Banco, costruita dall'utente.
enum CardOrigin: String, Codable, CaseIterable, Sendable {
    case captured = "catturata"
    case banco = "banco"
    case mine = "mia"
}

// Stato di un'espressione del Banco per l'utente.
enum BancoItemState: String, Codable, CaseIterable, Sendable {
    case notSeen = "nonVisto"
    case known = "noto"
    case toLearn = "daImparare"
}

// Formato di una domanda del quiz lampo.
enum QuizFormat: String, Codable, CaseIterable, Sendable {
    case meaning = "significato"
    case situation = "situazione"
    case response = "risposta"
}

@Model
final class BancoProgress {
    @Attribute(.unique) var chiave: String
    var stato: String
    var escluso: Bool
    var ultimaVolta: Date?
    var cardID: UUID?

    init(
        chiave: String,
        stato: BancoItemState = .notSeen,
        escluso: Bool = false,
        ultimaVolta: Date? = nil,
        cardID: UUID? = nil
    ) {
        self.chiave = chiave
        self.stato = stato.rawValue
        self.escluso = escluso
        self.ultimaVolta = ultimaVolta
        self.cardID = cardID
    }

    var itemState: BancoItemState {
        get { BancoItemState(rawValue: stato) ?? .notSeen }
        set { stato = newValue.rawValue }
    }
}

@Model
final class QuizAnswer {
    @Attribute(.unique) var id: UUID
    var chiave: String
    var formato: String
    var livello: Int
    var corretta: Bool
    var orecchioPuro: Bool
    var data: Date

    init(
        id: UUID = UUID(),
        chiave: String,
        formato: QuizFormat,
        livello: Int,
        corretta: Bool,
        orecchioPuro: Bool,
        data: Date = .now
    ) {
        self.id = id
        self.chiave = chiave
        self.formato = formato.rawValue
        self.livello = livello
        self.corretta = corretta
        self.orecchioPuro = orecchioPuro
        self.data = data
    }

    var quizFormat: QuizFormat {
        QuizFormat(rawValue: formato) ?? .meaning
    }
}

@Model
final class Piece {
    @Attribute(.unique) var id: String
    var introdottoIl: Date
    var volteVisto: Int

    init(id: String, introdottoIl: Date = .now, volteVisto: Int = 1) {
        self.id = id
        self.introdottoIl = introdottoIl
        self.volteVisto = volteVisto
    }
}

@Model
final class SentenceTry {
    @Attribute(.unique) var id: UUID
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

    init(
        id: UUID = UUID(),
        cardID: UUID? = nil,
        input: String,
        esito: String,
        data: Date = .now,
        stadio: Int? = nil,
        ingredientiRaw: String? = nil,
        fraseUtente: String? = nil,
        versioneNaturaleRaw: String? = nil,
        pezzoNuovoID: String? = nil,
        salvataCardID: UUID? = nil
    ) {
        self.id = id
        self.cardID = cardID
        self.input = input
        self.esito = esito
        self.data = data
        self.stadio = stadio
        self.ingredientiRaw = ingredientiRaw
        self.fraseUtente = fraseUtente
        self.versioneNaturaleRaw = versioneNaturaleRaw
        self.pezzoNuovoID = pezzoNuovoID
        self.salvataCardID = salvataCardID
    }
}
