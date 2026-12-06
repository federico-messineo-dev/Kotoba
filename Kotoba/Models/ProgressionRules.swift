import Foundation

// Un solo percorso per tutta l'app: il livello 1–6 già calcolato da
// AbilityEngine, reso stabile (non scende) e tradotto in piani di sessione.
// Nessun XP, nessun secondo profilo, nessun nuovo @Model.

enum KotobaActivity: String, CaseIterable, Identifiable, Sendable {
    case dillo
    case review
    case quiz
    case composition
    case sentence
    case order
    case rebuild
    case shadowing
    case conversation
    case placement
    case chat
    case story
    case diary
    case radio

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dillo: "Dillo"
        case .review: "Ripasso"
        case .quiz: "Quiz lampo"
        case .composition: "Componi"
        case .sentence: "Costruisci una frase"
        case .order: "L'ultimo vagone"
        case .rebuild: "Frasi da ricomporre"
        case .shadowing: "Ombreggiare"
        case .conversation: "Conversazione guidata"
        case .placement: "Prova iniziale"
        case .chat: "Chat con Momo"
        case .story: "Storie"
        case .diary: "Diario"
        case .radio: "Radio"
        }
    }
}

struct TrainingPlan: Equatable, Sendable {
    let activity: KotobaActivity
    let level: Int
    let contentLevel: Int
    let itemLimit: Int

    var title: String { activity.title }

    var caption: String {
        switch activity {
        case .dillo: "\(itemLimit) frasi, una alla volta"
        case .review: "\(itemLimit) carte, due assi"
        case .quiz: "\(itemLimit) domande"
        case .composition: "\(itemLimit) frasi da comporre"
        case .sentence: "Una frase, un pezzo nuovo"
        case .order, .rebuild: "\(itemLimit) esercizi"
        case .shadowing: "\(itemLimit) frasi da ripetere"
        case .conversation: "\(itemLimit) turni in una scena"
        case .placement: "40 espressioni, una volta"
        case .chat: "\(itemLimit) turni con Momo"
        case .story: "Una storia da leggere"
        case .diary: "Una pagina da scrivere"
        case .radio: "Un ascolto"
        }
    }
}

struct SessionStat: Identifiable, Equatable, Sendable {
    let id: String
    let label: String
    let value: String
}

enum SessionOutcome: String, Sendable {
    case levelUp
    case ready
    case steady
    case maxLevel
}

struct SessionSummary: Identifiable, Equatable, Sendable {
    let id = UUID()
    let activity: KotobaActivity
    let title: String
    let headline: String
    let detail: String
    let stats: [SessionStat]
    let levelBefore: Int
    let levelAfter: Int
    let nextLevel: Int?
    let canLevelUp: Bool
    let isMaxLevel: Bool
    let outcome: SessionOutcome
    let weakest: String?
}

enum ProgressionRules {
    static let maxLevel = 6

    static func clamp(_ level: Int) -> Int {
        min(maxLevel, max(1, level))
    }

    /// Il livello mostrato non scende: se il calcolo scende, resta il massimo
    /// raggiunto. È il patto con l'utente: si sale, non si torna indietro.
    static func visibleLevel(profileLevel: Int, highest: Int) -> Int {
        clamp(max(profileLevel, highest))
    }

    static func challengeLevel(level: Int) -> Int? {
        let visible = clamp(level)
        return visible >= maxLevel ? nil : visible + 1
    }

    static func plan(
        for activity: KotobaActivity,
        level: Int,
        cardCount: Int = 0,
        savedStage: Int = 1
    ) -> TrainingPlan {
        let l = clamp(level)
        let content: Int
        let limit: Int

        switch activity {
        case .dillo:
            content = l
            limit = min(14, 4 + 2 * l)
        case .review:
            content = l
            limit = min(15, 5 + 2 * l)
        case .quiz:
            content = min(5, l)
            limit = 3
        case .composition:
            content = l
            limit = 3
        case .sentence:
            content = min(6, max(l, savedStage))
            limit = 1
        case .order, .rebuild:
            content = min(5, l)
            limit = 4
        case .shadowing:
            content = l
            limit = cardCount > 0 ? min(cardCount, 3 + l) : 3 + l
        case .conversation:
            content = l
            limit = 5
        case .placement:
            content = 1
            limit = 40
        case .chat:
            content = l
            limit = 3 + l
        case .story, .diary, .radio:
            content = l
            limit = 1
        }

        return TrainingPlan(
            activity: activity,
            level: l,
            contentLevel: min(maxLevel, max(1, content)),
            itemLimit: max(1, limit)
        )
    }

