import Foundation
import SwiftData

// Backup locale completo: carte, dati v2/v3, Cestino e UserDefaults.
// I file stanno in Application Support, esclusi da iCloud; la chiave API resta nel Keychain.
@MainActor
enum BackupService {
    static let currentVersion = KotobaBackup.currentVersion
    static let folderName = "KotobaBackups"
    private static let retentionDays = 30
    private static let lastBackupKey = "backup.lastDate"
    private static let lastErrorKey = "backup.lastError"

    enum BackupError: LocalizedError {
        case unsupportedVersion(Int)

        var errorDescription: String? {
            switch self {
            case .unsupportedVersion(let version):
                return "Backup versione \(version): aggiorna Kotoba per importarlo."
            }
        }
    }

    struct ImportSummary {
        var cards = 0
        var sentenceTries = 0
        var pieces = 0
        var bancoProgress = 0
        var quizAnswers = 0
        var deletedCards = 0
    }

    static var lastBackupDate: Date? {
        UserDefaults.standard.object(forKey: lastBackupKey) as? Date
    }

    static var lastError: String? {
        UserDefaults.standard.string(forKey: lastErrorKey)
    }

    static func backup(context: ModelContext, reason: String = "manuale") throws -> URL {
        do {
            let backup = try makeBackup(context: context)
            let url = try write(backup, reason: reason)
            UserDefaults.standard.set(Date.now, forKey: lastBackupKey)
            UserDefaults.standard.removeObject(forKey: lastErrorKey)
            return url
        } catch {
            UserDefaults.standard.set(error.localizedDescription, forKey: lastErrorKey)
            throw error
        }
    }

    // Usato dai test e dal vecchio codice: backup di sole carte, stesso formato.
    static func backup(cards: [Card], reason: String = "manuale") throws -> URL {
        let backup = KotobaBackup(cards: cards.map(CardSnapshot.init))
        let url = try write(backup, reason: reason)
        UserDefaults.standard.set(Date.now, forKey: lastBackupKey)
        UserDefaults.standard.removeObject(forKey: lastErrorKey)
        return url
    }

    static func makeBackup(context: ModelContext) throws -> KotobaBackup {
        let cards = try context.fetch(FetchDescriptor<Card>())
        let sentenceTries = try context.fetch(FetchDescriptor<SentenceTry>())
        let pieces = try context.fetch(FetchDescriptor<Piece>())
        let bancoProgress = try context.fetch(FetchDescriptor<BancoProgress>())
        let quizAnswers = try context.fetch(FetchDescriptor<QuizAnswer>())
        return KotobaBackup(
            version: currentVersion,
            exportedAt: .now,
            cards: cards.map(CardSnapshot.init),
            sentenceTries: sentenceTries.map(SentenceTrySnapshot.init),
            pieces: pieces.map(PieceSnapshot.init),
            bancoProgress: bancoProgress.map(BancoProgressSnapshot.init),
            quizAnswers: quizAnswers.map(QuizAnswerSnapshot.init),
            deletedCards: DeletedCardsStore.load(),
            appDefaults: appDefaultsData()
        )
    }

