import Foundation

// Un pezzo della frase: parola o particella, con la sua forma base.
struct Segment: Codable, Hashable, Identifiable {
    var id: UUID
    var romaji: String
    var kana: String
    var baseKana: String
    var baseRomaji: String
    var meaningIT: String
    var tipo: String?

    init(
        id: UUID = UUID(),
        romaji: String,
        kana: String,
        baseKana: String,
        baseRomaji: String,
        meaningIT: String,
        tipo: String? = nil
    ) {
        self.id = id
        self.romaji = romaji
        self.kana = kana
        self.baseKana = baseKana
        self.baseRomaji = baseRomaji
        self.meaningIT = meaningIT
        self.tipo = tipo
    }

    enum CodingKeys: String, CodingKey {
        case id
        case romaji
        case kana
        case baseKana = "base_kana"
        case baseRomaji = "base_romaji"
        case meaningIT = "significato_it"
        case tipo
    }
}

// Un esempio d'uso in un contesto diverso.
struct ExamplePhrase: Codable, Hashable, Identifiable {
    var id: UUID
    var romaji: String
    var kana: String
    var italian: String
    var situation: String

    init(
        id: UUID = UUID(),
        romaji: String,
        kana: String,
        italian: String,
        situation: String
    ) {
        self.id = id
        self.romaji = romaji
        self.kana = kana
        self.italian = italian
        self.situation = situation
    }

    enum CodingKeys: String, CodingKey {
        case id
        case romaji
        case kana
        case italian = "italiano"
        case situation = "situazione"
    }
}

// Un'interpretazione alternativa, usata quando lo stato è "ambiguo".
struct AlternativeHypothesis: Codable, Hashable, Identifiable {
    var id: UUID
    var romaji: String
    var kana: String
    var shortTranslationIT: String
    var confidence: String

    init(
        id: UUID = UUID(),
        romaji: String,
        kana: String,
        shortTranslationIT: String,
        confidence: String
    ) {
        self.id = id
        self.romaji = romaji
        self.kana = kana
        self.shortTranslationIT = shortTranslationIT
        self.confidence = confidence
    }

    enum CodingKeys: String, CodingKey {
        case id
        case romaji
        case kana
        case shortTranslationIT = "traduzione_it_breve"
        case confidence = "confidenza"
    }
}