    @MainActor
    static func makeSummary(
        activity: KotobaActivity,
        levelBefore: Int,
        correct: Int,
        total: Int,
        newItems: Int = 0,
        duration: TimeInterval = 0
    ) -> SessionSummary {
        let profile = AbilityEngine.shared.profile
        let after = visibleLevel(profileLevel: profile.level, highest: ProgressionStore.highestLevel())
        ProgressionStore.record(after)
        return summary(
            activity: activity,
            levelBefore: levelBefore,
            levelAfter: after,
            correct: correct,
            total: total,
            newItems: newItems,
            duration: duration,
            canLevelUp: AbilityEngine.shared.isReadyForChallenge,
            weakest: profile.weakest?.name
        )
    }

    static func summary(
        activity: KotobaActivity,
        levelBefore: Int,
        levelAfter: Int,
        correct: Int,
        total: Int,
        newItems: Int = 0,
        duration: TimeInterval = 0,
        canLevelUp: Bool = false,
        weakest: String? = nil
    ) -> SessionSummary {
        let before = clamp(levelBefore)
        let after = clamp(levelAfter)
        let isMax = after >= maxLevel

        let outcome: SessionOutcome
        if after > before {
            outcome = .levelUp
        } else if canLevelUp && !isMax {
            outcome = .ready
        } else if isMax {
            outcome = .maxLevel
        } else {
            outcome = .steady
        }

        let title: String
        let headline: String
        switch outcome {
        case .levelUp:
            title = "Livello \(after)"
            headline = "Sei salito al livello \(after)."
        case .ready:
            title = "Sessione completata"
            headline = "Sei pronto per il livello \(after + 1)."
        case .steady:
            title = "Sessione completata"
            headline = "Un passo in più."
        case .maxLevel:
            title = "Livello \(after)"
            headline = "Sei al livello massimo."
        }

        var stats: [SessionStat] = []
        if total > 0 {
            stats.append(SessionStat(id: "correct", label: "Risposte", value: "\(correct)/\(total)"))
        }
        if newItems > 0 {
            stats.append(SessionStat(id: "new", label: "Pezzi nuovi", value: "\(newItems)"))
        }
        if duration > 0 {
            stats.append(SessionStat(id: "duration", label: "Tempo", value: formattedDuration(duration)))
        }

        let next = isMax ? nil : min(maxLevel, after + 1)
        let detail: String
        if isMax {
            detail = "Il percorso arriva fin qui. Puoi sempre ripetere o provare una sfida più difficile dentro le attività."
        } else if outcome == .levelUp {
            detail = "Hai dimostrato abbastanza per salire. Il livello successivo è più difficile, ma resta alla tua portata."
        } else if outcome == .ready {
            detail = "Sei vicino al livello \(after + 1). Una sessione di sfida può farti vedere se è il momento."
        } else {
            detail = "Il livello sale con le prove, non con la fretta. Ripeti quello che hai fatto o prova una sfida quando vuoi."
        }

        return SessionSummary(
            activity: activity,
            title: title,
            headline: headline,
            detail: detail,
            stats: stats,
            levelBefore: before,
            levelAfter: after,
            nextLevel: next,
            canLevelUp: canLevelUp,
            isMaxLevel: isMax,
            outcome: outcome,
            weakest: weakest
        )
    }

    private static func formattedDuration(_ duration: TimeInterval) -> String {
        let seconds = max(0, Int(duration.rounded()))
        if seconds < 60 { return "\(seconds) s" }
        return "\(seconds / 60) min"
    }
}

enum ProgressionStore {
    static let key = "progression.highestLevel.v1"

    static func highestLevel(defaults: UserDefaults = .standard) -> Int {
        let stored = defaults.integer(forKey: key)
        return min(ProgressionRules.maxLevel, max(1, stored == 0 ? 1 : stored))
    }

    static func record(_ level: Int, defaults: UserDefaults = .standard) {
        let value = ProgressionRules.clamp(level)
        let current = highestLevel(defaults: defaults)
        guard value > current else { return }
        defaults.set(value, forKey: key)
    }
}
