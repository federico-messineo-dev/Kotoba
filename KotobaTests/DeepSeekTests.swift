import Foundation
import Testing
@testable import Kotoba

@Suite("DeepSeek")
struct DeepSeekTests {
    private var okJSON: String {
        #"""
        {
          "stato": "ok",
          "confidenza": "alta",
          "frase": {"romaji": "nani yatten no", "kana": "なにやってんの", "kanji": "何やってんの"},
          "traduzione_it": "Ma che stai facendo?",
          "traduzione_letterale": "cosa stai facendo",
          "registro": "confidenziale",
          "segmenti": [
            {"romaji": "nani", "kana": "なに", "base_kana": "なに", "base_romaji": "nani", "significato_it": "cosa"},
            {"romaji": "no", "kana": "の", "base_kana": "の", "base_romaji": "no", "significato_it": "particella"}
          ],
          "esempi": [],
          "ipotesi_alternative": [],
          "note": ""
        }
        """#
    }

    @Test("Decodifica una risposta ok")
    func decodesOK() throws {
        let analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(okJSON.utf8))
        #expect(analysis.status == "ok")
        #expect(analysis.phrase.romaji == "nani yatten no")
        #expect(analysis.segmenti.count == 2)
        #expect(analysis.segments.count == 2)
        #expect(analysis.validationError() == nil)
    }

    @Test("Ambigua senza ipotesi non è valida")
    func ambiguousWithoutAlternativesFails() throws {
        let json = okJSON
            .replacingOccurrences(of: "\"stato\": \"ok\"", with: "\"stato\": \"ambiguo\"")
        let analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(json.utf8))
        #expect(analysis.validationError() != nil)
    }

    @Test("Ambigua con ipotesi è valida")
    func ambiguousWithAlternativesIsValid() throws {
        let json = okJSON
            .replacingOccurrences(of: "\"stato\": \"ok\"", with: "\"stato\": \"ambiguo\"")
            .replacingOccurrences(
                of: "\"ipotesi_alternative\": []",
                with: "\"ipotesi_alternative\": [{\"romaji\": \"nani yatten no\", \"kana\": \"なにやってんの\", \"traduzione_it_breve\": \"che fai?\", \"confidenza\": \"media\"}]"
            )
        let analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(json.utf8))
        #expect(analysis.alternatives.count == 1)
        #expect(analysis.validationError() == nil)
    }

    @Test("Romaji vuoto non è valido")
    func emptyRomajiFails() throws {
        let json = okJSON.replacingOccurrences(
            of: "\"romaji\": \"nani yatten no\"",
            with: "\"romaji\": \"\""
        )
        let analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(json.utf8))
        #expect(analysis.validationError() != nil)
    }

    @Test("Non riconosciuto è accettabile con campi vuoti")
    func unrecognizedIsValid() throws {
        let json = #"""
        {"stato":"non_riconosciuto","confidenza":"bassa","frase":{"romaji":"","kana":"","kanji":""},
        "traduzione_it":"","traduzione_letterale":"","registro":"neutro","segmenti":[],
        "esempi":[],"ipotesi_alternative":[],"note":"Non sembra giapponese."}
        """#
        let analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(json.utf8))
        #expect(analysis.validationError() == nil)
    }

    @Test("Registro sconosciuto diventa neutro")
    func unknownRegisterBecomesNeutral() throws {
        let json = okJSON.replacingOccurrences(
            of: "\"registro\": \"confidenziale\"",
            with: "\"registro\": \"sconosciuto\""
        )
        let analysis = try JSONDecoder().decode(DeepSeekAnalysis.self, from: Data(json.utf8))
        #expect(analysis.normalizedRegister == "neutro")
    }

    @Test("Il prompt utente usa 'nessuno' per i campi vuoti")
    func userPromptUsesNone() {
        let prompt = DeepSeekConfig.userPrompt(input: "test", context: nil, confirmedChoice: nil)
        #expect(prompt.contains("Contesto: \"nessuno\""))
        #expect(prompt.contains("scelta_confermata: \"nessuno\""))
    }

    @Test("Configurazione DeepSeek stabile")
    func configuration() {
        #expect(DeepSeekConfig.model == "deepseek-flash")
        #expect(DeepSeekConfig.endpoint.absoluteString == "https://api.deepseek.com/chat/completions")
        #expect(DeepSeekConfig.maxTokens == 2000)
        #expect(DeepSeekConfig.systemPrompt.contains("json"))
    }

    @Test("Errore 401 in italiano")
    func unauthorizedMessage() {
        let error = DeepSeekError.http(401, "unauthorized")
        #expect(error.errorDescription?.contains("Chiave API rifiutata") == true)
    }
}
