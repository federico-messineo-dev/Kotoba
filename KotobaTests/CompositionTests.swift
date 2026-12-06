import Foundation
import Testing
@testable import Kotoba

@Suite("Composizione")
struct CompositionTests {
    private func card(
        _ romaji: String,
        _ kana: String,
        _ meaning: String,
        tipo: String,
        box: Int = 2
    ) -> Card {
        let card = Card(
            originalInput: romaji,
            romaji: romaji,
            kana: kana,
            translationIT: meaning,
            segments: [
                Segment(
                    romaji: romaji,
                    kana: kana,
                    baseKana: kana,
                    baseRomaji: romaji,
                    meaningIT: meaning,
                    tipo: tipo
                )
            ]
        )
        card.isIntroduced = true
        card.recognitionBox = box
        card.productionBox = 1
        return card
    }

    @Test func catalogLoadsAndIsValid() {
        #expect(FrameCatalog.validate().isEmpty)
        #expect(FrameCatalog.all.count >= 14)
        #expect(Set(FrameCatalog.all.map(\.id)).count == FrameCatalog.all.count)
    }

    @Test func catalogCoversOneAndTwoSlots() {
        let counts = Set(FrameCatalog.all.map { $0.slots.count })
        #expect(counts.contains(1))
        #expect(counts.contains(2))
        #expect(FrameCatalog.all.allSatisfy { (1...6).contains($0.livello) })
    }

    @Test func missingPieceIsShownFirst() {
        let cards = [card("mizu", "みず", "acqua", tipo: "sostantivo")]
        let recipes = CompositionEngine.recipes(cards: cards, pieces: [], limit: 20)
        let frame = recipes.first { $0.frame.id == "nome-desu" }
        #expect(frame?.mode == .needsPiece)
        #expect(frame?.newPiece?.id == "desu")
        #expect(frame?.ready == false)
    }

    @Test func missingWordIsSuggestedFromCatalog() {
        let cards = [card("mizu", "みず", "acqua", tipo: "sostantivo")]
        let recipes = CompositionEngine.recipes(cards: cards, pieces: [], limit: 20)
        let frame = recipes.first { $0.frame.id == "nome-wa-aggettivo-desu" }
        #expect(frame?.mode == .needsWord)
        #expect(frame?.suggestedWord?.id == "oishii")
        #expect(frame?.missingSlot?.tipo == "aggettivo")
    }

    @Test func readyFrameAssemblesTheWords() {
        let cards = [
            card("mizu", "みず", "acqua", tipo: "sostantivo"),
            card("oishii", "おいしい", "buono", tipo: "aggettivo")
        ]
        let pieces = [Piece(id: "wa"), Piece(id: "desu")]
        let recipes = CompositionEngine.recipes(cards: cards, pieces: pieces, limit: 20)
        let frame = recipes.first { $0.frame.id == "nome-wa-aggettivo-desu" }
        #expect(frame?.mode == .ready)
        #expect(frame?.romaji == "mizu wa oishii desu")
        #expect(frame?.kana == "みず は おいしい です")
    }

    @Test func interjectionsAreReactionsNotBricks() {
        let cards = [
            card("naruhodo", "なるほど", "capisco", tipo: "interiezione"),
            card("yoshi", "よし", "bene", tipo: "interiezione")
        ]
        #expect(CompositionEngine.ingredients(cards: cards).isEmpty)
        #expect(CompositionEngine.reactions(cards: cards).count == 2)
        #expect(CompositionEngine.recipes(cards: cards, pieces: []).isEmpty)
    }

    @Test func compositionReachesThePrompt() throws {
        let cards = [
            card("mizu", "みず", "acqua", tipo: "sostantivo"),
            card("oishii", "おいしい", "buono", tipo: "aggettivo")
        ]
        let pieces = [Piece(id: "wa"), Piece(id: "desu")]
        let recipes = CompositionEngine.recipes(cards: cards, pieces: pieces, limit: 20)
        let composition = try #require(recipes.first { $0.frame.id == "nome-wa-aggettivo-desu" })
        let sentence = try #require(
            SentenceEngine.makeCompositionRecipe(
                composition: composition,
                cards: cards,
                pieces: pieces
            )
        )
        #expect(sentence.composition != nil)
        #expect(sentence.newPiece == nil)
        let prompt = SentenceEngine.userPrompt(recipe: sentence, phrase: "mizu wa oishii desu", intent: "")
        #expect(prompt.contains("schema: [N] wa [Adj] desu"))
        #expect(prompt.contains("ingredienti_scelti"))
    }

    @Test func validatorRejectsAParticleOutsideTheFrame() {
        let cards = [card("mizu", "みず", "acqua", tipo: "sostantivo")]
        let recipes = CompositionEngine.recipes(cards: cards, pieces: [], limit: 20)
        let composition = recipes.first { $0.frame.id == "nome-desu" }!
        let problems = CompositionValidator.problems(phrase: "mizu wa desu", recipe: composition)
        #expect(!problems.isEmpty)
        #expect(CompositionValidator.problems(phrase: "mizu desu", recipe: composition).isEmpty)
    }

    @Test func validatorAcceptsTheParticleOfTheFrame() {
        let cards = [
            card("mizu", "みず", "acqua", tipo: "sostantivo"),
            card("oishii", "おいしい", "buono", tipo: "aggettivo")
        ]
        let pieces = [Piece(id: "wa"), Piece(id: "desu")]
        let recipes = CompositionEngine.recipes(cards: cards, pieces: pieces, limit: 20)
        let composition = recipes.first { $0.frame.id == "nome-wa-aggettivo-desu" }!
        #expect(CompositionValidator.problems(phrase: "mizu wa oishii desu", recipe: composition).isEmpty)
    }
}
