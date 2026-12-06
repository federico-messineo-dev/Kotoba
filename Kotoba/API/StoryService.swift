import Foundation

struct StoryLine: Codable, Sendable, Identifiable {
    var id: String { romaji + kana }
    let romaji: String
    let kana: String
    let italiano: String
}

struct Story: Codable, Sendable, Identifiable {
    var id: String { titolo + righe.map(\.romaji).joined() }
    let titolo: String
    let righe: [StoryLine]
}

// Storia da bambino: 5-6 righe quasi solo con parole già viste, una nuova.
// Chiamata da StoryView; il risultato è in UserDefaults, non in SwiftData.
@MainActor
enum StoryService {
    private static let lastKey = "kotoba.story.last"
    private static let dateKey = "kotoba.story.date"

    static func last() -> Story? {
        guard let data = UserDefaults.standard.data(forKey: lastKey) else { return nil }
        return try? JSONDecoder().decode(Story.self, from: data)
    }

    static func wasGeneratedToday() -> Bool {
        guard let date = UserDefaults.standard.object(forKey: dateKey) as? Date else { return false }
        return Calendar.current.isDateInToday(date)
    }

    static func generate(from cards: [Card]) async throws -> Story {
        guard let key = try KeychainStore.forProvider(AIConfiguration.current().provider).read(), !key.isEmpty else {
            throw DeepSeekError.missingKey
        }
        let configuration = AIConfiguration.current()
        let vocabulary = cards.prefix(30).map(\.romaji).joined(separator: ", ")
        let user = """
        Vocabolario che conosco: \(vocabulary.isEmpty ? "nessuno" : vocabulary)
        Scrivi una storia di 5-6 righe, semplice, con ripetizioni da libro per bambini, usando quasi solo questo vocabolario e al massimo una parola nuova.
        """
        let body = configuration.chatBody(
            messages: [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": user]
            ],
            maxTokens: 800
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
                let decoded = try JSONDecoder().decode(StoryEnvelope.self, from: data)
                let content = decoded.choices.first?.message.content ?? ""
                let story = try JSONDecoder().decode(Story.self, from: Data(content.utf8))
                guard !story.righe.isEmpty else { throw DeepSeekError.invalidResponse("Contenuto non valido") }
                UserDefaults.standard.set(try JSONEncoder().encode(story), forKey: lastKey)
                UserDefaults.standard.set(Date(), forKey: dateKey)
                return story
            } catch {
                if attempt == 1 { throw error }
            }
        }
        throw DeepSeekError.invalidResponse("Contenuto non valido")
    }

    private static let systemPrompt = """
    Sei un autore di storie per bambini che imparano il giapponese a orecchio. Scrivi in romaji semplice e in kana corretto. Rispondi sempre e solo con un oggetto json valido, senza testo prima o dopo.

    Scrivi una storia di 5-6 righe con un titolo. Usa quasi solo parole e frasi che l'utente conosce, con ripetizioni e un ritmo lento. Aggiungi al massimo una parola nuova. Ogni riga ha:
    "romaji" (Hepburn, parole separate, niente maiuscole salvo nomi),
    "kana" (solo kana, per il sintetizzatore vocale),
    "italiano" (traduzione naturale, breve).

    Schema:
    {"titolo": "", "righe": [{"romaji": "", "kana": "", "italiano": ""}]}

    Esempio:
    {"titolo":"La mattina di Momo","righe":[{"romaji":"asa desu","kana":"あさです","italiano":"È mattina."},{"romaji":"momo wa okimasu","kana":"ももはおきます","italiano":"Momo si sveglia."},{"romaji":"mizu o nomimasu","kana":"みずをのみます","italiano":"Beve dell'acqua."},{"romaji":"sore wa totemo oishii desu","kana":"それはとてもおいしいです","italiano":"È molto buona."},{"romaji":"mata asa desu","kana":"またあさです","italiano":"È di nuovo mattina."}]}
    """

    private struct StoryEnvelope: Decodable {
        let choices: [Choice]
        struct Choice: Decodable {
            let message: Message
            struct Message: Decodable { let content: String }
        }
    }
}
