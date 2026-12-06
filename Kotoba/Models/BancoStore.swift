import Foundation

// Contenuto del Banco, letto dal bundle. Non viene rigenerato con DeepSeek.
struct BancoExpression: Codable, Identifiable, Hashable, Sendable {
    let romaji: String
    let kana: String
    let significato: String
    let livello: Int
    let situazione: Int?
    let pacchetto: String

    var id: String { romaji }
    var isSoundEffect: Bool { pacchetto == "suoni" }
}

struct StagePiece: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let kana: String
    let descrizione: String
}

struct StageDefinition: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let nome: String
    let pezzi: [StagePiece]

    var isEmpty: Bool { pezzi.isEmpty }
}

enum BancoStore {
    static let situations: [Int: String] = [
        1: "Sorpresa, stupore o dubbio",
        2: "D'accordo o capito",
        3: "Contento o sollevato",
        4: "Arrabbiato o contrario",
        5: "Saluto o cortesia",
        6: "Incitamento o determinazione",
        7: "Domanda o richiesta",
        8: "Triste o rassegnato"
    ]

    static let all: [BancoExpression] = load("banco")
    static let stages: [StageDefinition] = load("stadi")

    static func expression(for romaji: String) -> BancoExpression? {
        all.first { $0.romaji == romaji }
    }

    static func stage(_ id: Int) -> StageDefinition? {
        stages.first { $0.id == id }
    }

    static func piecesUpTo(_ stage: Int) -> [StagePiece] {
        stages.filter { $0.id <= stage }.flatMap(\.pezzi)
    }

    private static func load<T: Decodable>(_ name: String) -> [T] {
        guard
            let url = Bundle.main.url(forResource: name, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let value = try? JSONDecoder().decode([T].self, from: data)
        else {
            return []
        }
        return value
    }
}
