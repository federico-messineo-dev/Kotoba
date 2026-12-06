import Foundation

struct SentenceClient {
    enum ClientError: LocalizedError {
        case missingKey
        case invalidResponse
        case truncated
        case server(String)

        var errorDescription: String? {
            switch self {
            case .missingKey: "Aggiungi la chiave API in Impostazioni."
            case .invalidResponse: "Non sono riuscito a capire la risposta, riprova."
            case .truncated: "La risposta era troppo lunga, riprova."
            case .server(let message): message
            }
        }
    }

    private struct ResponseBody: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String? }
            let message: Message
            let finishReason: String?
            enum CodingKeys: String, CodingKey {
                case message
                case finishReason = "finish_reason"
            }
        }
        let choices: [Choice]
    }

    func analyze(
        prompt: String,
        allowedPieces: [StagePiece],
        knownPieces: [StagePiece]
    ) async throws -> SentenceFeedback {
        guard let key = try KeychainStore.forProvider(AIConfiguration.current().provider).read(), !key.isEmpty else { throw ClientError.missingKey }

        let configuration = AIConfiguration.current()
        let body = configuration.chatBody(
            messages: [
                ["role": "system", "content": DeepSeekConfig.sentenceSystemPrompt],
                ["role": "user", "content": prompt]
            ],
            maxTokens: 900
        )

        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 90

        var lastError: Error = ClientError.invalidResponse
        for _ in 0..<2 {
            do {
                return try await perform(request, allowedPieces: allowedPieces, knownPieces: knownPieces)
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func perform(
        _ request: URLRequest,
        allowedPieces: [StagePiece],
        knownPieces: [StagePiece]
    ) async throws -> SentenceFeedback {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ClientError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw ClientError.server("DeepSeek ha risposto \(http.statusCode). \(text.prefix(200))")
        }

        let decoded = try JSONDecoder().decode(ResponseBody.self, from: data)
        guard let choice = decoded.choices.first,
              choice.finishReason != "length",
              let content = choice.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty
        else {
            throw ClientError.invalidResponse
        }

        var json = content
        if json.hasPrefix("```") {
            json = json.replacingOccurrences(of: "```json", with: "")
            json = json.replacingOccurrences(of: "```", with: "")
            json = json.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let data = json.data(using: .utf8),
              let feedback = try? JSONDecoder().decode(SentenceFeedback.self, from: data),
              feedback.isValid
        else {
            throw ClientError.invalidResponse
        }
        return SentenceEngine.sanitize(feedback, allowedPieces: allowedPieces, knownPieces: knownPieces)
    }
}
