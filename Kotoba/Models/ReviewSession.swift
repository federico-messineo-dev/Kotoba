import Foundation

enum ReviewAxis: String, CaseIterable, Identifiable {
    case recognition
    case production

    var id: String { rawValue }
    var title: String {
        switch self {
        case .recognition: "Riconosco"
        case .production: "Produco"
        }
    }
    var systemImage: String {
        switch self {
        case .recognition: "ear"
        case .production: "mic"
        }
    }
}

enum ReviewMode: String, CaseIterable, Identifiable {
    case recognition
    case productionSpeak
    case productionFill

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recognition: "Ascolto → significato"
        case .productionSpeak: "Italiano → dico la frase"
        case .productionFill: "Completa la frase"
        }
    }

    var axis: ReviewAxis {
        switch self {
        case .recognition: .recognition
        case .productionSpeak, .productionFill: .production
        }
    }
}

struct ReviewItem: Identifiable {
    let id = UUID()
    let card: Card
    let axis: ReviewAxis
    let mode: ReviewMode
}

enum ReviewFeedback {
    case correct
    case wrong
}

enum SRSEngine {
    static let intervals = [1, 3, 7, 14, 30]

    static func nextReview(correct: Bool, currentBox: Int, from date: Date = .now, calendar: Calendar = .current) -> (box: Int, date: Date) {
        let box = correct ? min(max(currentBox + 1, 1), 5) : 1
        let interval = intervals[box - 1]
        let day = calendar.startOfDay(for: date)
        let next = calendar.date(byAdding: .day, value: interval, to: day) ?? day
        return (box, next)
    }

    static func isDue(_ date: Date?, now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard let date else { return false }
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        return date < end
    }

    static func dueDate(for card: Card) -> Date {
        min(
            card.recognitionNextReview ?? .distantFuture,
            card.productionNextReview ?? .distantFuture
        )
    }
}

extension Card {
    func introduce(at date: Date = .now) {
        isIntroduced = true
        introducedAt = date
        recognitionBox = 1
        productionBox = 1
        recognitionLastReview = nil
        productionLastReview = nil
        recognitionNextReview = Calendar.current.startOfDay(for: date)
        productionNextReview = Calendar.current.startOfDay(for: date)
    }

    func applyReview(axis: ReviewAxis, correct: Bool, at date: Date = .now) {
        switch axis {
        case .recognition:
            let update = SRSEngine.nextReview(correct: correct, currentBox: recognitionBox, from: date)
            recognitionBox = update.box
            recognitionLastReview = date
            recognitionNextReview = update.date
        case .production:
            let update = SRSEngine.nextReview(correct: correct, currentBox: productionBox, from: date)
            productionBox = update.box
            productionLastReview = date
            productionNextReview = update.date
        }
    }

    func makeFillInPrompt() -> FillInPrompt? {
        guard !segments.isEmpty else { return nil }
        let particles: Set<String> = ["は", "が", "を", "に", "へ", "の", "で", "と", "も", "か"]
        let hidden = segments.first { !particles.contains($0.baseKana) && !particles.contains($0.kana) }
            ?? segments.first
        guard let hidden else { return nil }
        let masked = segments.map { segment in
            segment.id == hidden.id ? "____" : segment.romaji
        }.joined(separator: " ")
        return FillInPrompt(hidden: hidden, maskedRomaji: masked)
    }
}

struct FillInPrompt {
    let hidden: Segment
    let maskedRomaji: String
    var expectedKana: String { hidden.kana }
    var expectedRomaji: String { hidden.romaji }

    func accepts(_ answer: String) -> Bool {
        let trimmed = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        if trimmed == expectedKana { return true }
        return RomajiNormalizer.normalize(trimmed) == RomajiNormalizer.normalize(expectedRomaji)
    }
}

enum ReviewSession {
    static let maxItems = 15

    static func make(cards: [Card], now: Date = .now, limit: Int = maxItems, challenge: Bool = false) -> [ReviewItem] {
        let introduced = cards.filter { $0.isIntroduced && !$0.isSuspended }
        guard !introduced.isEmpty else { return [] }
        let total = introduced.count
        let sorted = introduced.sorted { SRSEngine.dueDate(for: $0) < SRSEngine.dueDate(for: $1) }

        var items: [ReviewItem] = []
        var productionIndex = 0

        for card in sorted {
            let recognitionDue = SRSEngine.isDue(card.recognitionNextReview, now: now)
            let productionDue = SRSEngine.isDue(card.productionNextReview, now: now)

            if !challenge, total >= 4, recognitionDue {
                items.append(ReviewItem(card: card, axis: .recognition, mode: .recognition))
                if items.count >= limit { break }
            }

            if productionDue {
                var mode: ReviewMode = productionIndex.isMultiple(of: 2) ? .productionSpeak : .productionFill
                if mode == .productionFill, card.makeFillInPrompt() == nil {
                    mode = .productionSpeak
                }
                items.append(ReviewItem(card: card, axis: .production, mode: mode))
                productionIndex += 1
                if items.count >= limit { break }
            }
        }
        return items
    }

    static func recognitionOptions(for card: Card, among cards: [Card]) -> [String] {
        let correct = card.translationIT
        var seen: Set<String> = [correct]
        var options: [String] = [correct]
        for other in cards where other.id != card.id {
            let translation = other.translationIT.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !translation.isEmpty, !seen.contains(translation) else { continue }
            seen.insert(translation)
            options.append(translation)
            if options.count == 4 { break }
        }
        return options
    }
}
