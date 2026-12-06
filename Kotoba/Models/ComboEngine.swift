import Foundation

/// Una coppia di carte che condivide un pezzo (una parola o una struttura) e
/// può essere usata insieme in una frase.
struct ComboOpportunity: Identifiable {
    let id: String
    let cards: [Card]
    let sharedPiece: String
    let explanation: String
}

/// Trova combinazioni possibili tra carte già introdotte. Non inventa
/// giapponese: propone solo coppie con un pezzo in comune e lascia la frase
/// all'esercizio "Costruisci una frase".
@MainActor
enum ComboEngine {
    private static let simpleParticles: Set<String> = ["は", "が", "を", "に", "へ", "の", "で", "と", "も", "か"]

    static func opportunities(
        cards: [Card],
        sentenceTries: [SentenceTry],
        now: Date = .now,
        limit: Int = 3
    ) -> [ComboOpportunity] {
        let known = cards.filter { $0.isIntroduced && !$0.isSuspended }
        guard known.count >= 2 else { return [] }

        let cutoff = now.addingTimeInterval(-14 * 86_400)
        let tried = triedPairs(cards: known, sentenceTries: sentenceTries, since: cutoff)

        var candidates: [(score: Int, opportunity: ComboOpportunity)] = []
        var seen = Set<String>()

        for index in 0..<known.count {
            for otherIndex in (index + 1)..<known.count {
                let left = known[index]
                let right = known[otherIndex]
                let key = pairKey(left, right)
                guard !tried.contains(key), seen.insert(key).inserted else { continue }

                let shared = pieces(of: left)
                    .intersection(pieces(of: right))
                    .subtracting(simpleParticles)
                guard let piece = shared.sorted().first else { continue }

                let explanation = "«\(left.romaji)» e «\(right.romaji)» hanno in comune «\(piece)». Prova a metterle in una frase."
                let opportunity = ComboOpportunity(
                    id: key,
                    cards: [left, right],
                    sharedPiece: piece,
                    explanation: explanation
                )
                candidates.append((shared.count, opportunity))
            }
        }

        return candidates
            .sorted {
                if $0.score != $1.score { return $0.score > $1.score }
                return $0.opportunity.id < $1.opportunity.id
            }
            .prefix(limit)
            .map(\.opportunity)
    }

    private static func pieces(of card: Card) -> Set<String> {
        Set(card.segments.map(\.baseKana).filter { !$0.isEmpty })
    }

    private static func triedPairs(
        cards: [Card],
        sentenceTries: [SentenceTry],
        since cutoff: Date
    ) -> Set<String> {
        var result = Set<String>()
        for attempt in sentenceTries where attempt.data >= cutoff {
            let ingredients = Set(
                (attempt.ingredientiRaw ?? "")
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            )
            guard ingredients.count >= 2 else { continue }
            let matched = cards.filter { ingredients.contains($0.romaji) }
            guard matched.count >= 2 else { continue }
            for index in 0..<matched.count {
                for otherIndex in (index + 1)..<matched.count {
                    result.insert(pairKey(matched[index], matched[otherIndex]))
                }
            }
        }
        return result
    }

    private static func pairKey(_ first: Card, _ second: Card) -> String {
        [first.id.uuidString, second.id.uuidString].sorted().joined(separator: "|")
    }
}
