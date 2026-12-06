import Foundation

// Provider AI selezionabile: DeepSeek diretto oppure un endpoint OpenAI-compatible
// come FreeLLMAPI. La chiave resta nel Keychain e non viene mai loggata.
enum AIProvider: String, CaseIterable, Identifiable {
    case deepSeek = "deepseek"
    case freeLLMAPI = "freellmapi"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deepSeek:
            return "DeepSeek"
        case .freeLLMAPI:
            return "FreeLLMAPI"
        }
    }

    var defaultEndpoint: String {
        switch self {
        case .deepSeek:
            return DeepSeekConfig.endpoint.absoluteString
        case .freeLLMAPI:
            // Segnaposto: sul telefono va sostituito con l'indirizzo del Mac
            // (es. http://nome-mac.local:3001/v1/chat/completions).
            return "http://127.0.0.1:3001/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .deepSeek:
            return DeepSeekConfig.model
        case .freeLLMAPI:
            return "auto"
        }
    }

    /// Solo DeepSeek accetta il parametro `thinking`; gli altri provider
    /// OpenAI-compatible lo rifiutano o lo ignorano.
    var sendsThinking: Bool {
        self == .deepSeek
    }

    var hint: String {
        switch self {
        case .deepSeek:
            return "Endpoint DeepSeek ufficiale. La chiave è la stessa di sempre."
        case .freeLLMAPI:
            return "Avvia FreeLLMAPI sul Mac e usa http://nome-mac.local:3001/v1/chat/completions, modello auto. La chiave è quella unificata freellmapi-…"
        }
    }

    var keyLabel: String {
        switch self {
        case .deepSeek:
            return "Chiave API DeepSeek"
        case .freeLLMAPI:
            return "Chiave unificata FreeLLMAPI"
        }
    }

    var keychainAccount: String {
        switch self {
        case .deepSeek:
            return "deepseek-api-key"
        case .freeLLMAPI:
            return "freellmapi-api-key"
        }
    }
}

struct AIConfiguration: Equatable {
    let provider: AIProvider
    let endpoint: URL
    let model: String

    var sendsThinking: Bool { provider.sendsThinking }

    static func current(defaults: UserDefaults = .standard) -> AIConfiguration {
        let rawProvider = defaults.string(forKey: "aiProvider") ?? AIProvider.deepSeek.rawValue
        let provider = AIProvider(rawValue: rawProvider) ?? .deepSeek

        let endpointText = defaults.string(forKey: "deepSeekEndpoint")?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let endpoint = URL(string: endpointText)
            ?? URL(string: provider.defaultEndpoint)!

        let modelText = defaults.string(forKey: "deepSeekModel")?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let model = modelText.isEmpty ? provider.defaultModel : modelText

        return AIConfiguration(provider: provider, endpoint: endpoint, model: model)
    }

    /// Corpo OpenAI-compatible comune a tutti i client: JSON mode, max_tokens
    /// e, solo per DeepSeek, il parametro `thinking`.
    func chatBody(messages: [[String: String]], maxTokens: Int) -> [String: Any] {
        var body: [String: Any] = [
            "model": model,
            "messages": messages,
            "response_format": ["type": "json_object"],
            "max_tokens": maxTokens
        ]
        if sendsThinking {
            body["thinking"] = ["type": "disabled"]
        }
        return body
    }
}
