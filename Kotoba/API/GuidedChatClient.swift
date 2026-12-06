import Foundation

// Una risposta di Momo in una conversazione guidata. Non è la chat libera:
// qui il livello è scelto dal profilo e la scena ha un obiettivo preciso.
struct GuidedReply: Codable, Sendable {
    let kana: String
    let romaji: String
    let italiano: String
    let correzione: String?
    let suggerimento: String?
    let fine: Bool?

    enum CodingKeys: String, CodingKey {
        case kana, romaji, italiano, correzione, suggerimento, fine
    }
}

enum GuidedChatClient {
    static func systemPrompt(for scenario: ConversationScenario) -> String {
        let patterns = scenario.targetPatterns.joined(separator: "; ")
        let expressions = scenario.targetExpressions.joined(separator: "; ")
        return """
        Sei Momo, un amico immaginario che parla giapponese con un italiano principiante assoluto. Non sei un personaggio di anime, film o videogiochi: sei originale e semplice. L'utente impara a orecchio: per lui il testo principale è il romaji, il kana è secondario.

        SCENA
        Livello \(scenario.level): \(scenario.title).
        Situazione: \(scenario.setting)
        Interlocutore: \(scenario.partner). Registro: \(scenario.register).
        Obiettivo dell'utente: \(scenario.goal)
        Strutture utili: \(patterns)
        Parole utili: \(expressions)
        Turni massimi: \(scenario.maxTurns).

        REGOLE
        1. Parla SOLO in giapponese semplice; una frase breve per turno, adatta al livello \(scenario.level).
        2. Se l'utente scrive in italiano o romaji grezzo, capisci il senso e rispondi in giapponese. Non correggere con parole nuove.
        3. Se l'utente si blocca, semplifica e offri una sola possibilità; non spiegare la grammatica.
        4. Al massimo una correzione gentile e un suggerimento in italiano per turno; se non servono, stringa vuota.
        5. Quando arrivi all'ultimo turno previsto, chiudi con "fine": true e una frase di saluto naturale.
        6. Niente contenuti protetti, nomi di anime o personaggi esistenti; niente esclamazioni a raffica; tono calmo.
        7. Rispondi SEMPRE E SOLO con un oggetto json valido, senza testo prima o dopo e senza blocchi markdown.

        SCHEMA
        {"kana":"","romaji":"","italiano":"","correzione":"","suggerimento":"","fine":false}
        """
    }

    static func reply(scenario: ConversationScenario, history: [ChatTurn]) async throws -> GuidedReply {
        guard let key = try KeychainStore.forProvider(AIConfiguration.current().provider).read(), !key.isEmpty else {
            throw GuidedChatError.missingKey
        }
        let configuration = AIConfiguration.current()

        var messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt(for: scenario)]
        ]
        for turn in history.suffix(10) {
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
            throw GuidedChatError.network
        }
        guard let http = response as? HTTPURLResponse else { throw GuidedChatError.invalid }
        guard (200..<300).contains(http.statusCode) else {
            throw GuidedChatError.http(http.statusCode)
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
            throw GuidedChatError.invalid
        }
        let cleaned = content
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let reply = try? JSONDecoder().decode(GuidedReply.self, from: Data(cleaned.utf8)) else {
            throw GuidedChatError.invalid
        }
        guard !reply.kana.isEmpty, !reply.romaji.isEmpty, !reply.italiano.isEmpty else {
            throw GuidedChatError.invalid
        }
        return reply
    }
}

enum GuidedChatError: LocalizedError {
    case missingKey, network, invalid, http(Int)

    var errorDescription: String? {
        switch self {
        case .missingKey: "Aggiungi la chiave DeepSeek in Impostazioni per la conversazione guidata."
        case .network: "Non riesco a raggiungere DeepSeek. Controlla la connessione."
        case .invalid: "Momo non ha risposto in modo chiaro. Riprova."
        case .http(let code): "DeepSeek ha risposto con un errore (\(code))."
        }
    }
}

// Confronta ciò che l'utente ha detto con la frase attesa. Accetta il testo
// trascritto in kana dalla voce iOS oppure il romaji digitato.
struct RecallMatch: Sendable {
    let understood: Bool
    let covered: Int
    let total: Int
    let missing: [String]
}

enum RecallMatcher {
    static func isKana(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) }
    }

    static func normalizeKana(_ text: String) -> String {
        text.filter { !$0.isWhitespace && !$0.isPunctuation }
    }

    /// Lettura giapponese in romaji: trasforma kanji, kana o testo misto
    /// nella stessa pronuncia. 食べる e たべる diventano entrambi "taberu".
    static func reading(_ text: String) -> String {
        guard let tokenizer = CFStringTokenizerCreate(
            kCFAllocatorDefault,
            text as CFString,
            CFRangeMake(0, (text as NSString).length),
            kCFStringTokenizerUnitWordBoundary,
            Locale(identifier: "ja_JP") as CFLocale
        ) else { return "" }

        var latin = ""
        while CFStringTokenizerAdvanceToNextToken(tokenizer) != [] {
            if let attribute = CFStringTokenizerCopyCurrentTokenAttribute(
                tokenizer,
                kCFStringTokenizerAttributeLatinTranscription
            ) as? String {
                latin += attribute
            }
        }
        return RomajiNormalizer.normalize(latin)
    }

    static func match(expectedRomaji: String, expectedKana: String, expectedKanji: String = "", spoken: String) -> RecallMatch {
        let trimmed = spoken.trimmingCharacters(in: .whitespacesAndNewlines)
        if isKana(trimmed) {
            let expected = normalizeKana(expectedKana)
            let actual = normalizeKana(trimmed)
            let expectedKanjiText = normalizeKana(expectedKanji)
            let sameCharacters = !expected.isEmpty
                && (actual == expected || actual.contains(expected) || expected.contains(actual))
            let sameKanji = !expectedKanjiText.isEmpty
                && (actual == expectedKanjiText
                    || actual.contains(expectedKanjiText)
                    || expectedKanjiText.contains(actual))
            let expectedReading = reading(expectedKana)
            let actualReading = reading(trimmed)
            let sameReading = !expectedReading.isEmpty
                && !actualReading.isEmpty
                && (actualReading == expectedReading
                    || actualReading.contains(expectedReading)
                    || expectedReading.contains(actualReading))
            let understood = sameCharacters || sameKanji || sameReading
            return RecallMatch(understood: understood, covered: understood ? 1 : 0, total: 1, missing: understood ? [] : [expected])
        }

        let expectedTokens = expectedRomaji
            .split(separator: " ")
            .map { RomajiNormalizer.normalize(String($0)) }
            .filter { !$0.isEmpty }
        let actual = RomajiNormalizer.normalize(trimmed)
        let covered = expectedTokens.filter { token in
            !actual.isEmpty && (actual == token || actual.contains(token))
        }.count
        let missing = expectedTokens.filter { token in
            !actual.isEmpty && !actual.contains(token)
        }
        let ratio = expectedTokens.isEmpty ? 0 : Double(covered) / Double(expectedTokens.count)
        return RecallMatch(
            understood: ratio >= 0.6 && !actual.isEmpty,
            covered: covered,
            total: expectedTokens.count,
            missing: missing
        )
    }
}
