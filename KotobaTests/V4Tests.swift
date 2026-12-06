import Testing
import Foundation
@testable import Kotoba

// Test del motore v4: catalogo, profilo multi-variabile, confronto del parlato.
// Non usano la rete né il simulatore; il profilo è una copia locale.
@Suite("V4 abilità e conversazione")
struct V4Tests {
    @Test("Il catalogo ha 18 scene, tre per livello")
    func catalogHasThreeScenesPerLevel() {
        #expect(ConversationCatalog.all.count == 18)
        for level in 1...6 {
            #expect(ConversationCatalog.scenarios(for: level).count == 3)
            #expect(ConversationCatalog.scenarios(for: level).allSatisfy { $0.level == level })
        }
    }

    @Test("Il profilo sale con conversazioni difficili")
    @MainActor
    func profileRisesWithHardConversations() {
        let suite = "KotobaTests.ability.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let engine = AbilityEngine(defaults: defaults)
        engine.reset()
        let initial = engine.profile.overall
        for _ in 0..<12 {
            engine.recordConversation(
                understood: 0.9,
                difficulty: 55,
                turns: 5,
                latency: 2.0,
                usedRepair: false,
                isCheck: true
            )
        }
        #expect(engine.profile.overall > initial)
        #expect(engine.profile.conversation > 0.3)
        #expect(engine.profile.level >= 1)
        #expect(engine.targetDifficulty >= 28)
        defaults.removePersistentDomain(forName: suite)
    }

    @Test("Il confronto accetta romaji, kana e varianti")
    func recallMatcherAcceptsVariants() {
        let exact = RecallMatcher.match(
            expectedRomaji: "nani yatten no",
            expectedKana: "なにやってんの",
            spoken: "nani yatten no"
        )
        #expect(exact.understood)
        #expect(exact.covered == 3)

        let kana = RecallMatcher.match(
            expectedRomaji: "nani yatten no",
            expectedKana: "なにやってんの",
            spoken: "なにやってんの"
        )
        #expect(kana.understood)

        let wrong = RecallMatcher.match(
            expectedRomaji: "nani yatten no",
            expectedKana: "なにやってんの",
            spoken: "zenzen wakaranai"
        )
        #expect(!wrong.understood)
        #expect(!wrong.missing.isEmpty)
    }

    @Test("Il confronto accetta i kanji con la stessa lettura")
    func recallMatcherAcceptsKanji() {
        let phrase = RecallMatcher.match(
            expectedRomaji: "nani yatten no",
            expectedKana: "なにやってんの",
            expectedKanji: "何やってんの",
            spoken: "何やってんの"
        )
        #expect(phrase.understood)

        let verb = RecallMatcher.match(
            expectedRomaji: "taberu",
            expectedKana: "たべる",
            expectedKanji: "食べる",
            spoken: "食べる"
        )
        #expect(verb.understood)

        let wrongKanji = RecallMatcher.match(
            expectedRomaji: "taberu",
            expectedKana: "たべる",
            expectedKanji: "食べる",
            spoken: "飲む"
        )
        #expect(!wrongKanji.understood)
    }

    @Test("Le frasi madri sono dieci e hanno un esempio")
    func motherPatternsAreComplete() {
        #expect(MotherPatterns.all.count == 10)
        #expect(MotherPatterns.all.allSatisfy { !$0.romaji.isEmpty && !$0.kana.isEmpty })
    }

    @Test("La difficile conta più della facile")
    @MainActor
    func difficultScenarioWeighsMore() {
        let easy = ConversationCatalog.scenarios(for: 1)[0]
        let hard = ConversationCatalog.scenarios(for: 6)[0]
        #expect(hard.difficulty > easy.difficulty)
    }
}
