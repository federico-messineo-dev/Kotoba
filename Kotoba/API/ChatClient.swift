import Foundation

// Una battuta della chiacchierata. Non viene salvata: la sessione dura cinque scambi.
struct ChatTurn: Identifiable, Sendable {
    enum Role: String, Sendable { case user, assistant }

    let id: UUID
    let role: Role
    let text: String
    let kana: String?
    let romaji: String?
    let italian: String?
    let newPiece: String?

    init(id: UUID = UUID(), role: Role, text: String, kana: String? = nil, romaji: String? = nil, italian: String? = nil, newPiece: String? = nil) {
        self.id = id
        self.role = role
        self.text = text
        self.kana = kana
        self.romaji = romaji
        self.italian = italian
        self.newPiece = newPiece
    }

    var spokenKana: String? { kana }
}

struct ChatReply: Codable, Sendable {
    let kana: String
    let romaji: String
    let italiano: String
    let pezzoNuovo: String?

    enum CodingKeys: String, CodingKey {
        case kana, romaji, italiano
        case pezzoNuovo = "pezzo_nuovo"
    }
}

// Personaggio originale, non esistente: Momo. Poche parole, tono paziente.
enum ChatClient {
    static let systemPrompt = """
    Sei Momo, un amico immaginario che parla giapponese con un italiano principiante assoluto. Non sei un personaggio di anime, film o videogiochi: sei un personaggio originale e semplice. L'utente impara a orecchio, non conosce hiragana, katakana e kanji: per lui il testo principale è il romaji.

    COMPITO
    Rispondi a una battuta della conversazione con UNA sola frase giapponese breve, calda e naturale, adatta a un bambino che sta imparando. Poi ripeti la stessa frase in una forma leggermente più completa, come farebbe un genitore paziente, e insegna al massimo UN pezzo nuovo. Rispondi SEMPRE E SOLO con un oggetto json valido, senza testo prima o dopo e senza blocchi markdown.

    REGOLE
    1. Usa solo parole e frasi presenti in "conosciuto" o nel Banco; se una frase davvero naturale richiederebbe parole nuove, semplifica.
    2. La "risposta" deve essere corta (una frase), in romaji, e in kana per il sintetizzatore. Nel campo "italiano" traduci in italiano naturale.
    3. "pezzo_nuovo": al massimo uno, spiegato in italiano semplice, senza termini grammaticali. Se non serve, stringa vuota.
    4. Se l'utente scrive in italiano o in romaji grezzo, capisci il senso e rispondi in giapponese semplice. Non correggere con parole nuove.
    5. Non usare mai contenuti protetti da diritti, nomi di anime o personaggi esistenti.
    6. Tono calmo, niente esclamazioni a raffica, niente punteggi.

    SCHEMA
    {"kana":"","romaji":"","italiano":"","pezzo_nuovo":""}
    """

    static func reply(history: [ChatTurn], known: [String]) async throws -> ChatReply {
        guard let key = try KeychainStore.forProvider(AIConfiguration.current().provider).read(), !key.isEmpty else {
            throw ChatError.missingKey
        }

        let configuration = AIConfiguration.current()

        let knownText = known.prefix(40).joined(separator: "; ")
        var messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt + "\n\nConosciuto: \(knownText)"]
        ]
        for turn in history.suffix(8) {
            let text: String
            switch turn.role {
            case .user:
                text = turn.text
            case .assistant:
                text = "\(turn.kana ?? turn.text) (\(turn.romaji ?? "")) — \(turn.italian ?? "")"
            }
            messages.append(["role": turn.role.rawValue, "content": text])
        }

        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        let body = configuration.chatBody(messages: messages, maxTokens: 600)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ChatError.network
        }
        guard let http = response as? HTTPURLResponse else { throw ChatError.invalid }
        guard (200..<300).contains(http.statusCode) else {
            throw ChatError.http(http.statusCode)
        }

        struct Envelope: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String? }
                let message: Message
            }
            let choices: [Choice]
        }
        let envelope = try JSONDecoder().decode(Envelope.self, from: data)
        guard let content = envelope.choices.first?.message.content else {
            throw ChatError.invalid
        }
        let cleaned = content
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let reply = try? JSONDecoder().decode(ChatReply.self, from: Data(cleaned.utf8)) else {
            throw ChatError.invalid
        }
        guard !reply.kana.isEmpty, !reply.romaji.isEmpty, !reply.italiano.isEmpty else {
            throw ChatError.invalid
        }
        return reply
    }
}

enum ChatError: LocalizedError {
    case missingKey, network, invalid, http(Int)

    var errorDescription: String? {
        switch self {
        case .missingKey: "Aggiungi la chiave DeepSeek in Impostazioni per parlare con Momo."
        case .network: "Non riesco a raggiungere DeepSeek. Controlla la connessione."
        case .invalid: "Momo non ha risposto in modo chiaro. Riprova."
        case .http(let code): "DeepSeek ha risposto con un errore (\(code))."
        }
    }
}
