import Foundation
import Testing
@testable import Kotoba

@Suite("Combinazioni")
@MainActor
struct ComboEngineTests {
    private func makeCard(
        romaji: String,
        pieces: [String],
        box: Int = 2
    ) -> Card {
        let segments = pieces.map { piece in
            Segment(
                romaji: piece,
                kana: piece,
                baseKana: piece,
                baseRomaji: piece,
                meaningIT: "test"
            )
        }
        let card = Card(
            originalInput: romaji,
            romaji: romaji,
            kana: romaji,
            translationIT: "test",
            segments: segments
        )
        card.isIntroduced = true
        card.recognitionBox = box
        return card
    }

    @Test func findsPairsWithSharedPiece() {
        let first = makeCard(romaji: "mamushi ga kowai", pieces: ["mamushi", "kowai"])
        let second = makeCard(romaji: "mamushi wa doko", pieces: ["mamushi", "doko"])

        let opportunities = ComboEngine.opportunities(
            cards: [first, second],
            sentenceTries: [],
            now: .now
        )

        #expect(opportunities.count == 1)
        #expect(opportunities.first?.sharedPiece == "mamushi")
    }

    @Test func skipsPairsWithoutSharedContent() {
        let first = makeCard(romaji: "mamushi ga kowai", pieces: ["mamushi"])
        let second = makeCard(romaji: "ame ga furu", pieces: ["ame"])

        let opportunities = ComboEngine.opportunities(
            cards: [first, second],
            sentenceTries: [],
            now: .now
        )

        #expect(opportunities.isEmpty)
    }

    @Test func skipsPairsAlreadyTriedRecently() {
        let first = makeCard(romaji: "mamushi ga kowai", pieces: ["mamushi"])
        let second = makeCard(romaji: "mamushi wa doko", pieces: ["mamushi"])
        let attempt = SentenceTry(
            input: "prova",
            esito: "ok",
            data: .now,
            ingredientiRaw: "mamushi ga kowai, mamushi wa doko"
        )

        let opportunities = ComboEngine.opportunities(
            cards: [first, second],
            sentenceTries: [attempt],
            now: .now
        )

        #expect(opportunities.isEmpty)
    }

    @Test func sentenceRecipeUsesPreferredCards() {
        let first = makeCard(romaji: "mamushi ga kowai", pieces: ["mamushi"])
        let second = makeCard(romaji: "mamushi wa doko", pieces: ["mamushi"])
        let third = makeCard(romaji: "ame ga furu", pieces: ["ame"])
        second.createdAt = Date(timeIntervalSince1970: 200)
        third.createdAt = Date(timeIntervalSince1970: 300)

        let recipe = SentenceEngine.makeRecipe(
            cards: [first, second, third],
            pieces: [],
            preferredCardIDs: [third.id, second.id]
        )

        #expect(recipe != nil)
        #expect(Set(recipe?.ingredients.map(\.id) ?? []) == Set([second.id, third.id]))
    }

    @Test func sentenceRecipeUsesSinglePreferredCard() {
        let first = makeCard(romaji: "mamushi ga kowai", pieces: ["mamushi"])
        let second = makeCard(romaji: "ame ga furu", pieces: ["ame"])
        let third = makeCard(romaji: "neko ga suki", pieces: ["neko"])
        second.createdAt = Date(timeIntervalSince1970: 200)
        third.createdAt = Date(timeIntervalSince1970: 300)

        let recipe = SentenceEngine.makeRecipe(
            cards: [first, second, third],
            pieces: [],
            preferredCardIDs: [third.id]
        )

        #expect(recipe != nil)
        #expect(recipe?.ingredients.count == 2)
        #expect(recipe?.ingredients.contains(where: { $0.id == third.id }) == true)
    }

    @Test func sentenceRecipeFallsBackWithoutPreferences() {
        let first = makeCard(romaji: "mamushi ga kowai", pieces: ["mamushi"])
        let second = makeCard(romaji: "ame ga furu", pieces: ["ame"])

        let recipe = SentenceEngine.makeRecipe(cards: [first, second], pieces: [])

        #expect(recipe != nil)
        #expect(recipe?.ingredients.count == 2)
    }

    @Test func firstSavedPhraseUnlocksStageTwo() {
        let first = makeCard(romaji: "mizu", pieces: ["mizu"])
        let second = makeCard(romaji: "hoshii", pieces: ["hoshii"])

        let stageOne = SentenceEngine.makeRecipe(
            cards: [first, second],
            pieces: [],
            sentenceTries: []
        )
        #expect(stageOne?.stage == 1)
        #expect(stageOne?.allowedPieces.isEmpty == true)

        let saved = SentenceTry(
            input: "mizu hoshii",
            esito: "ok",
            data: .now,
            salvataCardID: first.id
        )
        let stageTwo = SentenceEngine.makeRecipe(
            cards: [first, second],
            pieces: [],
            sentenceTries: [saved]
        )
        #expect(stageTwo?.stage == 2)
        #expect(stageTwo?.allowedPieces.isEmpty == false)
    }

    @Test func unsavedOrFailedTriesDoNotAdvanceTheStage() {
        let first = makeCard(romaji: "mizu", pieces: ["mizu"])
        let second = makeCard(romaji: "hoshii", pieces: ["hoshii"])
        let unsaved = SentenceTry(input: "mizu hoshii", esito: "ok", data: .now)
        let failed = SentenceTry(
            input: "mizu hoshii",
            esito: "da_rivedere",
            data: .now,
            salvataCardID: first.id
        )

        let recipe = SentenceEngine.makeRecipe(
            cards: [first, second],
            pieces: [],
            sentenceTries: [unsaved, failed]
        )

        #expect(recipe?.stage == 1)
    }

    @Test func stageStopsAtSix() {
        let first = makeCard(romaji: "mizu", pieces: ["mizu"])
        let second = makeCard(romaji: "hoshii", pieces: ["hoshii"])
        let saved = (0..<10).map { _ in
            SentenceTry(
                input: "mizu hoshii",
                esito: "ok",
                data: .now,
                salvataCardID: UUID()
            )
        }

        let recipe = SentenceEngine.makeRecipe(
            cards: [first, second],
            pieces: [],
            sentenceTries: saved
        )

        #expect(recipe?.stage == 6)
    }
}
