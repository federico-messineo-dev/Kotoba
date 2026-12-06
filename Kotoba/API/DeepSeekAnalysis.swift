import Foundation

// Risposta JSON di DeepSeek. Le chiavi italiane sono mappate su nomi inglesi.
struct DeepSeekAnalysis: Codable, Sendable {
    struct Phrase: Codable, Sendable {
        var romaji: String
        var kana: String
        var kanji: String
    }

    struct SegmentDTO: Codable, Sendable {
        var romaji: String
        var kana: String
        var baseKana: String
        var baseRomaji: String
        var meaningIT: String
        var tipo: String?

        enum CodingKeys: String, CodingKey {
            case romaji
            case kana
            case baseKana = "base_kana"
            case baseRomaji = "base_romaji"
            case meaningIT = "significato_it"
            case tipo
        }
    }

    struct ExampleDTO: Codable, Sendable {
        var romaji: String
        var kana: String
        var italian: String
        var situation: String

        enum CodingKeys: String, CodingKey {
            case romaji
            case kana
            case italian = "italiano"
            case situation = "situazione"
        }
    }

    struct AlternativeDTO: Codable, Sendable {
        var romaji: String
        var kana: String
        var shortTranslationIT: String
        var confidence: String

        enum CodingKeys: String, CodingKey {
            case romaji
            case kana
            case shortTranslationIT = "traduzione_it_breve"
            case confidence = "confidenza"
        }
    }

    var status: String
    var confidence: String
    var phrase: Phrase
    var translationIT: String
    var literalTranslation: String
    var register: String
    var segmenti: [SegmentDTO]
    var esempi: [ExampleDTO]
    var ipotesiAlternative: [AlternativeDTO]
    var notes: String

    enum CodingKeys: String, CodingKey {
        case status = "stato"
        case confidence = "confidenza"
        case phrase = "frase"
        case translationIT = "traduzione_it"
        case literalTranslation = "traduzione_letterale"
        case register = "registro"
        case segmenti
        case esempi
        case ipotesiAlternative = "ipotesi_alternative"
        case notes = "note"
    }

    static let allowedStatuses = ["ok", "ambiguo", "non_riconosciuto"]
    static let allowedRegisters = ["confidenziale", "neutro", "educato", "formale", "volgare"]

    var normalizedRegister: String {
        Self.allowedRegisters.contains(register) ? register : "neutro"
    }

    var segments: [Segment] {
        segmenti.map {
            Segment(
                romaji: $0.romaji,
                kana: $0.kana,
                baseKana: $0.baseKana,
                baseRomaji: $0.baseRomaji,
                meaningIT: $0.meaningIT,
                tipo: $0.tipo
            )
        }
    }

    var examples: [ExamplePhrase] {
        esempi.map {
            ExamplePhrase(
                romaji: $0.romaji,
                kana: $0.kana,
                italian: $0.italian,
                situation: $0.situation
            )
        }
    }

    var alternatives: [AlternativeHypothesis] {
        ipotesiAlternative.map {
            AlternativeHypothesis(
                romaji: $0.romaji,
                kana: $0.kana,
                shortTranslationIT: $0.shortTranslationIT,
                confidence: $0.confidence
            )
        }
    }

    func validationError() -> String? {
        guard Self.allowedStatuses.contains(status) else {
            return "Stato sconosciuto: \(status)."
        }

        switch status {
        case "ok", "ambiguo":
            guard !phrase.romaji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !phrase.kana.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !translationIT.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return "La risposta non contiene romaji, kana o traduzione."
            }
            guard !segmenti.isEmpty else {
                return "La risposta non contiene segmenti."
            }
            if status == "ambiguo", ipotesiAlternative.isEmpty {
                return "Lo stato è ambiguo ma non ci sono ipotesi alternative."
            }
            return nil

        case "non_riconosciuto":
            return nil

        default:
            return "Stato non valido."
        }
    }
}