    static func importBackup(_ backup: KotobaBackup, context: ModelContext) throws -> ImportSummary {
        guard backup.version <= currentVersion else {
            throw BackupError.unsupportedVersion(backup.version)
        }

        var summary = ImportSummary()
        let existingCards = try context.fetch(FetchDescriptor<Card>())
        let cardIDs = Set(existingCards.map(\.id))
        let cardKeys = Set(existingCards.map {
            "\($0.kana)|\($0.romaji)|\($0.originalInput)|\($0.translationIT)"
        })

        for snapshot in backup.cards {
            if let id = snapshot.id, cardIDs.contains(id) { continue }
            if snapshot.id == nil, cardKeys.contains(snapshot.identity) { continue }
            context.insert(snapshot.makeCard())
            summary.cards += 1
        }

        let existingTries = Set(try context.fetch(FetchDescriptor<SentenceTry>()).map(\.id))
        for snapshot in backup.sentenceTries ?? [] where !existingTries.contains(snapshot.id) {
            context.insert(snapshot.make())
            summary.sentenceTries += 1
        }

        let existingPieces = Set(try context.fetch(FetchDescriptor<Piece>()).map(\.id))
        for snapshot in backup.pieces ?? [] where !existingPieces.contains(snapshot.id) {
            context.insert(snapshot.make())
            summary.pieces += 1
        }

        let existingBanco = Set(try context.fetch(FetchDescriptor<BancoProgress>()).map(\.chiave))
        for snapshot in backup.bancoProgress ?? [] where !existingBanco.contains(snapshot.chiave) {
            context.insert(snapshot.make())
            summary.bancoProgress += 1
        }

        let existingAnswers = Set(try context.fetch(FetchDescriptor<QuizAnswer>()).map(\.id))
        for snapshot in backup.quizAnswers ?? [] where !existingAnswers.contains(snapshot.id) {
            context.insert(snapshot.make())
            summary.quizAnswers += 1
        }

        if let deleted = backup.deletedCards {
            let existingDeleted = Set(DeletedCardsStore.load().map(\.id))
            let merged = DeletedCardsStore.load() + deleted.filter { !existingDeleted.contains($0.id) }
            try DeletedCardsStore.save(merged)
            summary.deletedCards = deleted.filter { !existingDeleted.contains($0.id) }.count
        }

        if let defaults = backup.appDefaults {
            restoreAppDefaults(defaults)
        }

        try context.save()
        return summary
    }

    static func resetData(context: ModelContext) throws {
        try context.delete(model: Card.self)
        try context.delete(model: SentenceTry.self)
        try context.delete(model: Piece.self)
        try context.delete(model: BancoProgress.self)
        try context.delete(model: QuizAnswer.self)
        try context.save()
        try DeletedCardsStore.empty()
        removeDataKeys()
        UserDefaults.standard.removeObject(forKey: lastBackupKey)
        UserDefaults.standard.removeObject(forKey: lastErrorKey)
    }

    static func folderURL(baseDirectory: URL? = nil) -> URL {
        if let baseDirectory {
            return baseDirectory.appendingPathComponent(folderName, isDirectory: true)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent(folderName, isDirectory: true)
    }

    static func prune(in folder: URL, now: Date = .now) {
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -retentionDays, to: now),
              let files = try? FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.contentModificationDateKey]
              ) else { return }
        for file in files {
            let modified = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            if modified < cutoff {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    private static func write(_ backup: KotobaBackup, reason: String, baseDirectory: URL? = nil) throws -> URL {
        let folder = folderURL(baseDirectory: baseDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        excludeFromBackup(folder)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        let name = "kotoba-backup-\(formatter.string(from: .now)).json"
        let url = folder.appendingPathComponent(name)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(backup)
        try data.write(to: url, options: [.atomic])
        excludeFromBackup(url)
        prune(in: folder)
        return url
    }

    private static func excludeFromBackup(_ url: URL) {
        var url = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
    }

    private static func appDefaultsData() -> Data? {
        guard let appID = Bundle.main.bundleIdentifier,
              let domain = UserDefaults.standard.persistentDomain(forName: appID) else { return nil }
        return try? PropertyListSerialization.data(fromPropertyList: domain, format: .binary, options: 0)
    }

    private static func restoreAppDefaults(_ data: Data) {
        guard let appID = Bundle.main.bundleIdentifier,
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return }
        UserDefaults.standard.setPersistentDomain(plist, forName: appID)
    }

    private static func removeDataKeys() {
        let defaults = UserDefaults.standard
        let prefixes = ["kotoba.", "ability.profile", "quizLevel", "alphabetSeen", "v3.", "backup.last"]
        for key in defaults.dictionaryRepresentation().keys where prefixes.contains(where: { key.hasPrefix($0) }) {
            defaults.removeObject(forKey: key)
        }
    }
}
