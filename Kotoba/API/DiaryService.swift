import Foundation

struct DiaryCorrection: Codable, Sendable {
    let fraseRomaji: String
    let fraseKana: String
    let fraseItaliana: String
    let pezzoNuovo: String

    enum CodingKeys: String, CodingKey {
        case fraseRomaji = "frase_romaji"
        case fraseKana = "frase_kana"
        case fraseItaliana = "frase_italiana"
        case pezzoNuovo = "pezzo_nuovo"
    }
}

struct DiaryEntry: Codable, Identifiable, Sendable {
    let id: UUID
    let data: Date
    let testo: String
    let correzione: DiaryCorrection
}

// Mini-diario: la frase grezza diventa una frase corretta, con audio.
// Chiamato da DiaryView; vive in UserDefaults, non in SwiftData.
@MainActor
enum DiaryService {
    private static let key = "kotoba.diary.entries"

    static func entries() -> [DiaryEntry] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([DiaryEntry].self, from: data)) ?? []
    }

    static func add(_ entry: DiaryEntry) {
        var all = entries()
        all.insert(entry, at: 0)
        if all.count > 200 { all = Array(all.prefix(200)) }
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func correct(text: String, cards: [Card]) async throws -> DiaryCorrection {
        guard let key = try KeychainStore.forProvider(AIConfiguration.current().provider).read(), !key.isEmpty else {
            throw DeepSeekError.missingKey
        }
        let configuration = AIConfiguration.current()
        let vocabulary = cards.prefix(30).map(\.romaji).joined(separator: ", ")
        let user = """
        La mia frase grezza: "\(text)"
        Vocabolario che conosco: \(vocabulary.isEmpty ? "nessuno" : vocabulary)
        Correggila in giapponese naturale, semplice, usando solo ciò che conosco più al massimo un pezzo nuovo.
        """
        let body = configuration.chatBody(
            messages: [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": user]
            ],
            maxTokens: 400
        )
        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        for attempt in 0..<2 {
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                    throw DeepSeekError.http(code, "Risposta non valida")
                }
                let decoded = try JSONDecoder().decode(DiaryEnvelope.self, from: data)
                let content = decoded.content.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !content.isEmpty else { throw DeepSeekError.emptyContent }
                return try JSONDecoder().decode(DiaryCorrection.self, from: Data(content.utf8))
            } catch {
                if attempt == 1 { throw error }
            }
        }
        throw DeepSeekError.invalidResponse("Contenuto non valido")
    }

    private static let systemPrompt = """
    Sei un genitore paziente che aiuta un italiano a scrivere una frase in giapponese. Non conosce kanji: usa romaji e kana. Rispondi sempre e solo con un oggetto json valido, senza testo prima o dopo.

    Correggi la frase grezza in giapponese naturale e semplice, usando solo il vocabolario noto indicato e al massimo un pezzo nuovo. Non cambiare il senso. Restituisci:
    {"frase_romaji": "", "frase_kana": "", "frase_italiana": "", "pezzo_nuovo": ""}
    "pezzo_nuovo" è vuoto se non ne serve uno.

    Esempio:
    input "oggi ramen mangiato", output {"frase_romaji":"kyou wa raamen o tabemashita","frase_kana":"きょうはらーめんをたべました","frase_italiana":"Oggi ho mangiato il ramen.","pezzo_nuovo":"wa"}
    """

    private struct DiaryEnvelope: Decodable {
        let choices: [Choice]
        struct Choice: Decodable {
            let message: Message
            struct Message: Decodable { let content: String }
        }
        var content: String { choices.first?.message.content ?? "" }
    }
}
