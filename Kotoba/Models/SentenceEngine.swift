import Foundation
import SwiftData

struct SentenceRecipe {
    let stage: Int
    let ingredients: [Card]
    let allowedPieces: [StagePiece]
    let knownPieces: [StagePiece]
    let newPiece: StagePiece?
    let vocabulary: [Card]
    var composition: CompositionRecipe? = nil

    var ingredientsLine: String {
        ingredients.map { "\($0.romaji) = \($0.translationIT)" }.joined(separator: "; ")
    }

    var vocabularyLine: String {
        vocabulary.map { "\($0.romaji) = \($0.translationIT)" }.joined(separator: "; ")
    }

    var allowedLine: String {
        guard !allowedPieces.isEmpty else { return "nessuno" }
        return allowedPieces.map { "\($0.id) = \($0.kana), \($0.descrizione)" }.joined(separator: "; ")
    }

    var knownLine: String {
        guard !knownPieces.isEmpty else { return "nessuno" }
        return knownPieces.map(\.id).joined(separator: ", ")
    }
}

struct SentenceFeedback: Codable, Sendable, Equatable {
    struct Natural: Codable, Sendable, Equatable {
        let romaji: String
        let kana: String
        let traduzioneIT: String

        enum CodingKeys: String, CodingKey {
            case romaji, kana
            case traduzioneIT = "traduzione_it"
        }
    }

    struct NewPiece: Codable, Sendable, Equatable {
        struct Example: Codable, Sendable, Equatable {
            let romaji: String
            let kana: String
            let italiano: String
        }

        let tipo: String
        let id: String
        let romaji: String
        let kana: String
        let spiegazioneIT: String
        let esempio: Example

        enum CodingKeys: String, CodingKey {
            case tipo, id, romaji, kana, esempio
            case spiegazioneIT = "spiegazione_it"
        }

        var isNone: Bool { tipo == "nessuno" || id.isEmpty }
    }

    let esito: String
    let capito: String
    let versioneNaturale: Natural
    let pezzoNuovo: NewPiece
    let hoLasciatoStare: String
    let incoraggiamento: String

    enum CodingKeys: String, CodingKey {
        case esito, capito
        case versioneNaturale = "versione_naturale"
        case pezzoNuovo = "pezzo_nuovo"
        case hoLasciatoStare = "ho_lasciato_stare"
        case incoraggiamento
    }

    var isValid: Bool {
        let validEsiti = ["ok", "quasi", "da_rivedere", "non_capito"]
        guard validEsiti.contains(esito) else { return false }
        if esito == "non_capito" { return !capito.isEmpty }
        return !versioneNaturale.romaji.isEmpty && !versioneNaturale.kana.isEmpty
    }
}

enum SentenceEngine {
    static func makeRecipe(
        cards: [Card],
        pieces: [Piece],
        stageOverride: Int? = nil,
        sentenceTries: [SentenceTry] = [],
        preferredCardIDs: [UUID] = []
    ) -> SentenceRecipe? {
        let knownCards = cards.filter { $0.isIntroduced && $0.recognitionBox >= 2 }
        guard knownCards.count >= 2 else { return nil }

        let knownIDs = Set(pieces.map(\.id))
        // Lo stadio avanza con le frasi salvate e riuscite, non con i pezzi:
        // lo stadio 1 non ha pezzi da insegnare, quindi contare i pezzi lo
        // lascerebbe bloccato per sempre. La prima frase salvata apre lo stadio 2.
        let completed = sentenceTries.filter {
            $0.salvataCardID != nil && ($0.esito == "ok" || $0.esito == "quasi")
        }.count
        let stage = stageOverride ?? min(6, max(1, completed + 1))
        let currentPieces = BancoStore.stage(stage)?.pezzi ?? []
        let knownStagePieces = BancoStore.piecesUpTo(stage).filter { knownIDs.contains($0.id) }
        let allowed = currentPieces.filter { !knownIDs.contains($0.id) }
        let newPiece = allowed.first

        let ordered = knownCards.sorted {
            if $0.recognitionBox != $1.recognitionBox { return $0.recognitionBox > $1.recognitionBox }
            return $0.createdAt > $1.createdAt
        }
        let preferred = preferredCardIDs.isEmpty ? [] : ordered.filter { preferredCardIDs.contains($0.id) }
        let ingredients: [Card]
        if preferred.isEmpty {
            ingredients = Array(ordered.prefix(2))
        } else {
            let rest = ordered.filter { !preferredCardIDs.contains($0.id) }
            ingredients = Array((preferred + rest).prefix(2))
        }
        let vocabulary = Array(
            knownCards.sorted { $0.createdAt > $1.createdAt }.prefix(40)
        )

        return SentenceRecipe(
            stage: stage,
            ingredients: ingredients,
            allowedPieces: allowed,
            knownPieces: knownStagePieces,
            newPiece: newPiece,
            vocabulary: vocabulary
        )
    }

