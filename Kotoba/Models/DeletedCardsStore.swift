import Foundation
import SwiftData

// Cestino locale delle carte eliminate: snapshot JSON in Documents/Kotoba/deleted-cards.json.
// Conserva i dati per 30 giorni; il ripristino ricrea la carta nel ModelContext.
// Nessuna rete; il file è visibile in File e non contiene la chiave API.
@MainActor
enum DeletedCardsStore {
    struct Record: Codable, Identifiable {
        var id: UUID
        var snapshot: CardSnapshot
        var deletedAt: Date
        var reason: String

        init(card: Card, reason: String, deletedAt: Date = .now) {
            self.id = card.id
            self.snapshot = CardSnapshot(card: card)
            self.deletedAt = deletedAt
            self.reason = reason
        }
    }

    static let retentionDays = 30
    private static let fileName = "deleted-cards.json"

    static func fileURL(baseDirectory: URL? = nil) -> URL {
        let base = baseDirectory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("Kotoba", isDirectory: true)
            .appendingPathComponent(fileName)
    }

    static func load(baseDirectory: URL? = nil) -> [Record] {
        let url = fileURL(baseDirectory: baseDirectory)
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let records = try? decoder.decode([Record].self, from: data) else { return [] }
        let clean = purged(records)
        if clean.count != records.count {
            try? save(clean, baseDirectory: baseDirectory)
        }
        return clean
    }

    static func add(_ card: Card, reason: String, baseDirectory: URL? = nil) throws {
        var records = load(baseDirectory: baseDirectory)
        records.append(Record(card: card, reason: reason))
        try save(records, baseDirectory: baseDirectory)
    }

    static func restore(_ record: Record, context: ModelContext, baseDirectory: URL? = nil) throws {
        let card = record.snapshot.makeCard()
        context.insert(card)
        try context.save()
        var records = load(baseDirectory: baseDirectory)
        records.removeAll { $0.id == record.id }
        try save(records, baseDirectory: baseDirectory)
    }

    static func empty(baseDirectory: URL? = nil) throws {
        try save([], baseDirectory: baseDirectory)
    }

    static func save(_ records: [Record], baseDirectory: URL? = nil) throws {
        let url = fileURL(baseDirectory: baseDirectory)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(records)
        try data.write(to: url, options: [.atomic])
        var excludedURL = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? excludedURL.setResourceValues(values)
    }

    private static func purged(_ records: [Record], now: Date = .now) -> [Record] {
        let calendar = Calendar.current
        guard let cutoff = calendar.date(byAdding: .day, value: -retentionDays, to: now) else { return records }
        return records.filter { $0.deletedAt >= cutoff }
    }
}
