import Foundation

// MARK: - Pezzi e ruoli

enum OrderRole: String, Codable, CaseIterable, Identifiable {
    case who
    case whenWord
    case whereWord
    case thing
    case action
    case particle
    case tail

    var id: String { rawValue }

    var label: String {
        switch self {
        case .who: "chi"
        case .whenWord: "quando"
        case .whereWord: "dove"
        case .thing: "cosa"
        case .action: "azione"
        case .particle: "particella"
        case .tail: "coda"
        }
    }
}

struct OrderPiece: Identifiable, Codable, Hashable {
    let id: UUID
    let kana: String
    let romaji: String
    let meaning: String
    let role: OrderRole
}

// MARK: - Esercizio

struct OrderDrill: Identifiable, Codable, Hashable {
    let id: UUID
    let cardID: UUID?
    let step: Int
    let italianNormal: String
    let italianReversed: String
    let japaneseKana: String
    let japaneseRomaji: String
    let pieces: [OrderPiece]
    let commonOrder: [UUID]
    let expectedOrder: [UUID]
    let source: String

    var lastRole: OrderRole? { pieces.last?.role }
    var commonLine: String {
        let byID = Dictionary(uniqueKeysWithValues: pieces.map { ($0.id, $0) })
        return commonOrder.compactMap { byID[$0]?.romaji }.joined(separator: " ")
    }
}

enum OrderFeedback: Equatable {
    case correct
    case almost
    case wrong
}

// MARK: - Store locale (nessuno schema SwiftData)

struct OrderStepProgress: Codable, Equatable {
    var attempts: Int = 0
    var clean: Int = 0
    var lastAt: Date?
}

@MainActor
final class OrderStore: ObservableObject {
    @Published private(set) var progress: [Int: OrderStepProgress]
    @Published private(set) var seen: Set<String>
    @Published private(set) var selectedStep: Int?

    private let defaults: UserDefaults
    private let progressKey = "kotoba.order.progress.v1"
    private let seenKey = "kotoba.order.seen.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: progressKey),
           let decoded = try? JSONDecoder().decode([Int: OrderStepProgress].self, from: data) {
            self.progress = decoded
        } else {
            self.progress = [:]
        }
        if let data = defaults.data(forKey: seenKey),
           let decoded = try? JSONDecoder().decode(Set<String>.self, from: data) {
            self.seen = decoded
        } else {
            self.seen = []
        }
    }

    func clean(for step: Int) -> Int {
        progress[step]?.clean ?? 0
    }

    var currentStep: Int {
        selectedStep ?? ((1...5).first { clean(for: $0) < 5 } ?? 5)
    }

    static let stepTitles: [Int: String] = [
        1: "Il verbo in fondo",
        2: "Chi fa cosa",
        3: "Dove e quando",
        4: "Il verdetto in fondo",
        5: "Prima di cosa"
    ]

    static func title(for step: Int) -> String {
        stepTitles[step] ?? "Passo \(step)"
    }

    func select(step: Int) {
        selectedStep = min(5, max(1, step))
    }

    func record(step: Int, clean: Bool) {
        var item = progress[step] ?? OrderStepProgress()
        item.attempts += 1
        if clean { item.clean += 1 }
        item.lastAt = Date()
        progress[step] = item
        save()
    }

    func markSeen(_ id: UUID) {
        seen.insert(id.uuidString)
        save()
    }

    func reset() {
        progress = [:]
        seen = []
        selectedStep = nil
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(progress) {
            defaults.set(data, forKey: progressKey)
        }
        if let data = try? JSONEncoder().encode(seen) {
            defaults.set(data, forKey: seenKey)
        }
    }
}

// MARK: - Motore

enum OrderEngine {
    static let particles: Set<String> = ["は", "が", "を", "に", "へ", "の", "で", "と", "も", "か", "や", "ね", "よ"]

    static func drills(from cards: [Card]) -> [OrderDrill] {
        cards.compactMap { drill(for: $0) }
    }

    static func drill(for card: Card) -> OrderDrill? {
        let segments = card.segments
        guard segments.count >= 2 else { return nil }
        let pieces = segments.enumerated().map { index, segment in
            OrderPiece(
                id: UUID(),
                kana: segment.kana,
                romaji: segment.romaji,
                meaning: segment.meaningIT,
                role: role(for: segment, index: index, count: segments.count)
            )
        }
        let step: Int
        if pieces.count <= 2 {
            step = 1
        } else if pieces.contains(where: { $0.role == .particle }) {
            step = 3
        } else {
            step = 2
        }
        let ids = pieces.map(\.id)
        return OrderDrill(
            id: UUID(),
            cardID: card.id,
            step: step,
            italianNormal: card.translationIT,
            italianReversed: segments.map(\.meaningIT).joined(separator: " "),
            japaneseKana: segments.map(\.kana).joined(),
            japaneseRomaji: segments.map(\.romaji).joined(separator: " "),
            pieces: pieces,
            commonOrder: ids,
            expectedOrder: ids,
            source: "La tua carta"
        )
    }

    static func feedback(_ selected: [OrderPiece], in drill: OrderDrill) -> OrderFeedback {
        guard selected.count == drill.pieces.count,
              Set(selected.map(\.id)) == Set(drill.pieces.map(\.id)) else {
            return .wrong
        }
        guard let last = selected.last?.role,
              last == .action || last == .tail else {
            return .wrong
        }
        if selected.map(\.id) == drill.expectedOrder {
            return .correct
        }
        return .almost
    }

    static func ordered(_ pieces: [OrderPiece], by ids: [UUID]) -> [OrderPiece] {
        let byID = Dictionary(uniqueKeysWithValues: pieces.map { ($0.id, $0) })
        return ids.compactMap { byID[$0] }
    }

    static func shuffled(_ pieces: [OrderPiece]) -> [OrderPiece] {
        guard pieces.count > 1 else { return pieces }
        var result = pieces.shuffled()
        if result.map(\.id) == pieces.map(\.id) {
            result.append(result.removeFirst())
        }
        return result
    }

    private static func role(for segment: Segment, index: Int, count: Int) -> OrderRole {
        if segment.tipo == "particella" || particles.contains(segment.kana) {
            return .particle
        }
        if index == count - 1 {
            return .action
        }
        return .thing
    }
}
