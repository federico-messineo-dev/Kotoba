import Foundation

// Il momento «ah!»: un pezzo che l'utente ha già incontrato in altre frasi.
enum AhaFinder {
    static func insight(for card: Card, in allCards: [Card]) -> String? {
        let ownPieces = Set(card.segments.map(\.baseRomaji).filter { !$0.isEmpty })
        guard !ownPieces.isEmpty else { return nil }

        for piece in ownPieces.sorted() {
            let otherCount = allCards.filter { other in
                other.id != card.id && other.segments.contains { $0.baseRomaji == piece }
            }.count
            if otherCount > 0 {
                let total = otherCount + 1
                return "「\(piece)」 lo hai già in \(total) frasi. Non è nuovo: è un pezzo che torna."
            }
        }
        return nil
    }
}
