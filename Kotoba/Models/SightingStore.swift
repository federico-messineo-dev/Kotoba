import Foundation

// «L'ho sentita davvero!»: un promemoria locale, senza nuove entità SwiftData.
struct Sighting: Codable, Identifiable, Sendable {
    let id: UUID
    let expression: String
    let romaji: String
    let cardID: UUID?
    let date: Date

    init(id: UUID = UUID(), expression: String, romaji: String, cardID: UUID? = nil, date: Date = .now) {
        self.id = id
        self.expression = expression
        self.romaji = romaji
        self.cardID = cardID
        self.date = date
    }
}

enum SightingStore {
    private static let key = "kotoba.sightings"
    private static let maxItems = 500

    static func all() -> [Sighting] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode([Sighting].self, from: data)
        else { return [] }
        return value
    }

    @discardableResult
    static func add(expression: String, romaji: String, cardID: UUID? = nil, date: Date = .now) -> Sighting {
        let sighting = Sighting(expression: expression, romaji: romaji, cardID: cardID, date: date)
        var current = all()
        current.insert(sighting, at: 0)
        if current.count > maxItems {
            current = Array(current.prefix(maxItems))
        }
        save(current)
        return sighting
    }

    static func weekCount(now: Date = .now, calendar: Calendar = .current) -> Int {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return all().filter { interval.contains($0.date) }.count
    }

    static func save(_ items: [Sighting]) {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
