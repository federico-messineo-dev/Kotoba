import Foundation
import SwiftData

// Profilo di conversazione: 13 variabili osservabili, una difficoltà per
// ogni contenuto e un livello 1–6. Non è un voto: serve a scegliere il
// prossimo passo e a rendere gli argomenti un po' più complessi alla volta.
// Persistenza in UserDefaults (JSON), nessun dato sensibile, nessuna rete.

struct AbilityEvent: Codable, Identifiable, Equatable {
    var id = UUID()
    var date: Date = .now
    var kind: String
    var difficulty: Double
    var score: Double
    var latency: Double
    var note: String
}

struct AbilityProfile: Codable, Equatable {
    // 13 variabili, 0–100.
    var recognition: Double = 15      // capisco ascoltando
    var production: Double = 10       // produco senza aiuto
    var fluency: Double = 10          // rispondo in fretta
    var listening: Double = 10        // velocità naturale
    var grammar: Double = 10          // pattern e strutture
    var vocabulary: Double = 10       // pezzi distinti
    var contexts: Double = 10         // situazioni diverse
    var register: Double = 10         // tu/lei, casuale/educato
    var repair: Double = 5            // mi faccio ripetere/capire
    var retention: Double = 10        // memoria a distanza
    var independence: Double = 15     // senza romaji/aiuti
    var conversation: Double = 5      // turni e iniziativa
    var maxDifficulty: Double = 0     // difficoltà massima superata

    // Stime di abilità per la selezione (Elo/IRT semplificato).
    var recognitionTheta: Double = 20
    var productionTheta: Double = 15
    var conversationTheta: Double = 10

    var seenSituations: [Int] = []
    var seenVocabulary: [String] = []
    var realConversations: Int = 0
    var evidence: [String: Int] = [:]
    var events: [AbilityEvent] = []
    var lastUpdated: Date = .now

    static let weights: [(String, Double)] = [
        ("Produzione", 0.20),
        ("Riconoscimento", 0.15),
        ("Conversazione", 0.12),
        ("Fluenza", 0.10),
        ("Ascolto", 0.10),
        ("Grammatica", 0.09),
        ("Vocabolario", 0.06),
        ("Contesti", 0.05),
        ("Registro", 0.04),
        ("Riparazione", 0.04),
        ("Memoria", 0.03),
        ("Autonomia", 0.02)
    ]

    var overall: Double {
        let value =
            0.20 * production +
            0.15 * recognition +
            0.12 * conversation +
            0.10 * fluency +
            0.10 * listening +
            0.09 * grammar +
            0.06 * vocabulary +
            0.05 * contexts +
            0.04 * register +
            0.04 * repair +
            0.03 * retention +
            0.02 * independence
        return Self.clamp(value)
    }

    var totalEvidence: Int { evidence.values.reduce(0, +) }

    // Il livello non scende. Per salire servono prove: senza dati non si
    // arriva a 6 guardando una sola schermata.
    var level: Int {
        let base: Int
        switch overall {
        // Dillo e Ripasso pesano sulla produzione (20% dell'overall): con la
        // soglia a 20 il solo Dillo non poteva mai arrivare al livello 2,
        // perché la produzione satura sotto il 100%. La soglia a 12 rende
        // raggiungibile il livello 2 con una sessione perfetta di Dillo;
        // dal 3 in poi servono anche le altre attività.
        case ..<12: base = 1
        case ..<35: base = 2
        case ..<50: base = 3
        case ..<65: base = 4
        case ..<80: base = 5
        default: base = 6
        }
        let cap: Int
        switch totalEvidence {
        case ..<8: cap = 2
        case ..<20: cap = 3
        case ..<40: cap = 4
        default: cap = 6
        }
        return min(base, cap)
    }

    var levelTitle: String {
        switch level {
        case 1: "Sopravvivenza"
        case 2: "Routine"
        case 3: "Small talk"
        case 4: "Amici e famiglia"
        case 5: "Strada ed estranei"
        default: "Conversazione normale"
        }
    }

    var nextLevelAt: Double? {
        switch level {
        case 1: 12
        case 2: 35
        case 3: 50
        case 4: 65
        case 5: 80
        default: nil
        }
    }

    var weakest: (name: String, value: Double)? {
        let all: [(String, Double)] = [
            ("Riconoscimento", recognition), ("Produzione", production),
            ("Fluenza", fluency), ("Ascolto", listening),
            ("Grammatica", grammar), ("Vocabolario", vocabulary),
            ("Contesti", contexts), ("Registro", register),
            ("Riparazione", repair), ("Memoria", retention),
            ("Autonomia", independence), ("Conversazione", conversation)
        ]
        return all.min { $0.1 < $1.1 }.map { ($0.0, $0.1) }
    }

