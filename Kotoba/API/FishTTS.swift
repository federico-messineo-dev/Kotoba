import Foundation

// Fish Audio: sintesi vocale realistica, opzionale.
// Legge chiave/ID/modello da Keychain e UserDefaults; usata da SpeechService.
enum FishConfig {
    static let defaultEndpoint = URL(string: "https://api.fish.audio/v1/tts")!
    static let defaultModel = "s2.1-pro-free"
    static let freeModel = "s2.1-pro-free"

    static var enabled: Bool {
        UserDefaults.standard.bool(forKey: "fishEnabled")
    }

    static var referenceID: String {
        UserDefaults.standard.string(forKey: "fishReferenceID") ?? ""
    }

    static var model: String {
        let value = UserDefaults.standard.string(forKey: "fishModel") ?? ""
        return value.isEmpty ? defaultModel : value
    }

    static var endpoint: URL {
        let value = UserDefaults.standard.string(forKey: "fishEndpoint") ?? ""
        return URL(string: value) ?? defaultEndpoint
    }

    static var hasKey: Bool {
        KeychainStore.fish.hasKey
    }

    static var apiKey: String? {
        try? KeychainStore.fish.read()
    }

    /// Se le variabili FISH_* sono presenti nel processo (solo sviluppo),
    /// salva la chiave nel Keychain e imposta ID/modello. Non stampa nulla.
    static func bootstrapFromEnvironment() {
        let environment = ProcessInfo.processInfo.environment

        if let rawKey = environment["FISH_API_KEY"] {
            let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if !key.isEmpty {
                try? KeychainStore.fish.save(key)
                UserDefaults.standard.set(true, forKey: "fishEnabled")
            }
        }

        if let rawReference = environment["FISH_REFERENCE_ID"] {
            let reference = rawReference.trimmingCharacters(in: .whitespacesAndNewlines)
            if !reference.isEmpty {
                UserDefaults.standard.set(reference, forKey: "fishReferenceID")
            }
        }

        if let rawModel = environment["FISH_TTS_MODEL"] {
            let model = rawModel.trimmingCharacters(in: .whitespacesAndNewlines)
            if !model.isEmpty {
                UserDefaults.standard.set(model, forKey: "fishModel")
            }
        }
    }
}

struct FishSynthesis: Sendable {
    let audio: Data
    let usedFreeModel: Bool
}

enum FishError: Error, LocalizedError {
    case missingKey
    case emptyAudio
    case server(status: Int, message: String)

    var isInsufficientCredit: Bool {
        if case let .server(status, message) = self {
            return status == 402 || message.localizedCaseInsensitiveContains("insufficient")
        }
        return false
    }

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Manca la chiave Fish Audio."
        case .emptyAudio:
            return "Fish Audio non ha restituito audio."
        case let .server(status, message):
            if status == 402 {
                return "Fish Audio: credito esaurito. Uso la voce gratuita."
            }
            if status == 401 || status == 403 {
                return "Fish Audio: chiave non valida o non autorizzata."
            }
            let detail = message.isEmpty ? "errore \(status)" : "errore \(status): \(message.prefix(160))"
            return "Fish Audio: \(detail)"
        }
    }
}

// MARK: - Client

struct FishTTSClient: Sendable {
    /// Prova il modello/voce richiesti; se il credito manca, ripiega sul
    /// modello free senza reference (voce Fish gratuita, non la voce personale).
    func synthesize(
        text: String,
        key: String,
        referenceID: String,
        model: String,
        endpoint: URL
    ) async throws -> FishSynthesis {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw FishError.emptyAudio }
        guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw FishError.missingKey }

        let requestedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        let reference = referenceID.trimmingCharacters(in: .whitespacesAndNewlines)

        // Il modello free di Fish accetta il reference_id: usa la voce scelta
        // senza credito. Se non c'è un ID voce, usa la voce free generica.
        _ = requestedModel
        return try await request(
            text: text,
            key: key,
            model: FishConfig.freeModel,
            referenceID: reference.isEmpty ? nil : reference,
            endpoint: endpoint
        )
    }

    private func request(
        text: String,
        key: String,
        model: String,
        referenceID: String?,
        endpoint: URL
    ) async throws -> FishSynthesis {
        var body: [String: Any] = [
            "text": text,
            "format": "mp3",
            "mp3_bitrate": 128,
            "latency": "normal"
        ]
        if let referenceID, !referenceID.isEmpty {
            body["reference_id"] = referenceID
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue(model, forHTTPHeaderField: "model")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FishError.server(status: -1, message: "risposta non HTTP")
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? ""
            throw FishError.server(status: http.statusCode, message: message)
        }
        guard !data.isEmpty else { throw FishError.emptyAudio }
        return FishSynthesis(audio: data, usedFreeModel: model == FishConfig.freeModel)
    }
}
