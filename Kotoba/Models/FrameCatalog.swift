import Foundation

// Una parola richiesta da uno schema: です, ください, いきます, すき.
// Viene insegnata come un Piece, non come una particella dello stadio.
struct FrameWord: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let romaji: String
    let kana: String
    let descrizione: String

    var stagePiece: StagePiece {
        StagePiece(id: id, kana: kana, descrizione: descrizione)
    }
}

// Una casella dello schema: N (nome), V (verbo), Adj (aggettivo).
struct FrameSlot: Codable, Hashable, Sendable {
    let ruolo: String
    let tipo: String
    let esempio: String
}

// Uno schema di frase: "[N] desu", "[V] no", "[N] wa [Adj] desu".
struct SentenceFrame: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let livello: Int
    let titolo: String
    let schema: String
    let italiano: String
    let slots: [FrameSlot]
    let pezzo: String?
    let parole: [FrameWord]
    let nota: String

    // Le parole fisse dello schema, senza le caselle.
    var fixedTokens: [String] {
        schema
            .replacingOccurrences(of: "[N]", with: " ")
            .replacingOccurrences(of: "[V]", with: " ")
            .replacingOccurrences(of: "[Adj]", with: " ")
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
    }

    /// Lo schema in kana, con le parole fisse e il pezzo nella scrittura
    /// giusta (は, の, を, ...). `no-domanda` e `no-possesso` scrivono の.
    var kanaTemplate: String {
        var result = schema
        for word in parole {
            result = result.replacingOccurrences(of: word.romaji, with: word.kana)
        }
        if let pezzo {
            let token: String
            switch pezzo {
            case "no-domanda", "no-possesso": token = "no"
            default: token = pezzo
            }
            let kana = FrameCatalog.stagePiece(id: pezzo)?.kana ?? token
            result = result.replacingOccurrences(of: token, with: kana)
        }
        return result
    }

    var requiredPieces: [StagePiece] {
        var pieces: [StagePiece] = []
        if let pezzo, let stagePiece = FrameCatalog.stagePiece(id: pezzo) {
            pieces.append(stagePiece)
        }
        pieces.append(contentsOf: parole.map(\.stagePiece))
        var seen = Set<String>()
        return pieces.filter { seen.insert($0.id).inserted }
    }
}

// Una parola che l'app può proporre quando manca una casella.
struct SlotWord: Identifiable, Hashable, Sendable {
    let id: String
    let romaji: String
    let kana: String
    let significato: String
    let tipo: String
    let livello: Int
}

enum FrameCatalog {
    static let all: [SentenceFrame] = load("Frames")

    // Parole concrete, di livello basso, per riempire una casella vuota.
    // Non sono un corso: sono i primi nomi/verbi/aggettivi che rendono
    // possibile una frase completa.
    static let vocabulary: [SlotWord] = [
        SlotWord(id: "mizu", romaji: "mizu", kana: "みず", significato: "acqua", tipo: "sostantivo", livello: 1),
        SlotWord(id: "sushi", romaji: "sushi", kana: "すし", significato: "sushi", tipo: "sostantivo", livello: 1),
        SlotWord(id: "neko", romaji: "neko", kana: "ねこ", significato: "gatto", tipo: "sostantivo", livello: 1),
        SlotWord(id: "inu", romaji: "inu", kana: "いぬ", significato: "cane", tipo: "sostantivo", livello: 1),
        SlotWord(id: "hon", romaji: "hon", kana: "ほん", significato: "libro", tipo: "sostantivo", livello: 1),
        SlotWord(id: "ie", romaji: "ie", kana: "いえ", significato: "casa", tipo: "sostantivo", livello: 1),
        SlotWord(id: "gakkou", romaji: "gakkou", kana: "がっこう", significato: "scuola", tipo: "sostantivo", livello: 2),
        SlotWord(id: "tomodachi", romaji: "tomodachi", kana: "ともだち", significato: "amico", tipo: "sostantivo", livello: 2),
        SlotWord(id: "sensei", romaji: "sensei", kana: "せんせい", significato: "insegnante", tipo: "sostantivo", livello: 2),
        SlotWord(id: "taberu", romaji: "taberu", kana: "たべる", significato: "mangiare", tipo: "verbo", livello: 2),
        SlotWord(id: "iku", romaji: "iku", kana: "いく", significato: "andare", tipo: "verbo", livello: 2),
        SlotWord(id: "miru", romaji: "miru", kana: "みる", significato: "vedere", tipo: "verbo", livello: 2),
        SlotWord(id: "oishii", romaji: "oishii", kana: "おいしい", significato: "buono", tipo: "aggettivo", livello: 2),
        SlotWord(id: "kawaii", romaji: "kawaii", kana: "かわいい", significato: "carino", tipo: "aggettivo", livello: 2),
        SlotWord(id: "genki", romaji: "genki", kana: "げんき", significato: "bene", tipo: "aggettivo", livello: 1),
        SlotWord(id: "takai", romaji: "takai", kana: "たかい", significato: "alto o costoso", tipo: "aggettivo", livello: 2)
    ]

    static func frames(upTo stage: Int) -> [SentenceFrame] {
        all.filter { $0.livello <= stage }
    }

    static func stagePiece(id: String) -> StagePiece? {
        BancoStore.piecesUpTo(6).first { $0.id == id }
    }

    // Controllo usato dai test e dal caricamento: un errore qui è un dato
    // sbagliato, non una scusa per inventare una frase.
    static func validate() -> [String] {
        var errors: [String] = []
        guard !all.isEmpty else { return ["Frames.json non caricato"] }
        if all.count < 12 { errors.append("Servono almeno 12 schemi") }

        var ids = Set<String>()
        for frame in all {
            if !ids.insert(frame.id).inserted {
                errors.append("Id duplicato: \(frame.id)")
            }
            if !(1...6).contains(frame.livello) {
                errors.append("Livello fuori scala in \(frame.id)")
            }
            if frame.slots.isEmpty {
                errors.append("Nessuna casella in \(frame.id)")
            }
            if frame.schema.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errors.append("Schema vuoto in \(frame.id)")
            }
            if frame.italiano.isEmpty || frame.nota.isEmpty {
                errors.append("Testi mancanti in \(frame.id)")
            }
            for slot in frame.slots {
                if !["N", "V", "Adj"].contains(slot.ruolo) {
                    errors.append("Ruolo sconosciuto \(slot.ruolo) in \(frame.id)")
                }
                if !["sostantivo", "verbo", "aggettivo"].contains(slot.tipo) {
                    errors.append("Tipo sconosciuto \(slot.tipo) in \(frame.id)")
                }
                if !frame.schema.contains("[\(slot.ruolo)]") {
                    errors.append("Casella \(slot.ruolo) non presente nello schema \(frame.id)")
                }
            }
            if let pezzo = frame.pezzo, stagePiece(id: pezzo) == nil {
                errors.append("Pezzo \(pezzo) inesistente in \(frame.id)")
            }
            var wordIDs = Set<String>()
            for word in frame.parole {
                if word.id.isEmpty || word.romaji.isEmpty || word.kana.isEmpty {
                    errors.append("Parola incompleta in \(frame.id)")
                }
                if !wordIDs.insert(word.id).inserted {
                    errors.append("Parola duplicata \(word.id) in \(frame.id)")
                }
            }
        }
        return errors
    }

    private static func load<T: Decodable>(_ name: String) -> [T] {
        guard
            let url = Bundle.main.url(forResource: name, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode([T].self, from: data)
        else {
            return []
        }
        return decoded
    }
}
