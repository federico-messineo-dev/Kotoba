import Foundation

// Sceglie cosa fare per il «Un minuto»: prima ciò che serve davvero,
// poi il quiz, poi una carta nuova, poi una frase da costruire.
enum MinuteActivity {
    case review
    case quiz
    case introduce(Card)
    case sentence
    case order
    case capture
}

enum MinutePlanner {
    static func choose(cards: [Card], now: Date = .now) -> MinuteActivity {
        let due = cards.contains { card in
            card.isIntroduced &&
            (SRSEngine.isDue(card.recognitionNextReview, now: now) ||
             SRSEngine.isDue(card.productionNextReview, now: now))
        }
        if due { return .review }

        // Il quiz ha senso con almeno 6 carte o con il Banco disponibile.
        if cards.count >= 6 || BancoStore.all.count >= 6 {
            return .quiz
        }

        if let next = cards
            .filter({ !$0.isIntroduced })
            .sorted(by: { $0.createdAt < $1.createdAt })
            .first {
            return .introduce(next)
        }

        let readyForSentence = cards.filter { $0.isIntroduced && $0.recognitionBox >= 2 }.count
        if readyForSentence >= 2 {
            return .sentence
        }

        if cards.contains(where: { $0.segments.count >= 2 }) {
            return .order
        }

        return .capture
    }

    static func hint(for activity: MinuteActivity) -> String {
        switch activity {
        case .review: "Prima le carte che stanno per scadere."
        case .quiz: "Un quiz breve su espressioni e carte."
        case .introduce: "Una carta nuova, con l'audio."
        case .sentence: "Mettiamo insieme qualcosa che già conosci."
        case .order: "Rimettiamo in fila i pezzi di una frase che conosci."
        case .capture: "Catturiamo una frase e poi la spieghiamo."
        }
    }
}
