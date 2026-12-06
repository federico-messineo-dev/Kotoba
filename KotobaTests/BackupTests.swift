import Foundation
import SwiftData
import Testing
@testable import Kotoba

@Suite("Backup e import")
@MainActor
struct BackupAndTrashTests {
    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([Card.self, SentenceTry.self, Piece.self, BancoProgress.self, QuizAnswer.self])
        return try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        )
    }

    @Test("il backup v3 conserva carte e frasi")
    func backupWritesJSON() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let card = Card(
            originalInput: "test",
            romaji: "tesuto",
            kana: "テスト",
            translationIT: "test"
        )
        context.insert(card)
        context.insert(SentenceTry(cardID: card.id, input: "io test", esito: "ok"))
        try context.save()

        let backup = try BackupService.makeBackup(context: context)
        #expect(backup.version == KotobaBackup.currentVersion)
        #expect(backup.cards.count == 1)
        #expect(backup.cards[0].kana == "テスト")
        #expect(backup.sentenceTries?.count == 1)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(KotobaBackup.self, from: data)
        #expect(decoded.cards.count == 1)
    }

    @Test("l'import è idempotente: non duplica le carte")
    func importIsIdempotent() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let card = Card(
            originalInput: "test",
            romaji: "tesuto",
            kana: "テスト",
            translationIT: "test"
        )
        context.insert(card)
        try context.save()
        let backup = try BackupService.makeBackup(context: context)

        context.delete(card)
        try context.save()
        #expect(try context.fetch(FetchDescriptor<Card>()).isEmpty)

        let first = try BackupService.importBackup(backup, context: context)
        #expect(first.cards == 1)
        #expect(try context.fetch(FetchDescriptor<Card>()).count == 1)

        let second = try BackupService.importBackup(backup, context: context)
        #expect(second.cards == 0)
        #expect(try context.fetch(FetchDescriptor<Card>()).count == 1)
    }
}
