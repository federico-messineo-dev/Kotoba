import Foundation

// Client HTTP verso DeepSeek. La chiave arriva dal Keychain e non viene mai loggata.
enum DeepSeekClient {
    static func analyze(
        input: String,
        context: String?,
        confirmedChoice: String?
    ) async throws -> DeepSeekAnalysis {
        guard let key = try KeychainStore.forProvider(AIConfiguration.current().provider).read(), !key.isEmpty else {
            throw DeepSeekError.missingKey
        }

        var attempt = 0
        while true {
            do {
                return try await perform(
                    key: key,
                    input: input,
                    context: context,
                    confirmedChoice: confirmedChoice
                )
            } catch let error as DeepSeekError {
                if error.isRetryable, attempt == 0 {
                    attempt += 1
                    continue
                }
                throw error
            } catch is URLError {
                if attempt == 0 {
                    attempt += 1
                    continue
                }
                throw DeepSeekError.network
            }
        }
    }

    private static func perform(
        key: String,
        input: String,
        context: String?,
        confirmedChoice: String?
    ) async throws -> DeepSeekAnalysis {
        let configuration = AIConfiguration.current()
        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        let body = configuration.chatBody(
            messages: [
                ["role": "system", "content": DeepSeekConfig.systemPrompt],
                [
                    "role": "user",
                    "content": DeepSeekConfig.userPrompt(
                        input: input,
                        context: context,
                        confirmedChoice: confirmedChoice
                    )
                ]
            ],
            maxTokens: DeepSeekConfig.maxTokens
        )
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw DeepSeekError.network
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw DeepSeekError.http(0, "Risposta non HTTP.")
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let bodyText = String(data: data, encoding: .utf8) ?? ""
            throw DeepSeekError.http(httpResponse.statusCode, bodyText)
        }

        let envelope: APIResponse
        do {
            envelope = try JSONDecoder().decode(APIResponse.self, from: data)
        } catch {
            throw DeepSeekError.invalidResponse("Envelope API non decodificabile.")
        }

        guard let choice = envelope.choices.first else {
            throw DeepSeekError.invalidResponse("La risposta non contiene scelte.")
        }
        guard let content = choice.message.content,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DeepSeekError.emptyContent
        }
        if choice.finishReason == "length" {
            throw DeepSeekError.truncated
        }

        let cleaned = stripCodeFences(content)
        let analysis: DeepSeekAnalysis
        do {
            analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(cleaned.utf8))
        } catch {
            throw DeepSeekError.invalidJSON
        }
        if let validationError = analysis.validationError() {
            throw DeepSeekError.invalidResponse(validationError)
        }
        return analysis
    }

    private static func stripCodeFences(_ content: String) -> String {
        var text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.hasPrefix("```") else { return text }

        if let firstNewline = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: firstNewline)...])
        }
        if let closing = text.range(of: "```", options: .backwards) {
            text = String(text[..<closing.lowerBound])
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private struct APIResponse: Decodable {
        struct Choice: Decodable {
            let message: Message
            let finishReason: String?

            enum CodingKeys: String, CodingKey {
                case message
                case finishReason = "finish_reason"
            }
        }

        struct Message: Decodable {
            let content: String?
        }

        let choices: [Choice]
    }
}

enum DeepSeekError: LocalizedError {
    case missingKey
    case emptyContent
    case truncated
    case invalidJSON
    case invalidResponse(String)
    case http(Int, String)
    case network

    var isRetryable: Bool {
        switch self {
        case .emptyContent, .truncated, .invalidJSON, .invalidResponse, .network:
            return true
        case .missingKey, .http:
            return false
        }
    }

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Manca la chiave API. Inseriscila in Impostazioni."
        case .emptyContent:
            return "DeepSeek ha risposto senza contenuto. Riprova."
        case .truncated:
            return "La risposta è stata troncata. Riprova."
        case .invalidJSON:
            return "Risposta non valida, riprova."
        case .invalidResponse(let detail):
            return "Risposta non valida: \(detail)"
        case .http(let code, let body):
            if code == 401 || code == 403 {
                return "Chiave API rifiutata. Controllala in Impostazioni."
            }
            if code == 402 {
                return "Credito DeepSeek esaurito. Controlla il piano."
            }
            let shortBody = body.trimmingCharacters(in: .whitespacesAndNewlines).prefix(180)
            return "Errore DeepSeek \(code). \(shortBody)"
        case .network:
            return "Errore di rete. Controlla la connessione e riprova."
        }
    }
}