    static func clamp(_ value: Double) -> Double { min(100, max(0, value)) }
}

@MainActor
final class AbilityEngine: ObservableObject {
    static let shared = AbilityEngine()

    @Published private(set) var profile: AbilityProfile
    private let key = "kotoba.ability.profile.v4"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(AbilityProfile.self, from: data) {
            profile = decoded
        } else {
            profile = AbilityProfile()
        }
    }

    // MARK: - Registrazioni

    func recordRecognition(score: Double,
                           difficulty: Double,
                           latency: Double = 0,
                           support: Bool = false,
                           situation: Int? = nil,
                           vocabulary: String? = nil) {
        let s = normalized(score)
        profile.recognition = ema(profile.recognition, s * 100, 0.18)
        profile.recognitionTheta = theta(
            profile.recognitionTheta,
            difficulty: difficulty,
            score: s,
            k: 8
        )
        profile.maxDifficulty = max(profile.maxDifficulty, s >= 0.8 ? difficulty : 0)
        profile.independence = ema(profile.independence, support ? 55 : 100, 0.10)
        if latency > 0 {
            profile.fluency = ema(profile.fluency, max(0, 100 - latency * 8), 0.08)
        }
        recordContext(situation)
        recordVocabulary(vocabulary)
        bump("recognition")
        log("riconoscimento", difficulty: difficulty, score: s, latency: latency)
        save()
    }

    func recordProduction(score: Double,
                          difficulty: Double,
                          latency: Double = 0,
                          support: Bool = false) {
        let s = normalized(score)
        profile.production = ema(profile.production, s * 100, 0.20)
        profile.productionTheta = theta(
            profile.productionTheta,
            difficulty: difficulty,
            score: s,
            k: 10
        )
        profile.maxDifficulty = max(profile.maxDifficulty, s >= 0.8 ? difficulty : 0)
        profile.independence = ema(profile.independence, support ? 50 : 100, 0.12)
        if latency > 0 {
            profile.fluency = ema(profile.fluency, max(0, 100 - latency * 8), 0.15)
        }
        bump("production")
        log("produzione", difficulty: difficulty, score: s, latency: latency)
        save()
    }

    func recordListening(score: Double, difficulty: Double, latency: Double = 0) {
        let s = normalized(score)
        profile.listening = ema(profile.listening, s * 100, 0.20)
        profile.recognition = ema(profile.recognition, s * 100, 0.10)
        profile.recognitionTheta = theta(
            profile.recognitionTheta,
            difficulty: difficulty,
            score: s,
            k: 7
        )
        if latency > 0 {
            profile.fluency = ema(profile.fluency, max(0, 100 - latency * 6), 0.10)
        }
        bump("listening")
        log("ascolto", difficulty: difficulty, score: s, latency: latency)
        save()
    }

    func recordConversation(understood: Double,
                            difficulty: Double,
                            turns: Int,
                            latency: Double = 0,
                            usedRepair: Bool = false,
                            isCheck: Bool = false) {
        let s = normalized(understood)
        profile.conversation = ema(profile.conversation, s * 100, isCheck ? 0.10 : 0.22)
        profile.conversationTheta = theta(
            profile.conversationTheta,
            difficulty: difficulty,
            score: s,
            k: isCheck ? 6 : 12
        )
        if turns >= 4 {
            profile.conversation = ema(profile.conversation, 80, 0.10)
        }
        if usedRepair {
            profile.repair = ema(profile.repair, 90, 0.20)
        }
        if latency > 0 {
            profile.fluency = ema(profile.fluency, max(0, 100 - latency * 6), 0.10)
        }
        profile.maxDifficulty = max(profile.maxDifficulty, s >= 0.8 ? difficulty : 0)
        if !isCheck {
            bump("conversation")
            log("conversazione", difficulty: difficulty, score: s, latency: latency)
        } else {
            bump("check")
            log("prova", difficulty: difficulty, score: s, latency: latency)
        }
        save()
    }

    func recordGrammar(stage: Int, score: Double) {
        let s = normalized(score)
        profile.grammar = ema(profile.grammar, s * 100, 0.20)
        profile.production = ema(profile.production, s * 100, 0.08)
        profile.maxDifficulty = max(profile.maxDifficulty, s >= 0.8 ? ItemDifficulty.stage(stage) : 0)
        bump("grammar")
        log("pattern", difficulty: ItemDifficulty.stage(stage), score: s, latency: 0)
        save()
    }

    func recordRetention(box: Int) {
        profile.retention = ema(profile.retention, min(100, max(0, Double(box) / 5 * 100)), 0.18)
        bump("retention")
        save()
    }

    func recordRealConversation(minutes: Int) {
        profile.realConversations += 1
        profile.conversation = ema(profile.conversation, 75, 0.15)
        profile.contexts = AbilityProfile.clamp(profile.contexts + 3)
        bump("real")
        log("conversazione reale", difficulty: 50, score: 0.75, latency: Double(minutes))
        save()
    }

    func recordRegister(score: Double) {
        profile.register = ema(profile.register, normalized(score) * 100, 0.15)
        bump("register")
        save()
    }

    func reset() {
        profile = AbilityProfile()
        defaults.removeObject(forKey: key)
    }

    // MARK: - Scelta del prossimo contenuto

    var targetDifficulty: Double {
        let thetaAverage = (profile.recognitionTheta + profile.productionTheta + profile.conversationTheta) / 3
        return AbilityProfile.clamp(thetaAverage + 8)
    }

    var recommendedScenarioLevel: Int {
        min(6, max(1, profile.level))
    }

    var isReadyForChallenge: Bool {
        guard let next = profile.nextLevelAt else { return false }
        return profile.overall >= next - 4 && profile.totalEvidence >= 8
    }

    // MARK: - Helpers

    private func recordContext(_ situation: Int?) {
        guard let situation, !profile.seenSituations.contains(situation) else { return }
        profile.seenSituations.append(situation)
        profile.contexts = AbilityProfile.clamp(Double(profile.seenSituations.count) * 12.5)
    }

    private func recordVocabulary(_ vocabulary: String?) {
        guard let vocabulary, !vocabulary.isEmpty,
              !profile.seenVocabulary.contains(vocabulary) else { return }
        profile.seenVocabulary.append(vocabulary)
        profile.vocabulary = AbilityProfile.clamp(Double(profile.seenVocabulary.count) * 3)
    }

    private func bump(_ key: String) {
        profile.evidence[key, default: 0] += 1
    }

    private func log(_ kind: String, difficulty: Double, score: Double, latency: Double) {
        profile.lastUpdated = .now
        profile.events.append(
            AbilityEvent(
                kind: kind,
                difficulty: difficulty,
                score: score,
                latency: latency,
                note: ""
            )
        )
        if profile.events.count > 80 {
            profile.events.removeFirst(profile.events.count - 80)
        }
    }

    private func ema(_ value: Double, _ target: Double, _ weight: Double) -> Double {
        AbilityProfile.clamp(value * (1 - weight) + target * weight)
    }

    private func theta(_ value: Double, difficulty: Double, score: Double, k: Double) -> Double {
        let expected = 1 / (1 + pow(10, (difficulty - value) / 35))
        return AbilityProfile.clamp(value + k * (score - expected))
    }

    private func normalized(_ score: Double) -> Double {
        AbilityProfile.clamp(score * 100) / 100
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        defaults.set(data, forKey: key)
    }
}

// MARK: - Difficoltà dei contenuti

enum ItemDifficulty {
    static func clamp(_ value: Double) -> Double { min(100, max(0, value)) }

    static func card(_ card: Card) -> Double {
        let tokens = card.romaji.split(separator: " ").count
        let segments = max(1, card.segments.count)
        let register: Double
        switch card.register.lowercased() {
        case "confidenziale": register = 4
        case "educato": register = 6
        case "formale": register = 9
        case "volgare": register = 5
        default: register = 2
        }
        let situationScore: Double = card.situazione == nil ? 0 : 2
        let segmentScore = 6 * Double(segments)
        let tokenScore = 2.5 * Double(min(tokens, 14))
        return clamp(8 + segmentScore + tokenScore + register + situationScore)
    }

    static func banco(_ item: BancoExpression) -> Double {
        let base = 8 + 16 * Double(max(0, item.livello - 1))
        let context: Double = item.situazione == nil ? 0 : 3
        return clamp(base + context)
    }

    static func stage(_ stage: Int) -> Double {
        clamp(8 + 14 * Double(max(1, min(6, stage))))
    }

    static func scenario(_ scenario: ConversationScenario) -> Double {
        clamp(8 + 15 * Double(scenario.level))
    }
}
