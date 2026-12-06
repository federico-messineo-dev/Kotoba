import Foundation

struct PatternOccurrence: Identifiable {
    let id: String
    let romaji: String
    let cards: [Card]

    var cardCount: Int { cards.count }
}

enum PatternEngine {
    static let simpleParticles: Set<String> = ["は", "が", "を", "に", "へ", "の", "で", "と", "も", "か"]

    static func patterns(from cards: [Card], minimumCards: Int = 2) -> [PatternOccurrence] {
        var buckets: [String: (romaji: String, cards: [UUID: Card])] = [:]

        for card in cards {
            let content = card.segments.filter { segment in
                !simpleParticles.contains(segment.baseKana) && !simpleParticles.contains(segment.kana)
            }
            guard content.count >= 2 else { continue }

            for length in 2...3 where content.count >= length {
                for start in 0...(content.count - length) {
                    let slice = Array(content[start..<(start + length)])
                    let key = slice.map(\.baseKana).joined(separator: "|")
                    let romaji = slice.map(\.baseRomaji).joined(separator: " ")
                    var bucket = buckets[key] ?? (romaji: romaji, cards: [:])
                    bucket.cards[card.id] = card
                    buckets[key] = bucket
                }
            }
        }

        return buckets.compactMap { key, bucket in
            guard bucket.cards.count >= minimumCards else { return nil }
            return PatternOccurrence(id: key, romaji: bucket.romaji, cards: Array(bucket.cards.values))
        }
        .sorted {
            if $0.cardCount != $1.cardCount { return $0.cardCount > $1.cardCount }
            return $0.romaji < $1.romaji
        }
    }
}
