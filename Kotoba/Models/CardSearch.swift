import Foundation

// Ricerca e filtri della libreria: logica pura, testabile senza UI.
enum LibraryFilter: String, CaseIterable, Identifiable {
    case all
    case new
    case due
    case introduced
    case suspended
    case incomplete

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "Tutte"
        case .new: "Nuove"
        case .due: "Dovute"
        case .introduced: "Introdotte"
        case .suspended: "Sospese"
        case .incomplete: "Da completare"
        }
    }
}

enum LibrarySort: String, CaseIterable, Identifiable {
    case recent
    case oldest
    case difficulty

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recent: "Più recenti"
        case .oldest: "Più vecchie"
        case .difficulty: "Più difficili"
        }
    }
}

enum CardSearch {
    static func filter(
        _ cards: [Card],
        query: String,
        filter: LibraryFilter,
        sort: LibrarySort,
        now: Date = .now
    ) -> [Card] {
        let needle = normalize(query)
        var result = cards.filter { card in
            matches(card, filter: filter, now: now)
                && (needle.isEmpty || haystack(card).contains(needle))
        }
        switch sort {
        case .recent:
            result.sort { $0.createdAt > $1.createdAt }
        case .oldest:
            result.sort { $0.createdAt < $1.createdAt }
        case .difficulty:
            result.sort { ItemDifficulty.card($0) > ItemDifficulty.card($1) }
        }
        return result
    }

    static func needsCompletion(_ card: Card) -> Bool {
        guard card.isIntroduced else { return false }
        let meaningful = card.segments.filter { !$0.romaji.isEmpty }
        guard !meaningful.isEmpty else { return false }
        return meaningful.contains { $0.tipo == nil }
    }

    private static func matches(_ card: Card, filter: LibraryFilter, now: Date) -> Bool {
        switch filter {
        case .all: true
        case .new: !card.isIntroduced
        case .due:
            SRSEngine.isDue(card.recognitionNextReview, now: now)
                || SRSEngine.isDue(card.productionNextReview, now: now)
        case .introduced: card.isIntroduced
        case .suspended: card.isSuspended
        case .incomplete: needsCompletion(card)
        }
    }

    private static func haystack(_ card: Card) -> String {
        normalize(
            [
                card.romaji,
                card.kana,
                card.kanji,
                card.translationIT,
                card.literalTranslation,
                card.context,
                card.notes
            ].joined(separator: " ")
        )
    }

    private static func normalize(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
