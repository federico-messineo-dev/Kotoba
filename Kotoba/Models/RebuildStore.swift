import Foundation
import SwiftData

// Una frase da ricomporre viene da una carta reale: i pezzi sono i segmenti
// nell'ordine in cui compaiono. Nessun dato nuovo, nessuna IA: si riusa ciò che c'è.
struct RebuildDrill: Identifiable, Equatable {
    let id = UUID()
    let cardID: UUID
    let italian: String
    let kana: String
    let answer: [String]
    let shuffled: [String]

    var isComplete: Bool { answer.count >= 2 }
}

@MainActor
final class RebuildStore: ObservableObject {
    @Published private(set) var drills: [RebuildDrill] = []
    @Published private(set) var index = 0

    var current: RebuildDrill? {
        drills.indices.contains(index) ? drills[index] : nil
    }

    var progressLabel: String {
        guard !drills.isEmpty else { return "Nessuna frase" }
        return "\(index + 1) di \(drills.count)"
    }

    func reload(cards: [Card]) {
        let usable = cards
            .filter { $0.segments.count >= 2 }
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(12)

        drills = usable.compactMap { card in
            let answer = card.segments.map(\.romaji).filter { !$0.isEmpty }
            guard answer.count >= 2 else { return nil }
            var shuffled = answer.shuffled()
            if shuffled == answer, answer.count > 1 {
                shuffled = Array(answer.dropFirst()) + [answer[0]]
            }
            return RebuildDrill(
                cardID: card.id,
                italian: card.translationIT,
                kana: card.kana,
                answer: answer,
                shuffled: shuffled
            )
        }
        index = 0
    }

    func next() {
        guard !drills.isEmpty else { return }
        index = (index + 1) % drills.count
    }

    func check(_ selection: [String], for drill: RebuildDrill) -> Bool {
        selection == drill.answer
    }
}