    // Ricetta costruita da uno schema (CompositionView): gli ingredienti sono
    // segmenti già scelti, non due carte intere.
    static func makeCompositionRecipe(
        composition: CompositionRecipe,
        cards: [Card],
        pieces: [Piece]
    ) -> SentenceRecipe? {
        guard composition.parts.count == composition.frame.slots.count else { return nil }
        let known = Set(pieces.map(\.id))
        let required = composition.frame.requiredPieces
        let knownPieces = required.filter { known.contains($0.id) }
        let newPiece = required.first { !known.contains($0.id) }

        var ingredients: [Card] = []
        for part in composition.parts {
            guard let card = cards.first(where: { $0.id == part.cardID }) else { continue }
            if !ingredients.contains(where: { $0.id == card.id }) {
                ingredients.append(card)
            }
        }
        let vocabulary = Array(
            ingredients.sorted { $0.createdAt > $1.createdAt }.prefix(40)
        )

        return SentenceRecipe(
            stage: composition.frame.livello,
            ingredients: ingredients,
            allowedPieces: required,
            knownPieces: knownPieces,
            newPiece: newPiece,
            vocabulary: vocabulary,
            composition: composition
        )
    }

    static func userPrompt(
        recipe: SentenceRecipe,
        phrase: String,
        intent: String
    ) -> String {
        var lines = """
        stadio: \(recipe.stage)
        pezzi_ammessi_ora: \(recipe.allowedLine)
        pezzi_gia_insegnati: \(recipe.knownLine)
        vocabolario_noto: \(recipe.vocabularyLine)
        ingredienti: \(recipe.ingredientsLine)
        frase_utente: "\(phrase)"
        intento_it: "\(intent.isEmpty ? "non indicato" : intent)"
        """
        if let composition = recipe.composition {
            let parts = composition.parts
                .map { "\($0.romaji) (\($0.kana)) = \($0.significato)" }
                .joined(separator: "; ")
            lines += "\nschema: \(composition.frame.schema)"
            lines += "\ningredienti_scelti: \(parts)"
            lines += "\nitaliano_atteso: \(composition.italian)"
            if let newPiece = recipe.newPiece {
                lines += "\npezzo_da_insegnare: \(newPiece.id) = \(newPiece.kana), \(newPiece.descrizione)"
            }
        }
        lines += "\nRispondi solo con l'oggetto json."
        return lines
    }

    // Guardia locale: il pezzo nuovo deve essere ammesso e non già insegnato.
    static func sanitize(
        _ feedback: SentenceFeedback,
        allowedPieces: [StagePiece],
        knownPieces: [StagePiece]
    ) -> SentenceFeedback {
        let allowedIDs = Set(allowedPieces.map(\.id))
        let knownIDs = Set(knownPieces.map(\.id))
        guard !feedback.pezzoNuovo.isNone,
              allowedIDs.contains(feedback.pezzoNuovo.id),
              !knownIDs.contains(feedback.pezzoNuovo.id)
        else {
            return SentenceFeedback(
                esito: feedback.esito,
                capito: feedback.capito,
                versioneNaturale: feedback.versioneNaturale,
                pezzoNuovo: SentenceFeedback.NewPiece(
                    tipo: "nessuno",
                    id: "",
                    romaji: "",
                    kana: "",
                    spiegazioneIT: "",
                    esempio: .init(romaji: "", kana: "", italiano: "")
                ),
                hoLasciatoStare: feedback.hoLasciatoStare,
                incoraggiamento: feedback.incoraggiamento
            )
        }
        return feedback
    }
}
