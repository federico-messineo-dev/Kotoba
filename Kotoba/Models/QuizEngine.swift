import Foundation
import SwiftData

// Livello del quiz: 1–5. Sale con le ultime 12 risposte ≥80% e almeno 8
// espressioni diverse; non scende mai. Il calcolo è locale e testabile.
enum QuizLevel {
    private static let key = "quizLevel"

    static var current: Int {
        get {
            let value = UserDefaults.standard.integer(forKey: key)
            return value == 0 ? 1 : min(5, max(1, value))
        }
        set {
            UserDefaults.standard.set(min(5, max(1, newValue)), forKey: key)
        }
    }

    /// Ricalcola il livello dalle risposte del quiz. Non scende mai: se la
    /// finestra non è ancora piena o l'accuratezza è bassa, resta com'è.
    @discardableResult
    static func recompute(from answers: [QuizAnswer]) -> Int {
        let currentLevel = current
        let recent = answers
            .sorted { $0.data > $1.data }
            .prefix(12)
        guard recent.count >= 12 else { return currentLevel }

        let correct = recent.filter(\.corretta).count
        let distinct = Set(recent.map(\.chiave)).count
        guard Double(correct) / Double(recent.count) >= 0.8, distinct >= 8 else {
            return currentLevel
        }

        let next = min(5, currentLevel + 1)
        if next != currentLevel { current = next }
        return next
    }
}

struct QuizOption: Identifiable, Hashable, Sendable {
    let id = UUID()
    let text: String
    let isCorrect: Bool
}

struct QuizQuestion: Identifiable, Sendable {
    let id = UUID()
    let chiave: String
    let romaji: String
    let kana: String
    let prompt: String
    let subtitle: String?
    let formato: QuizFormat
    let level: Int
    let options: [QuizOption]
    let correctText: String
    let situation: Int?
    let meaning: String
}

@MainActor
enum QuizEngine {
    static func make(
        banco: [BancoExpression],
        count: Int = 3,
        level: Int = QuizLevel.current
    ) -> [QuizQuestion] {
        make(banco: banco, count: count, level: level, scheduler: .shared)
    }

    static func make(
        banco: [BancoExpression],
        count: Int,
        level: Int,
        scheduler: ContentScheduler
    ) -> [QuizQuestion] {
        let pool = banco.filter { $0.livello <= level && !$0.isSoundEffect }
        guard pool.count >= 4 else { return [] }

        var used = Set<String>()
        var questions: [QuizQuestion] = []
        for expression in scheduler.prioritized(pool, count: pool.count, level: level) {
            guard questions.count < count else { break }
            guard used.insert(expression.romaji).inserted else { continue }

            let formato: QuizFormat = Bool.random() ? .meaning : .situation
            let correct: String
            if formato == .situation {
                correct = BancoStore.situations[expression.situazione ?? 1] ?? "Uso quotidiano"
            } else {
                correct = expression.significato
            }
            var options = Set<String>([correct])
            for other in pool {
                guard options.count < 4 else { break }
                let candidate = formato == .situation
                    ? (BancoStore.situations[other.situazione ?? 1] ?? "Uso quotidiano")
                    : other.significato
                if candidate != correct { options.insert(candidate) }
            }
            guard options.count >= 2 else { continue }

            questions.append(
                QuizQuestion(
                    chiave: expression.romaji,
                    romaji: expression.romaji,
                    kana: expression.kana,
                    prompt: formato == .situation
                        ? "In quale situazione diresti «\(expression.romaji)»?"
                        : "Che cosa significa «\(expression.romaji)»?",
                    subtitle: formato == .situation ? expression.significato : BancoStore.situations[expression.situazione ?? 1],
                    formato: formato,
                    level: expression.livello,
                    options: options.shuffled().map {
                        QuizOption(text: $0, isCorrect: $0 == correct)
                    },
                    correctText: correct,
                    situation: expression.situazione,
                    meaning: expression.significato
                )
            )
        }
        scheduler.markServed(questions.map(\.chiave))
        return questions
    }

    static func record(
        question: QuizQuestion,
        option: QuizOption,
        context: ModelContext
    ) {
        let correct = option.isCorrect
        let key = question.chiave
        let progress = (try? context.fetch(
            FetchDescriptor<BancoProgress>(
                predicate: #Predicate { $0.chiave == key }
            )
        ))?.first
        let progressRow: BancoProgress
        if let progress {
            progressRow = progress
        } else {
            progressRow = BancoProgress(chiave: question.chiave)
            context.insert(progressRow)
        }
        progressRow.ultimaVolta = .now

        if let card = findCard(for: question.chiave, context: context) {
            progressRow.cardID = card.id
            if correct, card.isIntroduced, !card.isSuspended {
                card.recognitionBox = min(5, max(1, card.recognitionBox + 1))
                card.recognitionLastReview = .now
                card.recognitionNextReview = SRSEngine.nextReview(
                    correct: true,
                    currentBox: card.recognitionBox,
                    from: .now
                ).date
            }
            progressRow.stato = correct ? BancoItemState.known.rawValue : BancoItemState.toLearn.rawValue
        } else {
            let card = Card(
                originalInput: question.romaji,
                context: "Quiz lampo",
                romaji: question.romaji,
                kana: question.kana,
                translationIT: question.meaning,
                origine: CardOrigin.banco.rawValue,
                situazione: question.situation
            )
            card.isIntroduced = correct
            card.introducedAt = correct ? Date.now : nil
            if correct {
                let due = SRSEngine.nextReview(correct: true, currentBox: 1, from: Date.now)
                card.recognitionBox = due.box
                card.productionBox = 1
                card.recognitionNextReview = due.date
                card.productionNextReview = due.date
            }
            context.insert(card)
            progressRow.cardID = card.id
            progressRow.stato = correct ? BancoItemState.known.rawValue : BancoItemState.toLearn.rawValue
        }

        context.insert(
            QuizAnswer(
                chiave: question.chiave,
                formato: question.formato,
                livello: QuizLevel.current,
                corretta: correct,
                orecchioPuro: true
            )
        )
        try? context.save()
    }

    static func markKnown(chiave: String, context: ModelContext) {
        let progress = (try? context.fetch(
            FetchDescriptor<BancoProgress>(predicate: #Predicate { $0.chiave == chiave })
        ))?.first
        let row = progress ?? BancoProgress(chiave: chiave)
        if progress == nil { context.insert(row) }
        row.stato = BancoItemState.known.rawValue
        row.ultimaVolta = .now
        try? context.save()
    }

    private static func findCard(for chiave: String, context: ModelContext) -> Card? {
        let descriptor = FetchDescriptor<Card>(
            predicate: #Predicate { $0.originalInput == chiave }
        )
        return (try? context.fetch(descriptor))?.first
    }
}
