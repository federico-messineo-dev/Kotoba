import Foundation

// Chiamato da TodayView (tile "Cosa faccio ora") e da KotobaTests/NextActionTests.swift.
// Nessun file esistente fa questo calcolo. Legge Card (sola lettura), non scrive dati.
// Istruzione utente: "vai fai tutto anche le modifiche finisci tutto quello che puoi" + piano UX approvato.
enum NextAction: String, CaseIterable, Equatable, Sendable {
    case capture
    case introduce
    case review
    case quiz
    case sentence
    case order
    case rest

    var title: String {
        switch self {
        case .capture: return "Cattura la prima frase"
        case .introduce: return "Introduci una carta nuova"
        case .review: return "Ripassa le carte di oggi"
        case .quiz: return "Fai il quiz lampo"
        case .sentence: return "Costruisci una frase"
        case .order: return "Rimonta l'ultimo vagone"
        case .rest: return "Va bene anche fermarsi qui"
        }
    }

    var why: String {
        switch self {
        case .capture: return "Kotoba parte da una frase sentita da te."
        case .introduce: return "Una frase aspetta di essere ascoltata e salvata in testa."
        case .review: return "Ci sono carte che oggi tornano."
        case .quiz: return "Tre domande veloci per non perdere il ritmo."
        case .sentence: return "Le tue frasi sono abbastanza per provare a comporne una."
        case .order: return "Metti il verbo in fondo, un pezzo alla volta."
        case .rest: return "Hai fatto il necessario. Torna quando vuoi."
        }
    }

    var systemImage: String {
        switch self {
        case .capture: return "mic"
        case .introduce: return "sparkles"
        case .review: return "arrow.triangle.2.circlepath"
        case .quiz: return "questionmark.bubble"
        case .sentence: return "square.and.pencil"
        case .order: return "train.side.front.car"
        case .rest: return "leaf"
        }
    }
}

struct NextActionPlanner {
    static func choose(cards: [Card], hasQuizToday: Bool = false) -> NextAction {
        let active = cards.filter { !$0.isSuspended }
        guard !active.isEmpty else { return .capture }
        if active.contains(where: \.isDueToday) { return .review }
        if active.contains(where: { !$0.isIntroduced }) { return .introduce }
        if active.count >= 6 && !hasQuizToday { return .quiz }
        if active.filter({ $0.recognitionBox >= 2 }).count >= 2 { return .sentence }
        if active.count >= 4 { return .order }
        return .rest
    }
}
