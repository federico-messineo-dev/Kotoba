import Foundation

enum NotificationKind: String, CaseIterable, Identifiable {
    case quiz
    case phrase
    case story
    case word
    case review
    var id: String { rawValue }

    var route: String {
        switch self {
        case .quiz: "quiz"
        case .phrase: "today"
        case .story: "story"
        case .word: "word"
        case .review: "review"
        }
    }

    var title: String { "Kotoba" }

    var body: String {
        switch self {
        case .quiz: "Un quiz lampo di tre domande: ci sei?"
        case .phrase: "La tua frase del giorno ti aspetta. Aprila con calma."
        case .story: "Una storia breve da ascoltare: due minuti e torni."
        case .word: "Una parola nuova dal Banco, scelta per il tuo livello."
        case .review: "Qualche carta è pronta per tornare. Cinque minuti e sei a posto."
        }
    }
}

enum NotificationFrequency: String, CaseIterable, Identifiable {
    case never
    case rare
    case normal
    case often

    var id: String { rawValue }

    var label: String {
        switch self {
        case .never: "Mai"
        case .rare: "Rara"
        case .normal: "Normale"
        case .often: "Spesso"
        }
    }

    var quizPerWeek: Int {
        switch self {
        case .never: 0
        case .rare: 3
        case .normal: 7
        case .often: 14
        }
    }

    var phrasePerWeek: Int { contentPerWeek }

    var contentPerWeek: Int {
        switch self {
        case .never: 0
        case .rare: 2
        case .normal: 4
        case .often: 7
        }
    }
}

struct PlannedNotification: Identifiable, Equatable {
    let id: String
    let kind: NotificationKind
    let date: Date
    var title: String { kind.title }
    var body: String { kind.body }
    var route: String { kind.route }
}

// Pianificazione pura e testabile: 7 giorni, 10–21, max 3 al giorno, almeno 3 ore tra due notifiche.
enum NotificationPlanner {
    static let windowDays = 7
    static let earliestHour = 10
    static let latestHour = 21
    static let minimumSpacing: TimeInterval = 3 * 60 * 60
    static let maximumPerDay = 3

    static func plan(
        now: Date,
        quiz: NotificationFrequency,
        phrase: NotificationFrequency,
        calendar: Calendar = .current,
        randomHour: (ClosedRange<Int>) -> Int = { Int.random(in: $0) }
    ) -> [PlannedNotification] {
        let today = calendar.startOfDay(for: now)
        let quizCount = quiz.quizPerWeek
        let contentCount = phrase.contentPerWeek
        var result: [PlannedNotification] = []
        var contentIndex = 0
        let contentKinds: [NotificationKind] = [.phrase, .phrase, .story, .word, .review]

        for dayOffset in 0..<windowDays {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: today) else { continue }
            let quizToday = distribute(total: quizCount, day: dayOffset)
            let contentToday = distribute(total: contentCount, day: dayOffset)
            let desired = min(maximumPerDay, quizToday + contentToday)
            guard desired > 0 else { continue }

            var times: [Date] = []
            var attempts = 0
            while times.count < desired && attempts < 80 {
                attempts += 1
                let hour = randomHour(earliestHour...latestHour)
                let minute = [0, 15, 30, 45].randomElement() ?? 0
                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = hour
                components.minute = minute
                guard let candidate = calendar.date(from: components), candidate > now else { continue }
                if times.contains(where: { abs($0.timeIntervalSince(candidate)) < minimumSpacing }) { continue }
                times.append(candidate)
            }

            times.sort()
            var quizLeft = quizToday
            var contentLeft = contentToday
            for time in times {
                guard quizLeft + contentLeft > 0 else { break }
                let kind: NotificationKind
                if quizLeft == 0 {
                    kind = contentKinds[contentIndex % contentKinds.count]
                    contentIndex += 1
                    contentLeft -= 1
                } else if contentLeft == 0 {
                    kind = .quiz
                    quizLeft -= 1
                } else if quizLeft >= contentLeft {
                    kind = .quiz
                    quizLeft -= 1
                } else {
                    kind = contentKinds[contentIndex % contentKinds.count]
                    contentIndex += 1
                    contentLeft -= 1
                }

                let id = "kotoba.\(kind.rawValue).\(Int(time.timeIntervalSince1970))"
                result.append(PlannedNotification(id: id, kind: kind, date: time))
            }
        }
        return result.sorted { $0.date < $1.date }
    }

    private static func distribute(total: Int, day: Int) -> Int {
        guard total > 0 else { return 0 }
        let base = total / windowDays
        let remainder = total % windowDays
        return base + (day < remainder ? 1 : 0)
    }
}
